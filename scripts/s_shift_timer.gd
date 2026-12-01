class_name ShiftTimer
extends CanvasLayer

## Counts down the length of the work shift and ends it with a win or fail screen.
## Drop scn_shift_timer.tscn into a level; it starts counting as soon as the level loads.
##
## Every node in the "tasks" group counts as a task. A task emits task_completed(task)
## when it's done and has is_task_complete() -> bool. Once every task is complete the
## timer stops and the win screen shows; if the timer reaches 0 first, the fail screen shows.
## While either screen is up the game is paused. On the fail screen the Retry button reloads the level.
## On the win screen that button is Main Menu instead (placeholder until there's a menu), and a
## Next Shift button loads the next level via LevelManager; it's hidden on the last level.

signal time_up
signal all_tasks_completed

## Length of the shift in seconds.
@export var shift_duration: float = 60.0
## Below this many seconds left, the timer turns red.
@export var warning_time: float = 30.0
## When off, there's no countdown: the clock is hidden and the shift can't run out of time
## (used by the tutorial). The task percentage and win screen still work.
@export var timed: bool = true

const NORMAL_COLOR: Color = Color(1, 1, 1, 1)
const WARNING_COLOR: Color = Color(0.9, 0.2, 0.15, 1)
const WIN_COLOR: Color = Color(0.35, 0.8, 0.3, 1)
const FAIL_COLOR: Color = Color(0.9, 0.2, 0.15, 1)

@onready var time_label: Label = $TopBar/TimeLabel
@onready var tasks_label: Label = $TopBar/TasksLabel
@onready var end_screen: Control = $EndScreen
@onready var title_label: Label = $EndScreen/Content/Title
@onready var subtitle_label: Label = $EndScreen/Content/Subtitle
@onready var end_button: Button = $EndScreen/Content/Buttons/EndButton
@onready var next_shift_button: Button = $EndScreen/Content/Buttons/NextShiftButton
@export var confirmation_dialog: AcceptDialog

var was_confirmed: bool
signal confirmed_state

var time_left: float
var running: bool = true
## All tasks are done, but the win screen waits for any open dialogue to be closed first.
var _win_pending: bool = false
var _won: bool = false


func _ready() -> void:
	# Keep running while the tree is paused so the end screen can take input.
	process_mode = Node.PROCESS_MODE_ALWAYS
	time_left = shift_duration
	end_screen.hide()
	end_button.pressed.connect(_on_end_button_pressed)
	next_shift_button.pressed.connect(_next_shift)
	time_label.visible = timed
	_update_label()
	# Tasks further down the tree aren't in their group until their own _ready runs.
	_connect_tasks.call_deferred()


func _connect_tasks() -> void:
	for task in get_tree().get_nodes_in_group("tasks"):
		task.task_completed.connect(_on_task_completed)
	_update_tasks_label()


func _process(delta: float) -> void:
	if _win_pending and not DialogueUI.visible:
		_win_pending = false
		_win()
	if not running or not timed or get_tree().paused:
		return
	time_left = maxf(time_left - delta, 0.0)
	_update_label()
	if time_left <= 0.0:
		_fail()


func _unhandled_input(event: InputEvent) -> void:
	if end_screen.visible and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		# Press whichever button is focused.
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button:
			(focused as Button).pressed.emit()


func _on_task_completed(_task: Node) -> void:
	_update_tasks_label()
	if not running:
		return
	for task in get_tree().get_nodes_in_group("tasks"):
		if not task.is_task_complete():
			return
	# Stop the clock now so the player can't fail while finishing a conversation.
	running = false
	_win_pending = true


func _update_label() -> void:
	var seconds := int(ceilf(time_left))
	time_label.text = "%d:%02d" % [floori(seconds / 60.0), seconds % 60]
	time_label.add_theme_color_override("font_color",
		WARNING_COLOR if time_left <= warning_time else NORMAL_COLOR)


## Shows the share of "tasks" group nodes that are complete, e.g. "67%".
func _update_tasks_label() -> void:
	var tasks := get_tree().get_nodes_in_group("tasks")
	if tasks.is_empty():
		tasks_label.text = "100%"
		return
	var done := 0
	for task in tasks:
		if task.is_task_complete():
			done += 1
	tasks_label.text = "%d%%" % floori(100.0 * done / tasks.size())


func _win() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_won = true
	time_label.add_theme_color_override("font_color", WIN_COLOR)
	tasks_label.add_theme_color_override("font_color", WIN_COLOR)
	LevelManager.record_shift_time(shift_duration - time_left)
	if LevelManager.has_next_level():
		next_shift_button.show()
		_show_end_screen("Shift Complete", "Every task got done. Nice work.", WIN_COLOR, "Main Menu")
		next_shift_button.grab_focus()
	else:
		next_shift_button.hide()
		_show_end_screen("All Shifts Complete", _run_summary(), WIN_COLOR, "Main Menu")
	all_tasks_completed.emit()


## Time taken on each shift this run, then the total.
func _run_summary() -> String:
	var lines: PackedStringArray = ["That was the last shift. Great work!", ""]
	var indices := LevelManager.shift_times.keys()
	indices.sort()
	for index in indices:
		lines.append("Shift %d: %s" % [index + 1, LevelManager.format_time(LevelManager.shift_times[index])])
	lines.append("Total: %s" % LevelManager.format_time(LevelManager.total_shift_time()))
	return "\n".join(lines)


func _fail() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	running = false
	next_shift_button.hide()
	
	var reset_text := func() -> String:
		if GameMode.hardcore:
			return "Restart Game"
		else:
			return "Restart Shift"
	_show_end_screen("Shift Failed", "You ran out of time.", FAIL_COLOR, reset_text.call())
	time_up.emit()


func _show_end_screen(title: String, subtitle: String, color: Color, button_text: String) -> void:
	DialogueUI.close()
	title_label.text = title
	title_label.add_theme_color_override("font_color", color)
	subtitle_label.text = subtitle
	end_button.text = button_text
	end_screen.show()
	end_button.grab_focus()
	get_tree().paused = true


func _next_shift() -> void:
	LevelManager.go_to_next_level()


# The end button is Retry after a fail and Main Menu after a win.
func _on_end_button_pressed() -> void:
	if _won:
		await make_popup()
		if was_confirmed:
			LevelManager.go_to_main_menu()
	elif LevelManager.current_index < 0 or GameMode.hardcore == false:
		# Tutorial / test scenes aren't part of the run, so just reload them.
		LevelManager.restart_level()
	else:
		LevelManager.restart_game()


func _on_confirmation_dialog_confirmed() -> void:
	was_confirmed = true
	confirmed_state.emit()


func _on_confirmation_dialog_canceled() -> void:
	was_confirmed = false
	confirmed_state.emit()

func make_popup() -> bool:
	confirmation_dialog.popup()
	
	await confirmed_state
	
	if was_confirmed:
		return true
	else:
		return false


func _on_overworld_objects_player_in_nono_object(object: String) -> void:
	const death_messages: Dictionary[String, Array] = {
		"dirtpile": [
			"You were snuffed like a candle.",
			"That's got to be one of the worst things to suffacate on.",
			"That's one way to reset your hunger.",
			"Burried just like Pete wishes he was.",
		],
		"exhaustion": [
			"You should've brought your inhaler.",
			"It's dangerous to go alone; take this Monster.",
			"Too bad you didn't get your OSHA mandated rest time.",
		],
	}
	
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	running = false
	next_shift_button.hide()
	
	var get_text := func() -> String:
		if GameMode.hardcore and LevelManager.current_index >= 0:
			return "Restart Game"
		else:
			return "Restart Shift"
	_show_end_screen("Shift Failed", death_messages[object].pick_random(), FAIL_COLOR, get_text.call())
	time_up.emit()


func _on_player_died(cause_of_death: String) -> void:
	_on_overworld_objects_player_in_nono_object(cause_of_death)

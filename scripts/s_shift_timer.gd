class_name ShiftTimer
extends CanvasLayer

## Counts down the length of the work shift and ends it with a win or fail screen.
## Drop scn_shift_timer.tscn into a level; it starts counting as soon as the level loads.
##
## Every node in the "tasks" group counts as a task. A task emits task_completed(task)
## when it's done and has is_task_complete() -> bool. Once every task is complete the
## timer stops and the win screen shows; if the timer reaches 0 first, the fail screen shows.
## While either screen is up the game is paused. The retry / play again button reloads the level;
## the win screen also has a Next Shift button, which does nothing yet.

signal time_up
signal all_tasks_completed

## Length of the shift in seconds.
@export var shift_duration: float = 180.0
## Below this many seconds left, the timer turns red.
@export var warning_time: float = 30.0

const NORMAL_COLOR := Color(1, 1, 1, 1)
const WARNING_COLOR := Color(0.9, 0.2, 0.15, 1)
const WIN_COLOR := Color(0.35, 0.8, 0.3, 1)
const FAIL_COLOR := Color(0.9, 0.2, 0.15, 1)

@onready var time_label: Label = $TimeLabel
@onready var end_screen: Control = $EndScreen
@onready var title_label: Label = $EndScreen/Content/Title
@onready var subtitle_label: Label = $EndScreen/Content/Subtitle
@onready var end_button: Button = $EndScreen/Content/Buttons/EndButton
@onready var next_shift_button: Button = $EndScreen/Content/Buttons/NextShiftButton

var time_left: float
var running: bool = true
## All tasks are done, but the win screen waits for any open dialogue to be closed first.
var _win_pending: bool = false


func _ready() -> void:
	# Keep running while the tree is paused so the end screen can take input.
	process_mode = Node.PROCESS_MODE_ALWAYS
	time_left = shift_duration
	end_screen.hide()
	end_button.pressed.connect(_restart)
	next_shift_button.pressed.connect(_next_shift)
	_update_label()
	# Tasks further down the tree aren't in their group until their own _ready runs.
	_connect_tasks.call_deferred()


func _connect_tasks() -> void:
	for task in get_tree().get_nodes_in_group("tasks"):
		task.task_completed.connect(_on_task_completed)


func _process(delta: float) -> void:
	if _win_pending and not DialogueUI.visible:
		_win_pending = false
		_win()
	if not running or get_tree().paused:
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
	time_label.text = "%d:%02d" % [seconds / 60, seconds % 60]
	time_label.add_theme_color_override("font_color",
		WARNING_COLOR if time_left <= warning_time else NORMAL_COLOR)


func _win() -> void:
	time_label.add_theme_color_override("font_color", WIN_COLOR)
	next_shift_button.show()
	_show_end_screen("Shift Complete", "Every task got done. Nice work.", WIN_COLOR, "Play Again")
	next_shift_button.grab_focus()
	all_tasks_completed.emit()


func _fail() -> void:
	running = false
	next_shift_button.hide()
	_show_end_screen("Shift Failed", "You ran out of time.", FAIL_COLOR, "Retry")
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


## Placeholder: there's only one shift so far, so this doesn't go anywhere yet.
func _next_shift() -> void:
	print("Next shift: not implemented yet")


func _restart() -> void:
	get_tree().paused = false
	DialogueUI.close()
	get_tree().reload_current_scene()

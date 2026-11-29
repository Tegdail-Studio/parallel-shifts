extends Node2D

## A tangle of pipes. A speech bubble with a pipe above it shows the player they
## can interact. Pressing "interact" while next to it opens the pipe puzzle.
## While it's open, the movement keys (or the mouse) pick a pipe and "interact"
## (or left click) turns it 90 degrees. Get water flowing from A to B to fix it.
## "pause" closes the puzzle, as does "interact" once it's fixed. Closing before
## it's finished throws the puzzle away; the next attempt gets a new one.

signal menu_opened(pipe_station: Node)
signal menu_closed(pipe_station: Node)
signal fixed(pipe_station: Node)
## Emitted when this task is finished. The shift timer listens for it to check for a win.
signal task_completed(task: Node)

const MOVE_ACTIONS := {
	"move_up": Vector2i.UP,
	"move_down": Vector2i.DOWN,
	"move_left": Vector2i.LEFT,
	"move_right": Vector2i.RIGHT,
}

## How far above this task its speech bubble sits, in pixels (to the tip of the tail).
@export var bubble_height: float = 32.0:
	set(value):
		bubble_height = value
		if is_node_ready():
			activity_bubble.position.y = -value

@onready var activity_bubble: Node2D = $ActivityBubble
@onready var menu: CanvasLayer = $Menu
@onready var pipe_game: Control = $Menu/Center/Layout/PipeGame
@onready var hint_label: Label = $Menu/Center/Layout/HintLabel

var menu_open: bool = false
var is_fixed: bool = false
var _player: Node2D = null
var _mouse_mode_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("tasks")
	activity_bubble.position.y = -bubble_height
	menu.hide()
	pipe_game.completed.connect(_on_pipes_completed)
	set_process(false)


## Called by the player when they press interact while facing this object.
func interact(player: Node2D) -> void:
	_player = player
	if menu_open:
		close_menu()
	else:
		open_menu()


func open_menu() -> void:
	menu_open = true
	activity_bubble.visible = false
	if not is_fixed:
		pipe_game.reset()
		hint_label.text = "WASD / mouse: pick a pipe   F / click: turn it   Esc: leave"
	_mouse_mode_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_process(true)
	menu.show()
	menu_opened.emit(self)


func close_menu() -> void:
	menu_open = false
	activity_bubble.visible = not is_fixed
	Input.mouse_mode = _mouse_mode_before
	set_process(false)
	menu.hide()
	# The player normally clears this itself when it hands us the closing
	# "interact", but here closing happens in _input before the player sees it.
	if _player and "talking_to" in _player and _player.talking_to == self:
		_player.talking_to = null
	menu_closed.emit(self)


## Runs before the player's _unhandled_input, so while the puzzle is open
## "interact" turns pipes instead of closing it, and "pause" closes it instead
## of opening the pause menu.
func _input(event: InputEvent) -> void:
	if not menu_open:
		return
	if event.is_action_pressed("pause"):
		close_menu()
	elif event.is_action_pressed("interact"):
		if is_fixed:
			close_menu()
		else:
			pipe_game.rotate_selected()
	else:
		for action in MOVE_ACTIONS:
			if event.is_action_pressed(action, true):
				pipe_game.move_selection(MOVE_ACTIONS[action])
				break
		return # let anything else (mouse clicks on the board) through
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# The pause menu captures the mouse when it closes; keep it free while the
	# puzzle needs clicking.
	if not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_pipes_completed() -> void:
	is_fixed = true
	hint_label.text = "Water's flowing!   F: leave"
	print("Pipe station: water flows from A to B")
	fixed.emit(self)
	task_completed.emit(self)


func is_task_complete() -> bool:
	return is_fixed

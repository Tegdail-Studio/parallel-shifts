extends Node2D

## A board full of loose nails. A speech bubble with a hammer above it shows the
## player they can interact. Pressing "interact" while next to it opens the
## whack-a-mole nail minigame; pressing it again closes it. Closing before it's
## finished resets progress. Once enough nails are knocked down the board stays
## fixed and the bubble goes away.

signal menu_opened(nail_board: Node)
signal menu_closed(nail_board: Node)
signal fixed(nail_board: Node)
## Emitted when this task is finished. The shift timer listens for it to check for a win.
signal task_completed(task: Node)

## How far above this task its speech bubble sits, in pixels (to the tip of the tail).
@export var bubble_height: float = 32.0:
	set(value):
		bubble_height = value
		if is_node_ready():
			activity_bubble.position.y = -value

@onready var activity_bubble: Node2D = $ActivityBubble
@onready var menu: CanvasLayer = $Menu
@onready var nail_game: Control = $Menu/Center/Layout/NailGame
@onready var progress_label: Label = $Menu/Center/Layout/ProgressLabel

var menu_open: bool = false
var is_fixed: bool = false
var _mouse_mode_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("tasks")
	activity_bubble.position.y = -bubble_height
	menu.hide()
	nail_game.completed.connect(_on_nails_completed)
	nail_game.progress_changed.connect(_on_progress_changed)
	set_process(false)


## Called by the player when they press interact while facing this object.
func interact(_player: Node2D) -> void:
	if menu_open:
		close_menu()
	else:
		open_menu()


func open_menu() -> void:
	menu_open = true
	activity_bubble.visible = false
	if not is_fixed:
		nail_game.reset()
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
	menu_closed.emit(self)


func _process(_delta: float) -> void:
	# The pause menu captures the mouse when it closes; keep it free while the
	# minigame needs clicking.
	if not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_progress_changed(hits: int, goal: int) -> void:
	progress_label.text = "Nails: %d / %d" % [mini(hits, goal), goal]


func _on_nails_completed() -> void:
	is_fixed = true
	progress_label.text = "All nails down!"
	print("Nail board: all nails knocked down")
	fixed.emit(self)
	task_completed.emit(self)


func is_task_complete() -> bool:
	return is_fixed

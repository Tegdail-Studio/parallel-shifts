extends Node2D

## A cable box on the wall. A speech bubble with wires above it shows the player
## they can interact. Pressing "interact" while next to it opens the wire-connecting
## minigame; pressing it again closes it. Closing before it's finished resets the
## wires. Once every wire is connected the box stays fixed and the bubble goes away.

signal menu_opened(cable_box: Node)
signal menu_closed(cable_box: Node)
signal fixed(cable_box: Node)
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
@onready var wire_board: Control = $Menu/Center/WireBoard

var menu_open: bool = false
var is_fixed: bool = false
var _mouse_mode_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("tasks")
	activity_bubble.position.y = -bubble_height
	menu.hide()
	wire_board.completed.connect(_on_wires_completed)
	set_process(false)


## Called by the player when they press interact while facing this object.
func interact(_player: Node2D) -> void:
	if menu_open:
		close_menu()
	else:
		open_menu()


func open_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu_open = true
	activity_bubble.visible = false
	if not is_fixed:
		wire_board.reset()
	_mouse_mode_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_process(true)
	menu.show()
	menu_opened.emit(self)


func close_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	menu_open = false
	activity_bubble.visible = not is_fixed
	Input.mouse_mode = _mouse_mode_before
	set_process(false)
	menu.hide()
	menu_closed.emit(self)


func _process(_delta: float) -> void:
	# The pause menu captures the mouse when it closes; keep it free while the
	# wires need dragging.
	if not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_wires_completed() -> void:
	is_fixed = true
	print("Cable box: all wires connected")
	fixed.emit(self)
	task_completed.emit(self)


func is_task_complete() -> bool:
	return is_fixed

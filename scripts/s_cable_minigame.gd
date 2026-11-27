extends Control

signal completed

const SPRITE_SIZE := 48
const TERMINAL_SIZE := Vector2i(5, 5)
const TERMINAL_MID := 2 # offset from a terminal's top edge to its middle row
const LEFT_X := 7 # left edge of the left terminals
const RIGHT_X := 36 # left edge of the right terminals
const ROW_Y: Array[int] = [3, 15, 28, 40] # top edge of each terminal row
const WIRE_COLORS: Array[Color] = [Color("dae1e5"), Color("d80808"), Color("286345"), Color("0f1010")]
const WIRE_THICKNESS := 3 # in sprite pixels
const WIRE_HALF := 1 # pixels either side of the wire's centre line

@export var texture: Texture2D = preload("res://assets/sprites/sp_cable_box.png")
## Played every time a wire is connected to the right terminal.
@export var connect_sound: AudioStream = preload("res://assets/sounds/sfx_wire_connect.mp3")

var _connect_player := AudioStreamPlayer.new()

# right_order[row] = index into WIRE_COLORS shown on that right-hand terminal.
var right_order: Array[int] = []
# left row -> right row, for every wire that is correctly connected.
var connections: Dictionary = {}
# Left row currently being dragged from, or -1.
var dragging_from: int = -1
var drag_pos: Vector2i
var is_complete: bool = false


func _ready() -> void:
	_connect_player.stream = connect_sound
	add_child(_connect_player)
	reset()


# Clears all wires and reshuffles the right-hand terminals.
func reset() -> void:
	right_order.clear()
	for i in WIRE_COLORS.size():
		right_order.append(i)
	while _is_unshuffled():
		right_order.shuffle()
	connections.clear()
	dragging_from = -1
	is_complete = false
	queue_redraw()


func _is_unshuffled() -> bool:
	for i in right_order.size():
		if right_order[i] != i:
			return false
	return true


func _gui_input(event: InputEvent) -> void:
	if is_complete:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var p := _to_sprite(event.position)
		if event.pressed:
			var row := _hit_terminal(LEFT_X, p)
			if row != -1:
				connections.erase(row)
				dragging_from = row
				drag_pos = p
				queue_redraw()
				accept_event()
		elif dragging_from != -1:
			var target := _hit_terminal(RIGHT_X, p)
			if target != -1 and right_order[target] == dragging_from:
				connections[dragging_from] = target
				_connect_player.play()
			dragging_from = -1
			queue_redraw()
			accept_event()
			if connections.size() == ROW_Y.size():
				is_complete = true
				completed.emit()

	elif event is InputEventMouseMotion and dragging_from != -1:
		drag_pos = _to_sprite(event.position)
		queue_redraw()
		accept_event()


func _draw() -> void:
	if texture:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)

	# Recolour the right-hand terminals in their shuffled order.
	for row in ROW_Y.size():
		_fill_px(Rect2i(Vector2i(RIGHT_X, ROW_Y[row]), TERMINAL_SIZE), WIRE_COLORS[right_order[row]])

	for left_row in connections:
		_draw_wire(_wire_start(left_row), _wire_end(connections[left_row]), WIRE_COLORS[left_row])

	if dragging_from != -1:
		_draw_wire(_wire_start(dragging_from), drag_pos, WIRE_COLORS[dragging_from])


func _wire_start(row: int) -> Vector2i:
	return Vector2i(LEFT_X + TERMINAL_SIZE.x, ROW_Y[row] + TERMINAL_MID)


func _wire_end(row: int) -> Vector2i:
	return Vector2i(RIGHT_X - 1, ROW_Y[row] + TERMINAL_MID)


## Returns the row of the terminal at sprite pixel p in the column starting at x, or -1.
func _hit_terminal(x: int, p: Vector2i) -> int:
	for row in ROW_Y.size():
		# Slightly larger than the terminal so it's easy to grab.
		if Rect2i(Vector2i(x, ROW_Y[row]), TERMINAL_SIZE).grow(2).has_point(p):
			return row
	return -1


func _to_sprite(pos: Vector2) -> Vector2i:
	var p := Vector2i((pos / _px_scale()).floor())
	return p.clamp(Vector2i.ZERO, Vector2i(SPRITE_SIZE - 1, SPRITE_SIZE - 1))


func _px_scale() -> float:
	return size.x / SPRITE_SIZE


func _fill_px(rect: Rect2i, color: Color) -> void:
	var s := _px_scale()
	draw_rect(Rect2(Vector2(rect.position) * s, Vector2(rect.size) * s), color)


# Draws a pixelated wire from a to b (sprite pixels) using Bresenham's line.
func _draw_wire(a: Vector2i, b: Vector2i, color: Color) -> void:
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var err := dx + dy
	var p := a
	while true:
		_fill_px(Rect2i(p.x - WIRE_HALF, p.y - WIRE_HALF, WIRE_THICKNESS, WIRE_THICKNESS), color)
		if p == b:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			p.x += sx
		if e2 <= dx:
			err += dx
			p.y += sy

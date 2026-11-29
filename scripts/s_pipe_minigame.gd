extends Control

## Pipe-rotating puzzle. A grid of straight and corner pipes sits between an
## inlet (A) on the left and an outlet (B) on the right. Every pipe can be turned
## 90 degrees clockwise; line them up so water flows from A to B. Pipes that
## water reaches are tinted blue so the player can see how far it gets.
##
## The selected pipe is moved with the movement keys or by hovering the mouse,
## and turned with rotate_selected() (the station calls this on "interact") or
## by left-clicking it.

signal completed
## Emitted after every turn with how many pipes the water currently reaches.
signal flow_changed(wet_count: int)

const FRAME_SIZE := 16 # each pipe frame is 16x16 sprite pixels
const HALF := 8 # FRAME_SIZE / 2
# Only the first two frames of ss_pipes.png are used here; frame 3 is for something else.
const FRAME_STRAIGHT := 0 # unrotated: open left and right
const FRAME_CORNER := 1 # unrotated: open left and down

# Openings as bit flags. Turning a pipe 90 degrees clockwise shifts each bit up one.
const UP := 1
const RIGHT := 2
const DOWN := 4
const LEFT := 8
const DIRS: Array[int] = [UP, RIGHT, DOWN, LEFT]
const DIR_VEC := {UP: Vector2i(0, -1), RIGHT: Vector2i(1, 0), DOWN: Vector2i(0, 1), LEFT: Vector2i(-1, 0)}
const BASE_MASK: Array[int] = [LEFT | RIGHT, LEFT | DOWN] # indexed by frame

const SIDE := 16 # room left and right of the grid for the A/B inlets, in sprite pixels
const TOP := 4 # border above and below the grid, in sprite pixels
const TURN_SPEED := 18.0 # how quickly a pipe's sprite catches up with its rotation

const PANEL_COLOR := Color("1d2430")
const GRID_COLOR := Color("262f3d")
const BORDER_COLOR := Color("141b27")
const WATER_TINT := Color("7fc4ff")
const SELECT_COLOR := Color("f2d16b")
const LABEL_COLOR := Color("dfe6ea")

@export var pipe_texture: Texture2D = preload("res://assets/sprites/ss_pipes.png")
@export var label_font: Font = preload("res://assets/fonts/PixelifySans-Regular.ttf")
## Played every time a pipe is turned.
@export var turn_sound: AudioStream = preload("res://assets/sounds/sfx_racheting.mp3")
## Played when water reaches B.
@export var complete_sound: AudioStream = preload("res://assets/sounds/sfx_wire_connect.mp3")
@export_range(2, 10) var cols: int = 6
@export_range(2, 8) var rows: int = 4
## The guaranteed A-to-B path is at least this many pipes long (when the grid allows it).
@export var min_path_length: int = 9

var is_complete: bool = false
var selected: Vector2i = Vector2i.ZERO

var _turn_player := AudioStreamPlayer.new()
var _complete_player := AudioStreamPlayer.new()
var _frame: Array[int] = [] # FRAME_STRAIGHT or FRAME_CORNER per cell
var _turns: Array[int] = [] # quarter turns clockwise; never wrapped, so the sprite always spins forward
var _angle: Array[float] = [] # the angle each sprite is currently drawn at
var _wet: Array[bool] = []
var _source_row: int = 0 # row of the A inlet, entering the leftmost column
var _sink_row: int = 0 # row of the B outlet, leaving the rightmost column


func _ready() -> void:
	_turn_player.stream = turn_sound
	_complete_player.stream = complete_sound
	add_child(_turn_player)
	add_child(_complete_player)
	reset()


## Builds a new, scrambled puzzle.
func reset() -> void:
	is_complete = false
	_source_row = randi() % rows
	_sink_row = randi() % rows
	var path := _make_path(Vector2i(0, _source_row), Vector2i(cols - 1, _sink_row))

	_frame.clear()
	_turns.clear()
	_wet.clear()
	for i in cols * rows:
		_frame.append(randi() % 2)
		_turns.append(0)
		_wet.append(false)

	# Lay the solution path with the right kind of pipe in each cell.
	for k in path.size():
		var cell := path[k]
		var in_dir := LEFT if k == 0 else _dir_between(cell, path[k - 1])
		var out_dir := RIGHT if k == path.size() - 1 else _dir_between(cell, path[k + 1])
		_frame[_index(cell)] = FRAME_STRAIGHT if in_dir == _opposite(out_dir) else FRAME_CORNER

	# Spin everything randomly, making sure it doesn't start out solved.
	for _attempt in 50:
		for i in _turns.size():
			_turns[i] = randi() % 4
		if not _trace_flow():
			break

	_angle.clear()
	for i in _turns.size():
		_angle.append(_turns[i] * PI / 2.0)
	selected = Vector2i(0, _source_row)
	_trace_flow()
	flow_changed.emit(_wet_count())
	queue_redraw()


## Turns the selected pipe 90 degrees clockwise.
func rotate_selected() -> void:
	rotate_cell(selected)


func rotate_cell(cell: Vector2i) -> void:
	if is_complete or not _in_bounds(cell):
		return
	_turns[_index(cell)] += 1
	_turn_player.play()
	var done := _trace_flow()
	flow_changed.emit(_wet_count())
	queue_redraw()
	if done:
		is_complete = true
		_complete_player.play()
		completed.emit()


## Moves the selection one cell in direction dir, stopping at the edges.
func move_selection(dir: Vector2i) -> void:
	var next := selected + dir
	if _in_bounds(next):
		selected = next
		queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var moving := false
	for i in _angle.size():
		var target := _turns[i] * PI / 2.0
		if not is_equal_approx(_angle[i], target):
			_angle[i] = lerpf(_angle[i], target, minf(1.0, TURN_SPEED * delta))
			if absf(target - _angle[i]) < 0.01:
				_angle[i] = target
			moving = true
	if moving:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed):
		var cell := _cell_at(event.position / _px_scale())
		if cell != Vector2i(-1, -1) and cell != selected:
			selected = cell
			queue_redraw()
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and cell != Vector2i(-1, -1):
			rotate_cell(cell)
			accept_event()


## Follows the water from A through each connected pipe, marking the ones it
## reaches. Returns true if it comes out at B.
func _trace_flow() -> bool:
	_wet.fill(false)
	var cell := Vector2i(0, _source_row)
	var from := LEFT
	for _step in cols * rows:
		var i := _index(cell)
		var mask := _mask(i)
		if (mask & from) == 0:
			return false
		_wet[i] = true
		var out := mask & ~from # every pipe has exactly two openings
		if cell == Vector2i(cols - 1, _sink_row) and out == RIGHT:
			return true
		cell += DIR_VEC[out]
		if not _in_bounds(cell):
			return false
		from = _opposite(out)
	return false


## A random self-avoiding walk from start to goal. Tries a few times to get one
## at least min_path_length long, otherwise uses the longest it found.
func _make_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	for _attempt in 30:
		var path: Array[Vector2i] = [start]
		var visited := {start: true}
		var budget := [2000] # caps backtracking so a bad walk can't take forever
		if _walk(goal, path, visited, budget) and path.size() > best.size():
			best = path
			if best.size() >= min_path_length:
				break
	if best.is_empty():
		# Fallback: straight across, then up or down along the last column.
		var cell := start
		best.append(cell)
		while cell.x < goal.x:
			cell.x += 1
			best.append(cell)
		while cell.y != goal.y:
			cell.y += signi(goal.y - cell.y)
			best.append(cell)
	return best


func _walk(goal: Vector2i, path: Array[Vector2i], visited: Dictionary, budget: Array) -> bool:
	var cell: Vector2i = path.back()
	if cell == goal:
		return true
	budget[0] -= 1
	if budget[0] <= 0:
		return false
	var dirs := DIRS.duplicate()
	dirs.shuffle()
	for d in dirs:
		var next: Vector2i = cell + DIR_VEC[d]
		if not _in_bounds(next) or visited.has(next):
			continue
		visited[next] = true
		path.append(next)
		if _walk(goal, path, visited, budget):
			return true
		path.pop_back()
		visited.erase(next)
	return false


func _mask(i: int) -> int:
	return _rotate_mask(BASE_MASK[_frame[i]], _turns[i])


static func _rotate_mask(mask: int, turns: int) -> int:
	for t in posmod(turns, 4):
		mask = ((mask << 1) | (mask >> 3)) & 15
	return mask


static func _opposite(dir: int) -> int:
	return _rotate_mask(dir, 2)


static func _dir_between(from: Vector2i, to: Vector2i) -> int:
	for d in DIRS:
		if from + DIR_VEC[d] == to:
			return d
	return 0


func _wet_count() -> int:
	return _wet.count(true)


func _draw() -> void:
	var s := _px_scale()
	var board := _board_size()
	draw_rect(Rect2(Vector2.ZERO, Vector2(board) * s), BORDER_COLOR)
	_fill_px(Rect2i(1, 1, board.x - 2, board.y - 2), PANEL_COLOR)
	_fill_px(Rect2i(_cell_origin(Vector2i.ZERO), Vector2i(cols, rows) * FRAME_SIZE), GRID_COLOR)

	# Inlet A: the right half of a straight pipe poking in from the left, always full of water.
	var a_origin := _cell_origin(Vector2i(0, _source_row)) - Vector2i(HALF, 0)
	_draw_region(Rect2(HALF, 0, HALF, FRAME_SIZE), a_origin, WATER_TINT)
	# Outlet B: the left half of a straight pipe leading out to the right; wet once solved.
	var b_origin := _cell_origin(Vector2i(cols - 1, _sink_row)) + Vector2i(FRAME_SIZE, 0)
	_draw_region(Rect2(0, 0, HALF, FRAME_SIZE), b_origin, WATER_TINT if is_complete else Color.WHITE)
	_draw_label("A", a_origin + Vector2i(-4, HALF))
	_draw_label("B", b_origin + Vector2i(HALF + 4, HALF))

	for y in rows:
		for x in cols:
			var i := _index(Vector2i(x, y))
			var centre := (Vector2(_cell_origin(Vector2i(x, y))) + Vector2.ONE * FRAME_SIZE / 2.0) * s
			draw_set_transform(centre, _angle[i], Vector2(s, s))
			var src := Rect2(_frame[i] * FRAME_SIZE, 0, FRAME_SIZE, FRAME_SIZE)
			var dest := Rect2(-Vector2.ONE * FRAME_SIZE / 2.0, Vector2.ONE * FRAME_SIZE)
			draw_texture_rect_region(pipe_texture, dest, src, WATER_TINT if _wet[i] else Color.WHITE)
	draw_set_transform(Vector2.ZERO)

	if not is_complete:
		var sel := Rect2(Vector2(_cell_origin(selected)) * s, Vector2.ONE * FRAME_SIZE * s)
		draw_rect(sel.grow(-s * 0.5), SELECT_COLOR, false, s)


func _draw_region(src: Rect2, origin: Vector2i, tint: Color) -> void:
	var s := _px_scale()
	draw_texture_rect_region(pipe_texture, Rect2(Vector2(origin) * s, src.size * s), src, tint)


func _draw_label(text: String, centre_px: Vector2i) -> void:
	var s := _px_scale()
	var font_size := int(s * 8)
	var width := s * SIDE
	var ascent := label_font.get_ascent(font_size)
	var descent := label_font.get_descent(font_size)
	var pos := Vector2(centre_px) * s + Vector2(-width / 2.0, (ascent - descent) / 2.0)
	draw_string(label_font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, LABEL_COLOR)


## Size of the whole board in sprite pixels.
func _board_size() -> Vector2i:
	return Vector2i(cols * FRAME_SIZE + SIDE * 2, rows * FRAME_SIZE + TOP * 2)


## Top-left of a cell's 16x16 frame, in sprite pixels.
func _cell_origin(cell: Vector2i) -> Vector2i:
	return Vector2i(SIDE, TOP) + cell * FRAME_SIZE


## Returns the cell under sprite pixel p, or (-1, -1).
func _cell_at(p: Vector2) -> Vector2i:
	var cell := Vector2i(((p - Vector2(SIDE, TOP)) / FRAME_SIZE).floor())
	return cell if _in_bounds(cell) else Vector2i(-1, -1)


func _in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < cols and cell.y < rows


func _index(cell: Vector2i) -> int:
	return cell.y * cols + cell.x


func _px_scale() -> float:
	return size.x / _board_size().x


func _fill_px(rect: Rect2i, color: Color) -> void:
	var s := _px_scale()
	draw_rect(Rect2(Vector2(rect.position) * s, Vector2(rect.size) * s), color)

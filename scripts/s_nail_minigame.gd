extends Control

## Whack-a-mole with nails. Nails pop up out of a board at random and sink back
## down if they're left too long. Clicking a raised nail swings a hammer onto it
## and knocks it flush. Knock down nails_to_win nails to finish.

signal completed
## Emitted whenever a nail is knocked down.
signal progress_changed(hits: int, goal: int)

const FRAME_SIZE := 16 # each nail frame and the hammer are 16x16 sprite pixels
const FRAME_UP := 0
const FRAME_HALF := 1
const FRAME_DOWN := 2
const COLS := 3
const ROWS := 3
const CELL := 18 # spacing between nails, in sprite pixels
const MARGIN := 3 # board border around the grid, in sprite pixels
const CELL_PAD := 1 # (CELL - FRAME_SIZE) / 2
const BOARD_SIZE := Vector2i(COLS * CELL + MARGIN * 2, ROWS * CELL + MARGIN * 2)
const NAIL_HEAD_X := 8 # centre column of the nail head within a frame
const NAIL_HEAD_TOP: Array[int] = [6, 10, 14] # top row of the nail head for each frame

# Hammer sprite: the head is on the left, the handle runs off to the right.
const HAMMER_PIVOT := Vector2(15.5, 7.5) # end of the handle; the hammer swings around this
const HAMMER_FACE := Vector2(5.0, 15.0) # bottom-centre of the head, the part that hits
const HAMMER_RAISED := 1.3 # radians the hammer is lifted back before a swing

const RISE_TIME := 0.12 # seconds for a nail to pop up (or sink back down)
const SWING_TIME := 0.08
const DRIVE_TIME := 0.05 # time the nail spends half-driven after the hit
const HOLD_TIME := 0.18 # time the hammer rests on the nail before going away

const BOARD_COLOR := Color("8a5a35")
const PLANK_LINE_COLOR := Color("6b4226")
const BORDER_COLOR := Color("4a2c18")

enum State { DOWN, RISING, UP, SINKING, STRUCK }

@export var nail_texture: Texture2D = preload("res://assets/sprites/ss_nail.png")
@export var hammer_texture: Texture2D = preload("res://assets/sprites/s_hammer_minigame.png")
## Played when the hammer hits a nail.
@export var hit_sound: AudioStream = preload("res://assets/sounds/sfx_bonk.mp3")
## How many nails must be knocked down to finish.
@export var nails_to_win: int = 10
## Most nails that can be sticking up at once.
@export var max_raised: int = 3
## Seconds between new nails popping up (randomised by +/- spawn_jitter).
@export var spawn_interval: float = 0.7
@export var spawn_jitter: float = 0.3
## Seconds a nail stays up before sinking back (randomised between these).
@export var up_time_min: float = 0.9
@export var up_time_max: float = 1.6

var hits: int = 0
var is_complete: bool = false

var _hit_player := AudioStreamPlayer.new()
var _state: Array[State] = []
var _timer: Array[float] = [] # time spent in the current state
var _up_time: Array[float] = [] # how long each raised nail will stay up
var _spawn_timer: float = 0.0


func _ready() -> void:
	_hit_player.stream = hit_sound
	add_child(_hit_player)
	reset()


## Puts every nail back in the board and clears progress.
func reset() -> void:
	_state.clear()
	_timer.clear()
	_up_time.clear()
	for i in COLS * ROWS:
		_state.append(State.DOWN)
		_timer.append(0.0)
		_up_time.append(0.0)
	hits = 0
	is_complete = false
	_spawn_timer = spawn_interval * 0.5
	progress_changed.emit(hits, nails_to_win)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return

	for i in _state.size():
		_timer[i] += delta
		match _state[i]:
			State.RISING:
				if _timer[i] >= RISE_TIME:
					_set_state(i, State.UP)
			State.UP:
				if _timer[i] >= _up_time[i]:
					_set_state(i, State.SINKING)
			State.SINKING:
				if _timer[i] >= RISE_TIME:
					_set_state(i, State.DOWN)
			State.STRUCK:
				# The hit lands at the end of the swing.
				if _timer[i] >= SWING_TIME and _timer[i] - delta < SWING_TIME:
					_on_hit_landed()
				if _timer[i] >= SWING_TIME + DRIVE_TIME + HOLD_TIME:
					_set_state(i, State.DOWN)

	if not is_complete:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = spawn_interval + randf_range(-spawn_jitter, spawn_jitter)
			_raise_random_nail()

	queue_redraw()


func _set_state(i: int, state: State) -> void:
	_state[i] = state
	_timer[i] = 0.0


func _raise_random_nail() -> void:
	var down: Array[int] = []
	var raised := 0
	for i in _state.size():
		match _state[i]:
			State.DOWN:
				down.append(i)
			State.RISING, State.UP:
				raised += 1
	if down.is_empty() or raised >= max_raised:
		return
	var i: int = down.pick_random()
	_up_time[i] = randf_range(up_time_min, up_time_max)
	_set_state(i, State.RISING)


func _gui_input(event: InputEvent) -> void:
	if is_complete:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var i := _cell_at(event.position / _px_scale())
		if i != -1 and _state[i] in [State.RISING, State.UP, State.SINKING] and _nail_frame(i) != FRAME_DOWN:
			_set_state(i, State.STRUCK)
		accept_event()


func _on_hit_landed() -> void:
	_hit_player.play()
	if is_complete:
		return
	hits += 1
	progress_changed.emit(hits, nails_to_win)
	if hits >= nails_to_win:
		is_complete = true
		completed.emit()


## Which frame of the nail sheet cell i should show right now.
func _nail_frame(i: int) -> int:
	var t := _timer[i]
	match _state[i]:
		State.RISING:
			return FRAME_DOWN if t < RISE_TIME / 2.0 else FRAME_HALF
		State.UP:
			return FRAME_UP
		State.SINKING:
			return FRAME_HALF if t < RISE_TIME / 2.0 else FRAME_DOWN
		State.STRUCK:
			if t < SWING_TIME:
				return FRAME_UP
			if t < SWING_TIME + DRIVE_TIME:
				return FRAME_HALF
			return FRAME_DOWN
	return FRAME_DOWN


func _draw() -> void:
	var s := _px_scale()
	draw_rect(Rect2(Vector2.ZERO, Vector2(BOARD_SIZE) * s), BORDER_COLOR)
	var inner := Rect2i(Vector2i(MARGIN - 1, MARGIN - 1), BOARD_SIZE - Vector2i(MARGIN - 1, MARGIN - 1) * 2)
	_fill_px(inner, BOARD_COLOR)
	# Plank seams.
	for y in range(inner.position.y + 8, inner.end.y, 9):
		_fill_px(Rect2i(inner.position.x, y, inner.size.x, 1), PLANK_LINE_COLOR)

	for i in _state.size():
		var frame := _nail_frame(i)
		var src := Rect2(frame * FRAME_SIZE, 0, FRAME_SIZE, FRAME_SIZE)
		draw_texture_rect_region(nail_texture, Rect2(Vector2(_cell_origin(i)) * s, Vector2.ONE * FRAME_SIZE * s), src)

	# Hammers are drawn last so they sit on top of neighbouring nails.
	for i in _state.size():
		if _state[i] == State.STRUCK:
			_draw_hammer(i)


func _draw_hammer(i: int) -> void:
	var t := _timer[i]
	var angle := 0.0
	if t < SWING_TIME:
		angle = lerpf(HAMMER_RAISED, 0.0, ease(t / SWING_TIME, 2.0))
	# Rest the hammer's face on top of the nail head as it's driven in.
	var nail_top := Vector2(_cell_origin(i)) + Vector2(NAIL_HEAD_X, NAIL_HEAD_TOP[_nail_frame(i)])
	var pivot := nail_top + (HAMMER_PIVOT - HAMMER_FACE)
	var s := _px_scale()
	draw_set_transform(pivot * s, angle, Vector2(s, s))
	draw_texture(hammer_texture, -HAMMER_PIVOT)
	draw_set_transform(Vector2.ZERO)


## Top-left of cell i's 16x16 frame, in sprite pixels.
func _cell_origin(i: int) -> Vector2i:
	var col := i % COLS
	@warning_ignore("integer_division")
	var row := i / COLS
	return Vector2i(MARGIN + col * CELL + CELL_PAD, MARGIN + row * CELL + CELL_PAD)


## Returns the cell under sprite pixel p, or -1.
func _cell_at(p: Vector2) -> int:
	for i in COLS * ROWS:
		if Rect2(Vector2(_cell_origin(i)), Vector2.ONE * FRAME_SIZE).grow(1).has_point(p):
			return i
	return -1


func _px_scale() -> float:
	return size.x / BOARD_SIZE.x


func _fill_px(rect: Rect2i, color: Color) -> void:
	var s := _px_scale()
	draw_rect(Rect2(Vector2(rect.position) * s, Vector2(rect.size) * s), color)

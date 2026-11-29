extends Control

## Quick-time event: open the valve. A marker sweeps back and forth along a bar;
## click (or call attempt(), which the station does on "interact") while it's
## inside the highlighted zone. A hit plays the valve-turning animation and then
## emits completed. A miss flashes red and moves the zone somewhere else.

signal completed

const FRAME_SIZE := 16
## Frames of ss_pipes.png the valve animation uses, in order. The first one is
## shown while waiting for the click.
const VALVE_FRAMES: Array[int] = [2, 3, 4, 5, 6, 2]
const FRAME_TIME := 0.15 # seconds per animation frame

const BOARD := Vector2i(96, 54) # in sprite pixels
const VALVE_SCALE := 2 # the valve sprite is drawn this many sprite pixels per texel
const VALVE_TOP := 6
const BAR := Rect2i(12, 42, 72, 5)
const ZONE_WIDTH := 0.18 # fraction of the bar
const MARKER_SPEED := 1.1 # bar lengths per second
const MISS_TIME := 0.45 # how long a miss locks out clicking

const PANEL_COLOR := Color("1d2430")
const BORDER_COLOR := Color("141b27")
const BAR_COLOR := Color("262f3d")
const ZONE_COLOR := Color("4f9a5a")
const MARKER_COLOR := Color("f2d16b")
const MISS_COLOR := Color("c0504d")
const WATER_TINT := Color("7fc4ff")

@export var pipe_texture: Texture2D = preload("res://assets/sprites/ss_pipes.png")
## Played on every step of the valve turning, like each turn in the pipe minigame.
@export var turn_sound: AudioStream = preload("res://assets/sounds/sfx_racheting.mp3")
## Played once the valve is fully open, like water reaching B in the pipe minigame.
@export var complete_sound: AudioStream = preload("res://assets/sounds/sfx_wire_connect.mp3")

var is_complete: bool = false

var _turn_player := AudioStreamPlayer.new()
var _complete_player := AudioStreamPlayer.new()
var _marker: float = 0.0 # 0..1 along the bar
var _marker_dir: float = 1.0
var _zone_start: float = 0.5
var _miss_timer: float = 0.0
var _animating: bool = false
var _anim_time: float = 0.0
var _frame_index: int = 0


func _ready() -> void:
	_turn_player.stream = turn_sound
	_complete_player.stream = complete_sound
	add_child(_turn_player)
	add_child(_complete_player)
	reset()


func reset() -> void:
	is_complete = false
	_animating = false
	_anim_time = 0.0
	_frame_index = 0
	_miss_timer = 0.0
	_marker = 0.0
	_marker_dir = 1.0
	_place_zone()
	queue_redraw()


## Tries to stop the marker. Returns true on a hit.
func attempt() -> bool:
	if is_complete or _animating or _miss_timer > 0.0:
		return false
	if _marker >= _zone_start and _marker <= _zone_start + ZONE_WIDTH:
		_animating = true
		_anim_time = 0.0
		_turn_player.play()
		queue_redraw()
		return true
	_miss_timer = MISS_TIME
	_place_zone()
	queue_redraw()
	return false


func _place_zone() -> void:
	# Keep the zone away from the very ends so it can't be hit by just waiting at a wall.
	_zone_start = randf_range(0.1, 0.9 - ZONE_WIDTH)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or is_complete:
		return
	if _animating:
		_anim_time += delta
		var idx := int(_anim_time / FRAME_TIME)
		if idx >= VALVE_FRAMES.size():
			_frame_index = VALVE_FRAMES.size() - 1
			_animating = false
			is_complete = true
			_complete_player.play()
			completed.emit()
		elif idx != _frame_index:
			_frame_index = idx
			_turn_player.play()
		queue_redraw()
		return
	if _miss_timer > 0.0:
		_miss_timer = maxf(0.0, _miss_timer - delta)
	else:
		_marker += _marker_dir * MARKER_SPEED * delta
		if _marker >= 1.0:
			_marker = 1.0
			_marker_dir = -1.0
		elif _marker <= 0.0:
			_marker = 0.0
			_marker_dir = 1.0
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		attempt()
		accept_event()


func _draw() -> void:
	_fill_px(Rect2(Vector2.ZERO, Vector2(BOARD)), BORDER_COLOR)
	_fill_px(Rect2(1, 1, BOARD.x - 2, BOARD.y - 2), PANEL_COLOR)

	# The valve.
	var s := _px_scale()
	var valve_size := FRAME_SIZE * VALVE_SCALE
	var valve_pos := Vector2((BOARD.x - valve_size) / 2.0, VALVE_TOP)
	var src := Rect2(VALVE_FRAMES[_frame_index] * FRAME_SIZE, 0, FRAME_SIZE, FRAME_SIZE)
	var tint := WATER_TINT if is_complete else Color.WHITE
	draw_texture_rect_region(pipe_texture, Rect2(valve_pos * s, Vector2.ONE * valve_size * s), src, tint)

	# The timing bar.
	var bar_color := MISS_COLOR if _miss_timer > 0.0 else BAR_COLOR
	_fill_px(Rect2(BAR).grow(1), BORDER_COLOR)
	_fill_px(Rect2(BAR), bar_color)
	if not (_animating or is_complete):
		_fill_px(Rect2(BAR.position.x + _zone_start * BAR.size.x, BAR.position.y, ZONE_WIDTH * BAR.size.x, BAR.size.y), ZONE_COLOR)
	else:
		_fill_px(Rect2(BAR), ZONE_COLOR)
	var marker_x := BAR.position.x + _marker * BAR.size.x
	_fill_px(Rect2(marker_x - 0.5, BAR.position.y - 2, 1, BAR.size.y + 4), MARKER_COLOR)


func _px_scale() -> float:
	return size.x / BOARD.x


func _fill_px(rect: Rect2, color: Color) -> void:
	var s := _px_scale()
	draw_rect(Rect2(rect.position * s, rect.size * s), color)

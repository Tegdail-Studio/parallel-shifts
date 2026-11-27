extends CharacterBody2D

@export var speed: float = 40.0
@export var walk_time_range: Vector2 = Vector2(1.0, 3.5) ## min/max seconds spent walking
@export var idle_time_range: Vector2 = Vector2(0.5, 3.0) ## min/max seconds spent standing still

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var _direction: Vector2 = Vector2.ZERO
var _timer: float = 0.0
var _walking: bool = false


func _ready() -> void:
	_start_idle()


func _process(_delta: float) -> void:
	if velocity.length() > 0:
		animated_sprite.play()
	else:
		animated_sprite.stop()

	if velocity.x < 0:
		animated_sprite.scale.x = -abs(animated_sprite.scale.x)
	elif velocity.x > 0:
		animated_sprite.scale.x = abs(animated_sprite.scale.x)


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		if _walking:
			_start_idle()
		else:
			_start_walk()

	velocity = _direction * speed if _walking else Vector2.ZERO
	move_and_slide()

	if _walking and get_slide_collision_count() > 0:
		_start_idle()


func _start_walk() -> void:
	_walking = true
	_timer = randf_range(walk_time_range.x, walk_time_range.y)
	_direction = Vector2.RIGHT.rotated(randf() * TAU)


func _start_idle() -> void:
	_walking = false
	_direction = Vector2.ZERO
	_timer = randf_range(idle_time_range.x, idle_time_range.y)


func _on_shift_state_shift(texture: ShaderMaterial, _shifted) -> void:
	material = texture

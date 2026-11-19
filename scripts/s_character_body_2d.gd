extends CharacterBody2D

@export var speed: int
@export var sprint_speed: int
@export var max_stamina: float = 100.0
@export var stamina_drain_per_second: float
@export var stamina_regen_per_second: float
@export var stamina_regen_cooldown: float

@export_group("Connected Nodes")
@export var animated_sprite: AnimatedSprite2D
@export var stamina_bar: Label
@export var stamina_regen_cooldown_timer: Timer

var stamina_bar_original_text: String
var stamina: float = 100.0

func _ready() -> void:
	stamina_bar_original_text = stamina_bar.text

func _process(_delta: float) -> void:
	if velocity.length() > 0:
		animated_sprite.play()
	else:
		animated_sprite.stop()
		
	if velocity.x < 0:
		
		animated_sprite.flip_h = true
	elif velocity.x > 0:
		animated_sprite.flip_h = false

func _physics_process(delta: float) -> void:
	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	input_vector.limit_length(1.0)
	
	var current_speed := speed
	if Input.is_action_pressed("sprint") and stamina > 0 and input_vector != Vector2.ZERO:
		current_speed = sprint_speed
		stamina = stamina - stamina_drain_per_second * delta
		stamina_regen_cooldown_timer.start(stamina_regen_cooldown)
	elif stamina < max_stamina and stamina_regen_cooldown_timer.time_left == 0:
		stamina = stamina + stamina_regen_per_second * delta
	stamina_bar.text = stamina_bar_original_text + str(int(stamina))
	
	velocity = input_vector * current_speed
	
	move_and_slide()
	print(stamina_regen_cooldown_timer.time_left)

func _on_shift_state_shift(texture: ShaderMaterial) -> void:
	material = texture

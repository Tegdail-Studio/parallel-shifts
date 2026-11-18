extends CharacterBody2D

@export var speed: int
@export var sprint_speed: int

@export_group("Connected Nodes")
@export var animated_sprite: AnimatedSprite2D
@export var stamina_bar: Label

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

func _physics_process(_delta: float) -> void:
	#this sprint system needs movement detection and the things that affect stamina need to be variables
	var current_speed := speed
	if Input.is_action_pressed("sprint") and stamina > 0:
		current_speed = sprint_speed
		stamina = stamina - 10 * _delta
	elif stamina < 100:
		stamina = stamina + 5 * _delta
	stamina_bar.text = stamina_bar_original_text + str(int(stamina))
	
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * current_speed
	velocity.limit_length(current_speed)
	
	move_and_slide()

func _on_shift_state_shift(texture: ShaderMaterial) -> void:
	material = texture

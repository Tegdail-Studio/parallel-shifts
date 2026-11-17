extends CharacterBody2D

@export var speed: int
@export var animated_sprite: AnimatedSprite2D

@export_group("Shaders")
@export var not_shifted_shader: ShaderMaterial
@export var shifted_shader: ShaderMaterial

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
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * speed
	velocity.limit_length(speed)
	
	move_and_slide()

func _on_shift_state_shift(shifted_status: Variant) -> void:
	#this function should be global
	ShiftState.shift_state()
	#above is an example of how this would be called
	if shifted_status == true:
		material = shifted_shader
	else:
		material = not_shifted_shader

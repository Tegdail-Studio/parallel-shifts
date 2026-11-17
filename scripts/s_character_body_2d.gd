extends CharacterBody2D

@export var speed: int
@export var animated_sprite: AnimatedSprite2D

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

func _on_shift_state_shift(texture: ShaderMaterial) -> void:
	material = texture

extends CharacterBody2D

@export var speed: int

func _physics_process(_delta: float) -> void:
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * speed
	velocity.limit_length(speed)
	
	move_and_slide()

extends Area2D

@export var shift_state: Node ##defaults to parent if empty
@export var collider: CollisionObject2D
@export var sprite: Sprite2D

func shift() -> void:
	if shift_state == null: shift_state = get_parent()
	
	if shift_state.shifted == true:
		collider.process_mode = Node.PROCESS_MODE_DISABLED
		sprite.hide()
	else:
		collider.process_mode = Node.PROCESS_MODE_INHERIT
		sprite.show()

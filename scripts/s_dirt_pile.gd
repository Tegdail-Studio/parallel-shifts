extends Area2D

@export var shift_state: Node
@export var collider: CollisionObject2D

func _process(_delta: float) -> void:
	if shift_state.shifted == true:
		collider.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		collider.process_mode = Node.PROCESS_MODE_INHERIT

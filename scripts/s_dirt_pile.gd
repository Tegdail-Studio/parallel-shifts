extends Area2D

@export var shift_state: Node ##defaults to parent if empty and needs to have a CharacterBody2D type variable with the player selected
@export var collider: CollisionObject2D
@export var sprite: Sprite2D

signal player_in_nono_object

func shift() -> void:
	if shift_state == null: shift_state = get_parent()
	
	if shift_state.shifted == true:
		collider.process_mode = Node.PROCESS_MODE_DISABLED
		sprite.hide()
	else:
		collider.process_mode = Node.PROCESS_MODE_INHERIT
		sprite.show()
		print(get_overlapping_bodies())
		if overlaps_body(shift_state.player):
			player_in_nono_object.emit()
			print("peenar")

extends CharacterBody2D

@export var speed: int
@export var animated_sprite: AnimatedSprite2D
@export var interact_range: float = 20.0 ## max distance to an NPC to talk to them
@export_range(0.0, 1.0) var facing_tolerance: float = 0.5 ## how directly you must face the NPC (1 = exactly)

## Direction the player last moved in; used to decide what they're facing.
var facing: Vector2 = Vector2.RIGHT
## The NPC the player is currently talking to, if any. Movement is locked while set.
var talking_to: Node2D = null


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
	if talking_to:
		velocity = Vector2.ZERO
	else:
		var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if input != Vector2.ZERO:
			facing = input.normalized()
		velocity = input * speed

	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if talking_to:
			talking_to.interact(self)
			talking_to = null
		else:
			var target := _find_interact_target()
			if target:
				talking_to = target
				target.interact(self)
		get_viewport().set_input_as_handled()


## Returns the closest interactable NPC that is in range and in front of the player.
func _find_interact_target() -> Node2D:
	var best: Node2D = null
	var best_dist := interact_range
	for npc in get_tree().get_nodes_in_group("interactable"):
		var to_npc: Vector2 = npc.global_position - global_position
		var dist := to_npc.length()
		if dist > best_dist:
			continue
		if dist > 0.0 and facing.dot(to_npc / dist) < facing_tolerance:
			continue
		best = npc
		best_dist = dist
	return best
func _on_shift_state_shift(texture: ShaderMaterial) -> void:
	material = texture

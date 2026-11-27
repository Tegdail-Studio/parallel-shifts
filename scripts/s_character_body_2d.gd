extends CharacterBody2D

@export var speed: int
@export var sprint_speed: int
@export var max_stamina: float = 100.0
@export var stamina_drain_per_second: float
@export var stamina_regen_per_second: float
@export var stamina_regen_cooldown: float

@export var interact_range: float = 20.0 ## max distance to an NPC to talk to them
@export_range(0.0, 1.0) var facing_tolerance: float = 0.5 ## how directly you must face the NPC (1 = exactly)

## Direction the player last moved in; used to decide what they're facing.
var facing: Vector2 = Vector2.RIGHT
## The NPC the player is currently talking to, if any. Movement is locked while set.
var talking_to: Node2D = null
## The truck the player is currently fueling, if any. Movement is locked while set.
var fueling_at: Node2D = null

@export_group("Footsteps")
## Loops while the player walks.
@export var walk_sound: AudioStream = preload("res://assets/sounds/sfx_walk.mp3")
## Loops while the player sprints.
@export var run_sound: AudioStream = preload("res://assets/sounds/sfx_run.mp3")

@export_group("Connected Nodes")
@export var animated_sprite: AnimatedSprite2D
@export var stamina_bar: Label
@export var stamina_regen_cooldown_timer: Timer

var stamina_bar_original_text: String
var stamina: float = 100.0

var _walk_player := AudioStreamPlayer.new()
var _run_player := AudioStreamPlayer.new()

func _ready() -> void:
	if stamina_bar:
		stamina_bar_original_text = stamina_bar.text
	else:
		push_warning("%s: stamina_bar isn't set, so stamina won't be shown" % name)
	_walk_player.stream = _looping(walk_sound)
	_run_player.stream = _looping(run_sound)
	add_child(_walk_player)
	add_child(_run_player)

func _physics_process(delta: float) -> void:
	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if is_movement_locked():
		input_vector = Vector2.ZERO
	if input_vector != Vector2.ZERO:
		facing = input_vector.normalized()
	input_vector.limit_length(1.0)
	
	if input_vector.length() > 0:
		animated_sprite.play()
	else:
		animated_sprite.stop()
		
	if input_vector.x < 0:
		animated_sprite.scale.x = -abs(animated_sprite.scale.x)
	elif input_vector.x > 0:
		animated_sprite.scale.x = abs(animated_sprite.scale.x)
	
	var current_speed := speed
	var running := false
	if Input.is_action_pressed("sprint") and stamina > 0 and input_vector != Vector2.ZERO:
		running = true
		current_speed = sprint_speed
		stamina = stamina - stamina_drain_per_second * delta
		stamina_regen_cooldown_timer.start(stamina_regen_cooldown)
		
		animated_sprite.animation = "running"
	elif stamina < max_stamina and stamina_regen_cooldown_timer.time_left == 0:
		stamina = stamina + stamina_regen_per_second * delta
		animated_sprite.animation = "walking"
	else:
		animated_sprite.animation = "walking"
  
	if stamina_bar:
		stamina_bar.text = stamina_bar_original_text + str(int(stamina))
	
	velocity = input_vector * current_speed
	
	move_and_slide()
	_update_footsteps(input_vector != Vector2.ZERO, running)

## Plays the run loop while sprinting, the walk loop while walking, and nothing while still.
func _update_footsteps(moving: bool, running: bool) -> void:
	_set_playing(_run_player, moving and running)
	_set_playing(_walk_player, moving and not running)


func _set_playing(player: AudioStreamPlayer, should_play: bool) -> void:
	if should_play and not player.playing:
		player.play()
	elif not should_play and player.playing:
		player.stop()


# A copy of the sound set to loop, so the shared imported file isn't changed.
func _looping(sound: AudioStream) -> AudioStream:
	if sound == null:
		return null
	var copy := sound.duplicate() as AudioStream
	if "loop" in copy:
		copy.loop = true
	return copy

## True while talking to an NPC, using the cable box, or fueling a truck.
func is_movement_locked() -> bool:
	return talking_to != null or fueling_at != null


func _on_shift_state_shift(texture: ShaderMaterial, _is_shifted: bool) -> void:
	material = texture

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if fueling_at:
			pass # can't interact with anything else until fueling is done
		elif talking_to:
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

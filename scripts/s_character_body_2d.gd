extends CharacterBody2D

@export var speed: int
@export var sprint_speed: int
@export var max_stamina: float = 100.0
@export var stamina_drain_per_second: float
@export var shifted_stamina_drain_per_second: float
@export var stamina_regen_per_second: float
@export var stamina_regen_cooldown: float

@export var interact_range: float = 26.0 ## max distance to an NPC to talk to them
@export_range(0.0, 1.0) var facing_tolerance: float = 0.5 ## how directly you must face the NPC (1 = exactly)

## Direction the player last moved in; used to decide what they're facing.
var facing: Vector2 = Vector2.RIGHT
## The NPC the player is currently talking to, if any. Movement is locked while set.
var talking_to: Node2D = null
## The truck the player is currently fueling, if any. Movement is locked while set.
var fueling_at: Node2D = null

@export_group("Interact Prompt")
## Shown next to whatever the player can currently interact with.
@export var interact_key_texture: Texture2D = preload("res://assets/sprites/s_interact_key.png")
## Where the prompt sits relative to the interactable's position.
@export var interact_key_offset: Vector2 = Vector2.ZERO
## Size of the prompt (1 = the sprite's full 16x16 size).
@export var interact_key_scale: float = 0.5

@export_group("Footsteps")
## Loops while the player walks.
@export var walk_sound: AudioStream = preload("res://assets/sounds/sfx_walk.mp3")
## Loops while the player sprints.
@export var run_sound: AudioStream = preload("res://assets/sounds/sfx_run.mp3")

@export_group("Connected Nodes")
@export var animated_sprite: AnimatedSprite2D
@export var stamina_bar: Label
@export var stamina_regen_cooldown_timer: Timer
@export var death_sound_player: AudioStreamPlayer

var stamina_bar_original_text: String
var stamina: float = 100.0

var _walk_player := AudioStreamPlayer.new()
var _run_player := AudioStreamPlayer.new()
var _interact_key := Sprite2D.new()

var shifted: bool

signal died(cause_of_death: String)

func _ready() -> void:
	_interact_key.texture = interact_key_texture
	_interact_key.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_interact_key.scale = Vector2.ONE * interact_key_scale
	_interact_key.top_level = true # position in world space, not relative to the player
	_interact_key.z_index = 100
	_interact_key.hide()
	add_child(_interact_key)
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
	
	if stamina <= 0:
		died.emit("exhaustion")
		_on_overworld_objects_player_in_nono_object("exhaustion")
	
	var current_speed := speed
	var running := false
	if ((Input.is_action_pressed("sprint") and input_vector != Vector2.ZERO) or shifted) and stamina > 0:
		if Input.is_action_pressed("sprint") and input_vector != Vector2.ZERO:
			running = true
			current_speed = sprint_speed
		stamina = stamina - (stamina_drain_per_second + shifted_stamina_drain_per_second) * delta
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
	_update_interact_key()


## Shows the interact key next to the closest interactable in range, but only
## while the player isn't already busy with something.
func _update_interact_key() -> void:
	var target: Node2D = null
	if not is_movement_locked():
		target = _find_interact_target()
	_interact_key.visible = target != null
	if target:
		_interact_key.global_position = target.global_position + interact_key_offset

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


func _on_shift_state_shift(texture: ShaderMaterial, is_shifted: bool) -> void:
	material = texture
	shifted = is_shifted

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
		if npc.has_method("can_interact") and not npc.can_interact():
			continue
		if dist > 0.0 and facing.dot(to_npc / dist) < facing_tolerance:
			continue
		best = npc
		best_dist = dist
	return best


func _on_overworld_objects_player_in_nono_object(_object: String) -> void:
	rotation_degrees = 90
	death_sound_player.play()

extends StaticBody2D

signal conversation_started(npc: Node)
signal conversation_ended(npc: Node)
signal mask_put_on(npc: Node)
signal mask_taken_off(npc: Node)
## Emitted when this task is finished. The shift timer listens for it to check for a win.
signal task_completed(task: Node)

const MASK_CHOICES: Array[Dictionary] = [
	{"text": "You'll burn your eyes out without that mask.", "correct": true,
		"reply": "...Yeah, alright. Arc eye's no fun."},
	{"text": "The foreman's doing safety checks today.", "correct": true,
		"reply": "Ugh, not again. Fine, mask's going on."},
	{"text": "Remember what happened to Pete's eyebrows?", "correct": true,
		"reply": "...Point taken. Mask on."},
	{"text": "Those sparks are flying right at your face.", "correct": true,
		"reply": "Huh. They are, aren't they? Better put this on."},
	{"text": "Nice weather today, huh?", "correct": false,
		"reply": "Sure. Now let me work."},
	{"text": "Real welders don't need masks, right?", "correct": false,
		"reply": "Exactly what I've been saying!"},
	{"text": "Did you hear about the new vending machine?", "correct": false,
		"reply": "Don't care. Busy."},
	{"text": "That mask makes you look silly anyway.", "correct": false,
		"reply": "Which is why it's staying off."},
	{"text": "Just squint harder.", "correct": false,
		"reply": "Already am, thanks."},
]
const CHOICES_PER_SET := 3

@export var npc_name: String = "Alan"
@export var wearing_mask: bool = false:
	set(value):
		wearing_mask = value
		if is_node_ready():
			_update_mask_visuals()
@export var conversation_portrait: Texture2D # shown in the dialogue UI while talking with his mask on
@export var unmasked_portrait: Texture2D # shown in the dialogue UI while talking with his mask off
@export_multiline var dialogue_text: String = "Can't talk long, I've got welding to do." # shown when he has his mask on
@export_multiline var unmasked_text: String = "What? I'm busy here." # shown above the choices when his mask is off

## Loops while the player is talking to Alan.
@export var welding_sound: AudioStream = preload("res://assets/sounds/sfx_welding.mp3")
## How far above this task its speech bubble sits, in pixels (to the tip of the tail).
@export var bubble_height: float = 8.0:
	set(value):
		bubble_height = value
		if is_node_ready():
			activity_bubble.position.y = -value

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var activity_bubble: ActivityBubble = $ActivityBubble

var in_conversation: bool = false

# Indices into MASK_CHOICES for the set currently on screen.
var _current_set: Array[int] = []
# Correct lines not offered yet, so all of them come up before any repeats.
var _unused_correct: Array[int] = []
var _welding_player := AudioStreamPlayer.new()


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("tasks")
	activity_bubble.position.y = -bubble_height
	animated_sprite.play("idle")
	_update_mask_visuals()
	_welding_player.stream = _looping(welding_sound)
	add_child(_welding_player)


func interact(player: Node2D) -> void:
	if not in_conversation:
		start_conversation(player)
	else:
		end_conversation()


func start_conversation(player: Node2D) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	in_conversation = true
	activity_bubble.visible = false
	# Turn to face the player.
	if player.global_position.x < global_position.x:
		animated_sprite.scale.x = -abs(animated_sprite.scale.x)
	else:
		animated_sprite.scale.x = abs(animated_sprite.scale.x)
	_welding_player.play()
	
	if wearing_mask:
		DialogueUI.open(conversation_portrait, dialogue_text)
	else:
		DialogueUI.open(_current_portrait(), unmasked_text)
		_offer_mask_choices()
	print("%s: conversation started" % npc_name)
	conversation_started.emit(self)


func end_conversation() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	in_conversation = false
	activity_bubble.visible = true
	_welding_player.stop()
	if DialogueUI.choice_selected.is_connected(_on_choice_selected):
		DialogueUI.choice_selected.disconnect(_on_choice_selected)
	DialogueUI.close()
	print("%s: conversation ended" % npc_name)
	conversation_ended.emit(self)


func put_on_mask() -> void:
	if wearing_mask:
		return
	wearing_mask = true
	print("%s: put on welding mask" % npc_name)
	mask_put_on.emit(self)
	task_completed.emit(self)


## Alan's task is done while he has his welding mask on.
func is_task_complete() -> bool:
	return wearing_mask


func take_off_mask() -> void:
	if not wearing_mask:
		return
	wearing_mask = false
	print("%s: took off welding mask" % npc_name)
	mask_taken_off.emit(self)


# Builds a set of one correct and two wrong lines and shows them in the dialogue UI.
func _offer_mask_choices() -> void:
	var correct: Array[int] = []
	var wrong: Array[int] = []
	for i in MASK_CHOICES.size():
		if MASK_CHOICES[i].correct:
			correct.append(i)
		else:
			wrong.append(i)

	if _unused_correct.is_empty():
		_unused_correct = correct.duplicate()
		_unused_correct.shuffle()
	wrong.shuffle()

	_current_set = [_unused_correct.pop_back()]
	_current_set.append_array(wrong.slice(0, CHOICES_PER_SET - 1))
	_current_set.shuffle()

	var texts := PackedStringArray()
	for i in _current_set:
		texts.append(MASK_CHOICES[i].text)
	DialogueUI.choice_selected.connect(_on_choice_selected, CONNECT_ONE_SHOT)
	DialogueUI.show_choices(texts)


func _on_choice_selected(index: int) -> void:
	var choice: Dictionary = MASK_CHOICES[_current_set[index]]
	_current_set = []
	if choice.correct:
		put_on_mask()
	DialogueUI.set_portrait(_current_portrait())
	DialogueUI.set_text(choice.reply)


func _current_portrait() -> Texture2D:
	if wearing_mask or unmasked_portrait == null:
		return conversation_portrait
	return unmasked_portrait


# A copy of the sound set to loop, so the shared imported file isn't changed.
func _looping(sound: AudioStream) -> AudioStream:
	if sound == null:
		return null
	var copy := sound.duplicate() as AudioStream
	if "loop" in copy:
		copy.loop = true
	return copy


func _update_mask_visuals() -> void:
	activity_bubble.show_alert = not wearing_mask

func _on_shift_state_shift(texture: ShaderMaterial, _shifted) -> void:
	material = texture

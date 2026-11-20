extends StaticBody2D

## Alan stands in place welding. A speech bubble with a welding mask above his head
## shows what he's doing. The player can start a conversation by pressing "interact"
## while next to him and facing him.

signal conversation_started(npc: Node)
signal conversation_ended(npc: Node)

@export var npc_name: String = "Alan"
@export var conversation_portrait: Texture2D ## shown in the dialogue UI while talking
@export_multiline var dialogue_text: String = "Can't talk long, I've got welding to do." ## shown in the textbox

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var activity_bubble: Node2D = $ActivityBubble

var in_conversation: bool = false


func _ready() -> void:
	add_to_group("interactable")
	animated_sprite.play("idle")


## Called by the player when they press interact while facing this NPC.
func interact(player: Node2D) -> void:
	if in_conversation:
		end_conversation()
	else:
		start_conversation(player)


func start_conversation(player: Node2D) -> void:
	in_conversation = true
	activity_bubble.visible = false
	DialogueUI.open(conversation_portrait, dialogue_text)
	# Turn to face the player.
	if player.global_position.x < global_position.x:
		animated_sprite.scale.x = -abs(animated_sprite.scale.x)
	else:
		animated_sprite.scale.x = abs(animated_sprite.scale.x)
	print("%s: conversation started" % npc_name)
	conversation_started.emit(self)


func end_conversation() -> void:
	in_conversation = false
	activity_bubble.visible = true
	DialogueUI.close()
	print("%s: conversation ended" % npc_name)
	conversation_ended.emit(self)


func _on_shift_state_shift(texture: ShaderMaterial, _shifted) -> void:
	material = texture

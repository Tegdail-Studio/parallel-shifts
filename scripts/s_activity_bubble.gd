class_name ActivityBubble
extends Node2D

## Distance from the bottom of the bubble texture to the tip of its tail.
const TAIL_TIP_FROM_BOTTOM := 3

@export var icon_texture: Texture2D:
	set(value):
		icon_texture = value
		if is_node_ready():
			icon.texture = value

## Shows a "!" next to the icon, e.g. to flag that something needs the player's attention.
@export var show_alert: bool = false:
	set(value):
		show_alert = value
		if is_node_ready():
			alert.visible = value

@onready var bubble: SpeechBubble = $SpeechBubble
@onready var icon: TextureRect = $SpeechBubble/Content/Icon
@onready var alert: TextureRect = $SpeechBubble/Content/Alert


func _ready() -> void:
	show()
	icon.texture = icon_texture
	alert.visible = show_alert
	bubble.minimum_size_changed.connect(bubble.reset_size)
	bubble.resized.connect(_reposition)
	bubble.reset_size()
	_reposition()


## Keep the tail tip at this node's origin as the bubble resizes.
func _reposition() -> void:
	bubble.position = Vector2(-bubble.size.x / 2.0, -bubble.size.y + TAIL_TIP_FROM_BOTTOM)

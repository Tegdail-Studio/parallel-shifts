extends CanvasLayer

## Screen-space dialogue UI (autoloaded as DialogueUI).
## Shows a textbox along the bottom of the screen with the speaker's portrait
## in the bottom-left corner, drawn on top of the textbox.

@onready var textbox: NinePatchRect = $Textbox
@onready var text_label: Label = $Textbox/Text
@onready var portrait: TextureRect = $Portrait


func _ready() -> void:
	hide()


func open(portrait_texture: Texture2D, text: String = "") -> void:
	portrait.texture = portrait_texture
	set_text(text)
	show()


func set_text(text: String) -> void:
	text_label.text = text


func close() -> void:
	hide()

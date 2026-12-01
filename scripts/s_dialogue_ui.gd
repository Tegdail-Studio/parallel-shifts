extends CanvasLayer

## Screen-space dialogue UI (autoloaded as DialogueUI).
## Shows a textbox along the bottom of the screen with the speaker's portrait
## in the bottom-left corner, drawn on top of the textbox.
##
## It can also show a list of dialogue choices above the textbox. While choices are
## showing, move_up / move_down change the selection and "interact" picks one
## (the mouse works too). Picking one hides the choices and emits choice_selected.

signal choice_selected(index: int)

const CHOICE_COLOR := Color(0.08, 0.08, 0.1, 1)
const CHOICE_SELECTED_COLOR := Color(0.75, 0.3, 0.05, 1)
const SELECTED_PREFIX := "> "
const UNSELECTED_PREFIX := "   "
## Space between the edge of the choice panel and the options.
const CHOICE_PADDING := Vector2(40, 32)
## The choice panel is never narrower than this, so short options don't look cramped.
const CHOICE_MIN_WIDTH := 600.0

@onready var textbox: NinePatchRect = $Textbox
@onready var text_label: Label = $Textbox/Text
@onready var portrait: TextureRect = $Portrait
@onready var choices_panel: NinePatchRect = $Choices
@onready var choice_list: VBoxContainer = $Choices/List
@export var voice_player: AudioStreamPlayer

var _choice_texts: PackedStringArray = []
var _selected: int = 0


func _ready() -> void:
	hide()
	choices_panel.hide()


func open(portrait_texture: Texture2D, text: String = "") -> void:
	portrait.texture = portrait_texture
	set_text(text)
	show()


func set_text(text: String) -> void:
	text_label.text = text
	voice_player.play()


func set_portrait(portrait_texture: Texture2D) -> void:
	portrait.texture = portrait_texture


func close() -> void:
	hide_choices()
	hide()


## True while the player is picking a choice.
func is_choosing() -> bool:
	return choices_panel.visible


## Shows the given options above the textbox. The first one starts selected.
func show_choices(options: PackedStringArray) -> void:
	_clear_choice_labels()
	_choice_texts = options
	_selected = 0
	for i in options.size():
		var label := Label.new()
		label.add_theme_font_override("font", text_label.get_theme_font("font"))
		label.add_theme_font_size_override("font_size", text_label.get_theme_font_size("font_size"))
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.mouse_entered.connect(_select.bind(i))
		label.gui_input.connect(_on_choice_gui_input.bind(i))
		choice_list.add_child(label)
	_refresh_choices()
	_fit_choices_panel()
	choices_panel.show()


func hide_choices() -> void:
	choices_panel.hide()
	_clear_choice_labels()
	_choice_texts = []


func _input(event: InputEvent) -> void:
	if not visible or not is_choosing():
		return
	if event.is_action_pressed("move_up"):
		_select(wrapi(_selected - 1, 0, _choice_texts.size()))
	elif event.is_action_pressed("move_down"):
		_select(wrapi(_selected + 1, 0, _choice_texts.size()))
	elif event.is_action_pressed("interact"):
		_confirm(_selected)
	else:
		return
	# Don't let the player (or anything else) also react to this press.
	get_viewport().set_input_as_handled()


func _on_choice_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_confirm(index)
		get_viewport().set_input_as_handled()


func _select(index: int) -> void:
	_selected = index
	_refresh_choices()


func _confirm(index: int) -> void:
	hide_choices()
	choice_selected.emit(index)


func _refresh_choices() -> void:
	var labels := choice_list.get_children()
	for i in labels.size():
		var label: Label = labels[i]
		var is_selected := i == _selected
		label.text = (SELECTED_PREFIX if is_selected else UNSELECTED_PREFIX) + _choice_texts[i]
		label.add_theme_color_override("font_color", CHOICE_SELECTED_COLOR if is_selected else CHOICE_COLOR)


func _clear_choice_labels() -> void:
	# Detach now so the old labels don't linger as children until the end of the frame.
	for child in choice_list.get_children():
		choice_list.remove_child(child)
		child.queue_free()


## Resizes the choice panel (it stays anchored to the bottom-right) so every option fits.
func _fit_choices_panel() -> void:
	var font := text_label.get_theme_font("font")
	var font_size := text_label.get_theme_font_size("font_size")
	# Measure each option with whichever prefix is wider, so the selection moving
	# around never pushes text past the edge.
	var widest := 0.0
	for text in _choice_texts:
		for prefix in [SELECTED_PREFIX, UNSELECTED_PREFIX]:
			widest = maxf(widest, font.get_string_size(prefix + text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var content_height := choice_list.get_combined_minimum_size().y
	var panel_size := Vector2(maxf(widest + CHOICE_PADDING.x * 2, CHOICE_MIN_WIDTH),
		content_height + CHOICE_PADDING.y * 2)

	choices_panel.offset_left = choices_panel.offset_right - ceilf(panel_size.x)
	choices_panel.offset_top = choices_panel.offset_bottom - ceilf(panel_size.y)
	choice_list.offset_left = CHOICE_PADDING.x
	choice_list.offset_top = CHOICE_PADDING.y
	choice_list.offset_right = -CHOICE_PADDING.x
	choice_list.offset_bottom = -CHOICE_PADDING.y

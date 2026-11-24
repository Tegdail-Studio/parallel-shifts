class_name PauseMenu
extends CanvasLayer

## Pause menu opened with the "pause" action (Esc / controller Start). Drop scn_pause_menu.tscn
## under a level's HUD. It pauses the tree while open and uses the same LevelManager calls as
## the ShiftTimer end screen: Resume, Restart Shift, Main Menu, Quit.
##
## It won't open while something else already has the tree paused (e.g. the shift end screen).

@onready var shift_label: Label = $Overlay/Content/ShiftLabel
@onready var resume_button: Button = $Overlay/Content/Buttons/ResumeButton
@onready var restart_button: Button = $Overlay/Content/Buttons/RestartButton
@onready var main_menu_button: Button = $Overlay/Content/Buttons/MainMenuButton
@onready var quit_button: Button = $Overlay/Content/Buttons/QuitButton


func _ready() -> void:
	# Keep running while the tree is paused so the menu can take input.
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	resume_button.pressed.connect(close)
	restart_button.pressed.connect(LevelManager.restart_level)
	main_menu_button.pressed.connect(LevelManager.go_to_main_menu)
	quit_button.pressed.connect(get_tree().quit)
	# There's nothing to quit to in a browser build.
	quit_button.visible = not OS.has_feature("web")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if visible:
			close()
		elif not get_tree().paused:
			open()
		else:
			return
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		# Press whichever button is focused.
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button:
			(focused as Button).pressed.emit()


func open() -> void:
	var shift := LevelManager.current_shift_number()
	shift_label.visible = shift > 0
	shift_label.text = "Shift %d" % shift
	show()
	get_tree().paused = true
	resume_button.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false

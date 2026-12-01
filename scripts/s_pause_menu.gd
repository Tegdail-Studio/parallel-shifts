class_name PauseMenu
extends CanvasLayer

## Pause menu opened with the "pause" action (Esc / controller Start). Drop scn_pause_menu.tscn
## under a level's HUD. It pauses the tree while open and uses the same LevelManager calls as
## the ShiftTimer end screen: Resume, Restart Shift, Main Menu, Quit.
##
## It won't open while something else already has the tree paused (e.g. the shift end screen).

@export var shift_label: Label
@export var resume_button: Button
@export var restart_button: Button
@export var main_menu_button: Button
@export var quit_button: Button
@export var confirmation_dialog: ConfirmationDialog

var was_confirmed: bool
signal confirmed_state

func _ready() -> void:
	# Keep running while the tree is paused so the menu can take input. Set here
	# rather than on each level's instance so no level can forget it.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hide()
	resume_button.pressed.connect(close)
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
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hide()
	get_tree().paused = false


func make_popup() -> bool:
	confirmation_dialog.popup()
	
	await confirmed_state
	
	if was_confirmed:
		return true
	else:
		return false


func _on_restart_button_pressed() -> void:
	await make_popup()
	if was_confirmed:
		if GameMode.hardcore:
			LevelManager.restart_game()
		else:
			LevelManager.restart_level()


func _on_main_menu_button_pressed() -> void:
	await make_popup()
	if was_confirmed:
		LevelManager.go_to_main_menu()


func _on_quit_button_pressed() -> void:
	await make_popup()
	if was_confirmed:
		get_tree().quit()


func _on_confirmation_dialog_confirmed() -> void:
	was_confirmed = true
	confirmed_state.emit()


func _on_confirmation_dialog_canceled() -> void:
	was_confirmed = false
	confirmed_state.emit()

extends Control

## Main menu: big title, Play, and a placeholder button, with Matt on the left and the main
## character on the right. There's no Quit button because the game ships as a web build.

@onready var title_label: Label = $Title
@onready var play_button: Button = $Buttons/PlayButton
@onready var placeholder_button: Button = $Buttons/PlaceholderButton


func _ready() -> void:
	title_label.text = ProjectSettings.get_setting("application/config/name", "Game Off 2026")
	play_button.pressed.connect(LevelManager.restart_game)
	placeholder_button.pressed.connect(_on_placeholder_pressed)
	play_button.grab_focus()
	_set_background_audio(false)


func _exit_tree() -> void:
	_set_background_audio(true)


## The music and ambient noises are autoloads, so they'd keep playing here. Silence them
## while the menu is up and bring them back once a level loads.
func _set_background_audio(on: bool) -> void:
	MusicPlayer.stream_paused = not on
	AmbientSounds.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _on_placeholder_pressed() -> void:
	print("Placeholder button: not hooked up yet")

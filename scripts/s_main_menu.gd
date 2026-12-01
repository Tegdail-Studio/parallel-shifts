extends Control

## Main menu: big title, Play, and Tutorial, with Matt on the left and the main
## character on the right. There's no Quit button because the game ships as a web build.

@export var title_label: Label
@export var play_button: Button
@export var tutorial_button: Button

func _ready() -> void:
	title_label.text = ProjectSettings.get_setting("application/config/name", "Parallel Shifts")
	play_button.pressed.connect(LevelManager.restart_game)
	tutorial_button.pressed.connect(LevelManager.go_to_tutorial)
	tutorial_button.grab_focus()
	_set_background_audio(false)


func _exit_tree() -> void:
	_set_background_audio(true)


## The music and ambient noises are autoloads, so they'd keep playing here. Silence them
## while the menu is up and bring them back once a level loads.
func _set_background_audio(on: bool) -> void:
	MusicPlayer.stream_paused = not on
	AmbientSounds.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

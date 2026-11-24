extends Node

## Autoload (LevelManager) that knows the order of the levels (shifts) and moves between them.
##
## Add a new level by appending its scene path to LEVELS. Each level scene is expected to
## contain a ShiftTimer, which calls go_to_next_level() / restart_level() from its end screen.
##
## The current level is worked out from the running scene, so launching a level directly
## from the editor (F6) still knows where it is in the order. A scene that isn't in LEVELS
## (e.g. the test scene) counts as "before the first level", so Next Shift goes to level one.

signal level_changed(index: int)

const LEVELS: Array[String] = [
	"res://scenes/scn_level_one.tscn",
	"res://scenes/scn_level_two.tscn",
]

## Index into LEVELS of the level being played, or -1 if the current scene isn't a listed level.
var current_index: int = -1


func _ready() -> void:
	var scene := get_tree().current_scene
	if scene:
		current_index = LEVELS.find(scene.scene_file_path)


## Shift number shown to the player (1-based), or 0 outside the listed levels.
func current_shift_number() -> int:
	return current_index + 1


func has_next_level() -> bool:
	return current_index + 1 < LEVELS.size()


func is_last_level() -> bool:
	return current_index == LEVELS.size() - 1


func go_to_level(index: int) -> void:
	if index < 0 or index >= LEVELS.size():
		push_error("LevelManager: no level at index %d" % index)
		return
	current_index = index
	_change_scene(LEVELS[index])
	level_changed.emit(index)


func go_to_next_level() -> void:
	if has_next_level():
		go_to_level(current_index + 1)


func restart_level() -> void:
	_reset_global_state()
	get_tree().reload_current_scene()


## Starts again from the first shift.
func restart_game() -> void:
	go_to_level(0)


## Placeholder: there's no main menu scene yet, so this does nothing yet.
## Used by the ShiftTimer end screen and the pause menu.
func go_to_main_menu() -> void:
	print("Main menu: not implemented yet")


func _change_scene(path: String) -> void:
	_reset_global_state()
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("LevelManager: couldn't load %s (error %d)" % [path, err])


# Autoloads survive scene changes, so clear anything a level may have left behind.
func _reset_global_state() -> void:
	get_tree().paused = false
	DialogueUI.close()

extends Button

func _ready() -> void:
	if GameMode.hardcore or LevelManager.current_index < 0:
		text = "Restart Game"
	else:
		text = "Restart Shift"

extends Button

func _ready() -> void:
	if GameMode.hardcore:
		text = "Restart Game"

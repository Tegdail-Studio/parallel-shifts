extends Button

func _ready() -> void:
	_toggled(button_pressed)


func _toggled(toggled_on: bool) -> void:
	GameMode.hardcore = toggled_on
	
	if toggled_on:
		text = "Hardcore"
	else:
		text = "Cozy"

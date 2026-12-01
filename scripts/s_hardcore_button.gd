extends CheckBox

func _ready() -> void:
	_toggled(button_pressed)


func _toggled(toggled_on: bool) -> void:
	GameMode.hardcore = toggled_on

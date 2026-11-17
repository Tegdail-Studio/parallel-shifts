extends Node

@export var shifted: bool

signal shift(shifted_status)

func _unhandled_input(_event: InputEvent) -> void:
	if Input.is_action_just_pressed("shift"):
		if shifted == false:
			shifted = true
		else:
			shifted = false
		shift.emit(shifted)

func shift_state():
	#the code in this function is just to test bc im to tired to finish this rn
	print("penis")

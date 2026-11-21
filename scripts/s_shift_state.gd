extends Node

@export var shifted: bool

@export var not_shifted_shader: ShaderMaterial
@export var shifted_shader: ShaderMaterial

signal shift(texture: ShaderMaterial, is_shifted: bool)

func _ready() -> void:
	if shifted == true:
		shift.emit(shifted_shader, shifted)
	else:
		shift.emit(not_shifted_shader, shifted)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shift"):
		if shifted == false:
			shifted = true
			shift.emit(shifted_shader, shifted)
		else:
			shifted = false
			shift.emit(not_shifted_shader, shifted)

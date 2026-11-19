extends Node

@export var shifted: bool

@export var not_shifted_shader: ShaderMaterial
@export var shifted_shader: ShaderMaterial

signal shift(texture: ShaderMaterial)

func _ready() -> void:
	if shifted == true:
		shift.emit(shifted_shader)
	else:
		shift.emit(not_shifted_shader)

func _unhandled_input(_event: InputEvent) -> void:
	if Input.is_action_just_pressed("shift"):
		if shifted == false:
			shifted = true
			shift.emit(shifted_shader)
		else:
			shifted = false
			shift.emit(not_shifted_shader)

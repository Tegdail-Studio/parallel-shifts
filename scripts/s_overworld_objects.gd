extends Node2D

@export var player: CharacterBody2D

var shifted: bool

func _on_shift_state_shift(_texture: ShaderMaterial, is_shifted: bool) -> void:
	shifted = is_shifted
	get_tree().call_group("shiftables", "shift")

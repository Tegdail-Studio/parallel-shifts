extends Node2D

@export var player: CharacterBody2D

var shifted: bool

@warning_ignore("unused_signal")
signal player_in_nono_object(object: String)

func _on_shift_state_shift(_texture: ShaderMaterial, is_shifted: bool) -> void:
	shifted = is_shifted
	get_tree().call_group("shiftables", "shift")

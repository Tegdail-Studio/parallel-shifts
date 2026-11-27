extends Node

## Autoload (AmbientSounds) that plays workshop noises (hammering, drilling) at random
## moments in the background, so the site feels busy.
##
## Every few seconds (somewhere between min_delay and max_delay) it picks one of the sounds
## at random and plays it with a slightly different volume and pitch so it doesn't sound
## repetitive. It pauses along with the game.

## The sounds to pick from. Add more (e.g. sfx_racheting) in the Inspector or here.
@export var sounds: Array[AudioStream] = [
	preload("res://assets/sounds/sfx_hammering.mp3"),
	preload("res://assets/sounds/sfx_drill.mp3"),
]
## Shortest wait between two sounds, in seconds.
@export var min_delay: float = 4.0
## Longest wait between two sounds, in seconds.
@export var max_delay: float = 12.0
## Base volume in decibels. Kept low so it sits behind the music and the player's own sounds.
@export var volume_db: float = -12.0
## Each sound is played up to this many decibels quieter or louder than volume_db.
@export var volume_variation_db: float = 3.0
## Each sound is played at a pitch up to this much lower or higher than normal.
@export var pitch_variation: float = 0.1

var _player := AudioStreamPlayer.new()
var _timer := Timer.new()


func _ready() -> void:
	add_child(_player)
	_timer.one_shot = true
	_timer.timeout.connect(_play_random_sound)
	add_child(_timer)
	_schedule_next()


func _play_random_sound() -> void:
	if not sounds.is_empty():
		_player.stream = sounds.pick_random()
		_player.volume_db = volume_db + randf_range(-volume_variation_db, volume_variation_db)
		_player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
		_player.play()
	_schedule_next()


func _schedule_next() -> void:
	_timer.start(randf_range(min_delay, max_delay))

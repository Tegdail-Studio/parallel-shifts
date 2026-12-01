extends AudioStreamPlayer

## Autoload (MusicPlayer) that plays the theme song on a loop.
##
## Because it's an autoload it survives scene changes, so the song keeps going without
## restarting when you move to the next shift or retry one. It also keeps playing while
## the game is paused (pause menu, shift end screen).

const THEME_SONG: AudioStream = preload("res://assets/sounds/m_in_game_music.mp3")

var song_progression: float = 0

## Volume of the theme song in decibels (0 = full volume).
@export var music_volume_db: float = -6.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var song := THEME_SONG.duplicate() as AudioStream
	if song is AudioStreamMP3:
		(song as AudioStreamMP3).loop = true
	stream = song
	volume_db = music_volume_db
	play(song_progression)

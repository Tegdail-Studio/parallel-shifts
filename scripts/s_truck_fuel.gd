extends Node2D

## Sits over a truck. A speech bubble with a jerry can above it shows the player
## the truck needs fuel. Pressing "interact" while next to it starts fueling:
## a countdown appears above the bubble, and when it finishes the bubble and
## text go away.

signal fueling_started(truck: Node)
signal fueled(truck: Node)
## Emitted when this task is finished. The shift timer listens for it to check for a win.
signal task_completed(task: Node)

@export var fuel_time: float = 10.0 ## seconds it takes to fuel the truck
## Loops while the truck is being fueled.
@export var fueling_sound: AudioStream = preload("res://assets/sounds/sfx_fueling.mp3")

## How far above this task its speech bubble sits, in pixels (to the tip of the tail).
@export var bubble_height: float = 16.0:
	set(value):
		bubble_height = value
		if is_node_ready():
			activity_bubble.position.y = -value

@onready var activity_bubble: Node2D = $ActivityBubble
@onready var countdown_label: Label = $TextAnchor/CountdownLabel
@onready var fuel_timer: Timer = $FuelTimer

var is_fueling: bool = false
var is_fueled: bool = false
var _fueling_player: Node2D = null
var _fueling_sound_player := AudioStreamPlayer.new()


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("tasks")
	activity_bubble.position.y = -bubble_height
	fuel_timer.one_shot = true
	fuel_timer.timeout.connect(_on_fuel_timer_timeout)
	if fueling_sound:
		var sound := fueling_sound.duplicate() as AudioStream
		if "loop" in sound:
			sound.loop = true
		_fueling_sound_player.stream = sound
	add_child(_fueling_sound_player)
	set_process(false)


## Called by the player when they press interact while facing the truck.
func interact(player: Node2D) -> void:
	# Fueling isn't a conversation, so don't leave the player "talking" to the truck
	# (otherwise their next interact press would just come back here).
	if "talking_to" in player and player.talking_to == self:
		player.talking_to = null
	if is_fueling or is_fueled:
		return
	start_fueling()
	# Hold the player in place until fueling is done.
	if "fueling_at" in player:
		player.fueling_at = self
		_fueling_player = player


## Once fueling has started (or finished) there's nothing left to do here,
## so the player won't target the truck or see the interact prompt over it.
func can_interact() -> bool:
	return not is_fueling and not is_fueled


func start_fueling() -> void:
	is_fueling = true
	fuel_timer.start(fuel_time)
	_update_text()
	countdown_label.show()
	_fueling_sound_player.play()
	set_process(true)
	fueling_started.emit(self)


func _process(_delta: float) -> void:
	_update_text()


func _update_text() -> void:
	var seconds := int(ceil(fuel_timer.time_left))
	countdown_label.text = "Fueling: %d %s remaining" % [seconds, "second" if seconds == 1 else "seconds"]


func _on_fuel_timer_timeout() -> void:
	is_fueling = false
	is_fueled = true
	set_process(false)
	_fueling_sound_player.stop()
	countdown_label.hide()
	activity_bubble.hide()
	if _fueling_player and _fueling_player.fueling_at == self:
		_fueling_player.fueling_at = null
	_fueling_player = null
	print("Truck: fueled")
	fueled.emit(self)
	task_completed.emit(self)


func is_task_complete() -> bool:
	return is_fueled

extends AnimatableBody2D

## Juan, the tutorial guide. The player is back at work after medical leave for a
## concussion, and Juan walks them through a refresher shift, explaining each task.
## When he has something new to say he shows a "!" bubble, and starts talking on his
## own once the player walks up to him. Press "interact" to go to the next line. You
## can also talk to him again at any time to hear the current step again.
##
## Put the steps in `tasks` in the order he should explain them. He waits by the
## current step until it's done, then walks on to the next. Steps finished early
## are skipped. A step is either a task (it has is_task_complete()) or a node in the
## "shiftables" group, like a dirt pile: that one's done once the player has walked
## into it while shifted, then come back out and shifted back. His lines for each step
## are picked by the step's script file name (see TASK_LINES). In the lines, {action}
## becomes the key bound to that input action.
##
## Juan is in the "tasks" group himself, and only counts as complete once every step is
## done and he's said his goodbye (OUTRO). That way the shift doesn't end the moment the
## last real task is finished, before he's covered any steps that come after it.


signal conversation_started(npc: Node)
signal conversation_ended(npc: Node)
## Emitted once he's finished the tutorial. The shift timer listens for it to check for a win.
signal task_completed(task: Node)

var INTRO: Array[String] = [
	"Hey, look who's back! Good to see you on your feet again. How's the head?",
	"Boss wants me to walk you through a shift before you're back on your own. Just a refresher, no pressure.",
	"Walk with {move_up}{move_left}{move_down}{move_right}. Hold %s to hurry, but don't overdo it. You'll run out of breath.",
	"When you're next to something you can use, press {interact}. A speech bubble over something means it needs doing.",
	"Get every job done before the clock runs out and that's the shift. Come on, I'll go with you.",
]

## Said once every step is done. The tutorial ends when he's finished.
const OUTRO: Array[String] = [
	"See? Everything's right back where it was once you flip back. Don't ask me how that works.",
	"Anyway, that's everything. You haven't missed a beat. Welcome back.",
	"Take it easy out there, yeah? And if your head starts acting up, tell someone.",
]

const TASK_LINES := {
	"s_truck_fuel.gd": [
		"First up, the truck. Same as always, someone left it running on empty.",
		"Face it and press {interact} to start fueling. You're stuck there till the tank's full, so on a real shift, get it going early.",
	],
	"s_nail_board.gd": [
		"Nice, you've still got it. Next, this board's got loose nails popping up all over.",
		"Press {interact} to grab the hammer, then click the nails as they pop up. Knock enough of them down and it's fixed.",
		"Put the hammer down with {interact}. Stop before you're done and you have to start over.",
	],
	"s_cable_box.gd": [
		"The cable box is a mess again. Press {interact} to open it.",
		"Drag each wire from the left over to the terminal of the same colour. Hook them all up and the box is fixed.",
	],
	"s_pipe_station.gd": [
		"These pipes are all twisted around. Open them up with {interact}.",
		"Pick a pipe with the movement keys or the mouse, and press {interact} or click to turn it. Get water flowing from A to B.",
		"Press {pause} to back out, but you'll get a whole new puzzle next time.",
	],
	"s_valve_station.gd": [
		"This valve's jammed. Get on it with {interact}.",
		"A marker sweeps along the bar. Press {interact} or click while it's in the green zone. Miss, and the zone moves.",
	],
	"s_dirt_pile.gd": [
		"Before we wrap up. The doctor said that knock to the head might make things look... flipped, sometimes. Colours all inside out.",
		"You can flip it yourself with {shift}. And while it's flipped, some stuff, like this dirt pile, just isn't there anymore.",
		"Go on, press {shift} and walk right into the pile. You'll go straight through it.",
		"Then get out the other side and flip back with {shift}. Just don't flip back while you're standing in it.",
	],
	"s_alan.gd": [
		"That's Alan. He's still welding without his mask on. Some things never change.",
		"Talk to him with {interact} and pick the line that'll get him to put it on. Choose with {move_up}/{move_down} and {interact}.",
		"Once his mask's on, come find me. There's one more thing I need to ask you about.",
	],
}

## Overrides stand_offset for specific steps, by script file name, where the default
## puts him in the way.
const TASK_STAND_OFFSETS := {
	"s_nail_board.gd": Vector2(-16, 28),
}

## Said for a step with no entry in TASK_LINES.
const FALLBACK_LINES: Array[String] = [
	"See the speech bubble on this one? Walk up to it and press {interact}.",
]

@export var npc_name: String = "Juan"
## The player he walks with. Defaults to the first node in the "player" group, or a sibling called Player.
@export var player: Node2D
## The steps to explain, in order: tasks, or shiftables like a dirt pile.
@export var tasks: Array[Node] = []
## Needed for shiftable steps. Defaults to a sibling called ShiftState.
@export var shift_state: Node
## Shown in the dialogue UI while talking to him.
@export var conversation_portrait: Texture2D
@export var speed: float = 45.0
## Where he stands relative to the task he's explaining.
@export var stand_offset: Vector2 = Vector2(-16, 14)
## Where he stands relative to a shiftable step, so he isn't standing inside it.
@export var shiftable_stand_offset: Vector2 = Vector2(-36, 8)
## How close the player has to be for him to start talking on his own.
@export var talk_range: float = 36.0
## How close the player has to be to the step he's about to explain for him to start
## talking, even if he hasn't got there yet. Keep it above the player's interact_range.
@export var step_talk_range: float = 40.0
## How far above him his speech bubble sits, in pixels (to the tip of the tail).
@export var bubble_height: float = 10.0:
	set(value):
		bubble_height = value
		if is_node_ready():
			activity_bubble.position.y = -value

@export var animated_sprite: AnimatedSprite2D
@export var activity_bubble: ActivityBubble

var in_conversation: bool = false

## -1 while on the intro, then an index into `tasks`. Equal to tasks.size() once they're all done.
var _step: int = -1
var _lines: Array[String] = []
var _line: int = 0
## Whether the player has heard everything he has to say about the current step.
var _heard: bool = false
var _target: Vector2
var _moving: bool = false
## Shiftable steps the player has walked into while shifted.
var _walked_into: Array[Node] = []
## Shiftable steps the player has walked into while shifted, then left and shifted back.
var _done_shiftables: Array[Node] = []
## True once every step is done and he's said his goodbye.
var _finished: bool = false


func _ready() -> void:
	if OS.has_feature("web"):
		INTRO[2] = INTRO[2] % "SPACE"
	else:
		INTRO[2] = INTRO[2] % "CtRL"
	add_to_group("interactable")
	add_to_group("tasks")
	activity_bubble.position.y = -bubble_height
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		player = get_parent().get_node_or_null("Player") as Node2D
	if player == null:
		push_warning("%s: no player set, so he won't start talking on his own" % name)
	if shift_state == null:
		shift_state = get_parent().get_node_or_null("ShiftState")
	for task in tasks:
		if task and task.has_signal("task_completed"):
			task.connect("task_completed", _on_task_completed)
	_target = global_position
	_lines = INTRO
	_update_bubble()


func _physics_process(delta: float) -> void:
	var to_target := _target - global_position
	_moving = to_target.length() > 0.5 and not in_conversation
	if _moving:
		global_position = global_position.move_toward(_target, speed * delta)
		_face(to_target.x)

	if _moving:
		animated_sprite.play()
	else:
		animated_sprite.stop()
		animated_sprite.frame = 0

	_check_shiftable_step()

	if _should_start_talking():
		if "talking_to" in player:
			player.talking_to = self
		start_conversation(player)


## Starts talking when he has something new to say and the player isn't busy, once
## the player is either close to him (after he's reached his spot) or close to the
## step he's about to explain. The second one matters when the player gets to a task
## before he does, so they don't start it without hearing him first.
func _should_start_talking() -> bool:
	if _heard or in_conversation or player == null:
		return false
	if get_tree().paused or DialogueUI.visible:
		return false
	if player.has_method("is_movement_locked") and player.is_movement_locked():
		return false
	# The goodbye starts right away: the player has just finished the last step and
	# may have ended up on the far side of it.
	if _step >= tasks.size():
		return true
	if not _moving and global_position.distance_to(player.global_position) <= talk_range:
		return true
	var step := _step_node(_step) as Node2D
	if step:
		return step.global_position.distance_to(player.global_position) <= step_talk_range
	return false


func _step_node(index: int) -> Node:
	if index < 0 or index >= tasks.size():
		return null
	return tasks[index]


## Called by the player when they press interact while facing him (or while talking to him).
func interact(p: Node2D) -> void:
	if not in_conversation:
		start_conversation(p)
		return
	_line += 1
	if _line < _lines.size():
		DialogueUI.set_text(_format(_lines[_line]))
		# The player stops talking to whatever it was talking to after each press,
		# so keep it talking to Juan until he's finished.
		if "talking_to" in p:
			p.set_deferred("talking_to", self)
	else:
		end_conversation()


func start_conversation(p: Node2D) -> void:
	in_conversation = true
	_line = 0
	if p:
		_face(p.global_position.x - global_position.x)
	DialogueUI.open(conversation_portrait, _format(_lines[0]))
	_update_bubble()
	conversation_started.emit(self)


func end_conversation() -> void:
	in_conversation = false
	DialogueUI.close()
	_heard = true
	if _step == -1:
		_advance()
	_update_bubble()
	conversation_ended.emit(self)
	if _step >= tasks.size() and not _finished:
		_finished = true
		print("%s: tutorial finished" % npc_name)
		task_completed.emit(self)


## The tutorial is done once every step is finished and he's said his goodbye.
func is_task_complete() -> bool:
	return _finished


## Moves on to the first task that isn't done yet and walks over to it.
func _advance() -> void:
	_step = tasks.size()
	for i in tasks.size():
		var task := tasks[i]
		if task and not _is_step_done(task):
			_step = i
			break
	if _step >= tasks.size():
		# Every step is done: stay put and say goodbye.
		_lines = OUTRO
		_heard = false
		_update_bubble()
		return
	var task := tasks[_step]
	_lines = _lines_for(task)
	_heard = false
	if task is Node2D:
		var offset := shiftable_stand_offset if _is_shiftable(task) else stand_offset
		var script: Script = task.get_script()
		if script and TASK_STAND_OFFSETS.has(script.resource_path.get_file()):
			offset = TASK_STAND_OFFSETS[script.resource_path.get_file()]
		_target = (task as Node2D).global_position + offset
	_update_bubble()


func _on_task_completed(task: Node) -> void:
	if _step >= 0 and _step < tasks.size() and tasks[_step] == task:
		_advance()


func _is_shiftable(step: Node) -> bool:
	return step.is_in_group("shiftables") and not step.has_method("is_task_complete")


func _is_step_done(step: Node) -> bool:
	if step.has_method("is_task_complete"):
		return step.call("is_task_complete")
	if _is_shiftable(step):
		return step in _done_shiftables
	return true


## A shiftable step is done once the player has walked into it while shifted, then
## come back out and shifted back.
func _check_shiftable_step() -> void:
	var step := _step_node(_step)
	if step == null or player == null or shift_state == null:
		return
	if not _is_shiftable(step) or not (step is Area2D):
		return
	var inside := (step as Area2D).overlaps_body(player)
	var shifted: bool = shift_state.get("shifted")
	if not step in _walked_into:
		if inside and shifted:
			_walked_into.append(step)
	elif not inside and not shifted:
		_done_shiftables.append(step)
		_advance()


func _lines_for(task: Node) -> Array[String]:
	var script: Script = task.get_script()
	if script:
		var key := script.resource_path.get_file()
		if TASK_LINES.has(key):
			var lines: Array[String] = []
			lines.assign(TASK_LINES[key])
			return lines
	return FALLBACK_LINES


## Replaces each {action} with the key bound to that input action.
func _format(text: String) -> String:
	var keys := {}
	for action in InputMap.get_actions():
		if text.contains("{%s}" % action):
			keys[String(action)] = _key_name(action)
	return text.format(keys)


func _key_name(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key := event as InputEventKey
			if key.keycode != KEY_NONE:
				return key.as_text_keycode()
			return key.as_text_physical_keycode()
	return String(action)


func _face(dx: float) -> void:
	if dx < 0:
		animated_sprite.scale.x = -abs(animated_sprite.scale.x)
	elif dx > 0:
		animated_sprite.scale.x = abs(animated_sprite.scale.x)


func _update_bubble() -> void:
	activity_bubble.visible = not _heard and not in_conversation
	activity_bubble.show_alert = true


func _on_shift_state_shift(texture: ShaderMaterial, _shifted) -> void:
	material = texture

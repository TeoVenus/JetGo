@tool
class_name Elevator
extends Node2D
## The section elevator (see docs/GDD.md, Between sections): a cabin on the
## top platform of a section. When the worker lands there, the rules node
## (main.gd) walks him in, closes the doors and sends the cabin up, then moves
## on to the next section, where another cabin comes up beside the start
## platform and he walks out onto it, so the ride is one climb. It decides
## nothing. Only a `solid` cabin collides: the arrival cabin's floor, once it
## has come up, is a floor beside the start platform he can land on again.
##
## The node's position is the middle of the cabin's floor, level with the
## platform's top. The elevator sits a layer back, in front of the background
## and behind the platforms and the worker, its cable behind the cabin. Only
## while it holds the worker (he stands inside as the doors move) does the
## cabin come forward, its frame and doors (the Front child, one z step up)
## in front of him, so the doors shut and open on him.
## The look is a PixelLab drawing (art_source/elevator/elevator.md): frame,
## doors and floor slab are regions of one sheet, built by
## art_source/elevator/elevator.py.
##
## Its sounds (docs/AUDIO.md, Elevator) follow its moves: the doors' rattling
## slide, the hoist motor's drone while it rides (fading in as it sets off and
## out as it stops) and a thunk as it arrives. It only moves while the worker
## rides it, so they play at their sound board levels, no fade with distance,
## and only once audio is allowed (AudioGate).

const SHEET := preload("res://elevator/sprites/elevator.png")
## The cabin, its hoist bracket included, from its floor line up.
const SIZE := Vector2(56, 70)
## The shut doors, in the cabin's frame (the node at the floor's middle):
## 20 px each, sliding out behind the frame's posts.
const DOORS := Rect2(-20, -52, 40, 51)
## The floor slab under the cabin, below its floor line.
const FLOOR_DEPTH := 4.0
## Where each part is on the sheet.
const SHEET_FRAME := Rect2(0, 0, 56, 70)
const SHEET_DOORS := Rect2(56, 0, 40, 51)
const SHEET_FLOOR := Rect2(0, 70, 56, 4)

const COLOR_INSIDE := Color("181425")
const COLOR_CABLE := Color("181425")
## How far the cable reaches from where the cabin stops: past any view.
const CABLE_LENGTH := 800.0
## The cabin's layer, behind the platforms and the worker, and its layer
## while it holds him.
const BACK_Z := -2
const HOLD_Z := 0
## The cable's layer, fixed (it does not follow the cabin): behind the cabin.
const CABLE_Z := -4

const DOORS_SOUND: AudioStream = preload("res://elevator/sounds/elevator_doors.wav")
const MOTOR_SOUND: AudioStream = preload("res://elevator/sounds/elevator_motor.wav")
const ARRIVE_SOUND: AudioStream = preload("res://elevator/sounds/elevator_arrive.wav")
## Seconds the motor's drone takes to swell in as the cabin sets off and to
## die away once it stops.
const MOTOR_FADE_IN := 0.15
const MOTOR_FADE_OUT := 0.25

## The worker stands on the floor (its slab, level with the platform's top).
## Off for the exit cabin, whose floor stands on the top platform: landing
## there must count as landing on the exit.
@export var solid := false:
	set(value):
		solid = value
		if is_node_ready():
			_floor_shape.disabled = not solid

## How far the doors are open: 1 open, 0 shut.
@export_range(0.0, 1.0, 0.01) var doors_open := 1.0:
	set(value):
		doors_open = value
		if is_node_ready():
			_front.queue_redraw()
## Whether the cable also runs down from where the cabin stops, out of the
## bottom of the view: for a cabin that comes up from below.
@export var cable_below := false:
	set(value):
		cable_below = value
		if is_node_ready():
			_cable.queue_redraw()

@onready var _front: Node2D = $Front
## The cable stays where it hangs while the cabin moves along it.
var _cable := Node2D.new()
var _floor := Node2D.new()
var _floor_body := StaticBody2D.new()
var _floor_shape := CollisionShape2D.new()
var _doors_sound: AudioStreamPlayer
var _motor_sound: AudioStreamPlayer
var _arrive_sound: AudioStreamPlayer
## The motor's drone fade, 0 (silent) to 1, and whether the cabin is moving.
var _motor_fade := 0.0
var _riding := false


func _ready() -> void:
	z_index = BACK_Z
	_front.draw.connect(_draw_front)
	_cable.name = "Cable"
	_cable.top_level = true
	_cable.z_as_relative = false
	_cable.z_index = CABLE_Z
	_cable.draw.connect(_draw_cable)
	add_child(_cable)
	_cable.global_position = global_position
	_floor.name = "Floor"
	_floor.z_index = -1
	_floor.draw.connect(_draw_floor)
	add_child(_floor)
	var slab := RectangleShape2D.new()
	slab.size = Vector2(SIZE.x, FLOOR_DEPTH)
	_floor_shape.shape = slab
	_floor_shape.position = Vector2(0, FLOOR_DEPTH / 2.0)
	_floor_shape.disabled = not solid
	_floor_body.name = "FloorBody"
	_floor_body.add_child(_floor_shape)
	add_child(_floor_body)
	_doors_sound = _add_sound(&"DoorsSound", DOORS_SOUND)
	_motor_sound = _add_sound(&"MotorSound", MOTOR_SOUND)
	_arrive_sound = _add_sound(&"ArriveSound", ARRIVE_SOUND)


## Brings the cabin forward so its doors move in front of the worker inside
## (true), or sends it back behind him (false).
func hold_worker(holding: bool) -> void:
	z_index = HOLD_Z if holding else BACK_Z


## Whether the cabin is forward, holding the worker.
func holds_worker() -> bool:
	return z_index == HOLD_Z


## Where the worker stands inside, global x: the middle of the door.
func door_x() -> float:
	return global_position.x


## The doors' sound player.
func doors_player() -> AudioStreamPlayer:
	return _doors_sound


## The hoist motor's sound player.
func motor_player() -> AudioStreamPlayer:
	return _motor_sound


## The arrival thunk's player.
func arrive_player() -> AudioStreamPlayer:
	return _arrive_sound


## Slides the doors shut over `seconds`.
func close_doors(seconds: float) -> void:
	_play_doors(seconds)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, ^"doors_open", 0.0, seconds)
	await tween.finished


## Slides the doors open over `seconds`.
func open_doors(seconds: float) -> void:
	_play_doors(seconds)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, ^"doors_open", 1.0, seconds)
	await tween.finished


## Brings the cabin up to where it stands from `distance` pixels below, over
## `seconds`, slowing to a stop.
func arrive(distance: float, seconds: float) -> void:
	var floor_y := position.y
	position.y += distance
	hold_worker(false)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, ^"position:y", floor_y, seconds) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_set_riding(true)
	await tween.finished
	_set_riding(false)
	if AudioGate.is_open:
		_arrive_sound.volume_db = Tuning.current().elevator_arrive_volume
		_arrive_sound.play()


## Pulls the cabin up `distance` pixels over `seconds`, slow at first.
func rise(distance: float, seconds: float) -> void:
	hold_worker(false)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, ^"position:y", position.y - distance, seconds) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_set_riding(true)
	await tween.finished
	_set_riding(false)


func _physics_process(delta: float) -> void:
	if _motor_fade <= 0.0 and not _riding:
		return
	_motor_fade = move_toward(_motor_fade, 1.0 if _riding else 0.0,
			delta / (MOTOR_FADE_IN if _riding else MOTOR_FADE_OUT))
	if _motor_fade <= 0.0:
		_motor_sound.stop()
		return
	if not _motor_sound.playing and AudioGate.is_open:
		_motor_sound.play()
	_motor_sound.volume_db = Tuning.current().elevator_motor_volume + linear_to_db(_motor_fade)


func _set_riding(riding: bool) -> void:
	_riding = riding and not Engine.is_editor_hint()


func _play_doors(seconds: float) -> void:
	if not AudioGate.is_open or Engine.is_editor_hint():
		return
	_doors_sound.volume_db = Tuning.current().elevator_doors_volume
	# Fitted to the doors' time, so the bump lands as they finish.
	_doors_sound.pitch_scale = clampf(DOORS_SOUND.get_length() / seconds, 0.5, 2.0)
	_doors_sound.play()


func _add_sound(sound_name: StringName, stream: AudioStream) -> AudioStreamPlayer:
	var sound := AudioStreamPlayer.new()
	sound.name = sound_name
	sound.bus = &"SFX"
	sound.stream = stream
	add_child(sound)
	return sound


func _draw() -> void:
	# The inside, seen through the open doors, behind the worker.
	draw_rect(DOORS, COLOR_INSIDE)


## A 2 px line through the middle of the hoist bracket on the roof.
func _draw_cable() -> void:
	var bottom := CABLE_LENGTH if cable_below else 0.0
	_cable.draw_rect(Rect2(-1, -CABLE_LENGTH, 2, CABLE_LENGTH + bottom), COLOR_CABLE)


## The slab the worker stands on inside, level with the platform's top.
func _draw_floor() -> void:
	_floor.draw_texture_rect_region(SHEET, Rect2(-SIZE.x / 2.0, 0, SHEET_FLOOR.size.x,
			SHEET_FLOOR.size.y), SHEET_FLOOR)


func _draw_front() -> void:
	# The doors first, so they slide out behind the frame's posts.
	var half := DOORS.size.x / 2.0
	var tucked := floorf(half * doors_open)
	if tucked < half:
		var shown := half - tucked
		# The left door's inner part, from the left edge of the opening.
		_front.draw_texture_rect_region(SHEET, Rect2(DOORS.position, Vector2(shown, DOORS.size.y)),
				Rect2(SHEET_DOORS.position + Vector2(tucked, 0), Vector2(shown, DOORS.size.y)))
		# The right door's inner part, up to the right edge of the opening.
		_front.draw_texture_rect_region(SHEET,
				Rect2(DOORS.position + Vector2(half + tucked, 0), Vector2(shown, DOORS.size.y)),
				Rect2(SHEET_DOORS.position + Vector2(half, 0), Vector2(shown, DOORS.size.y)))
	_front.draw_texture_rect_region(SHEET, Rect2(Vector2(-SIZE.x / 2.0, -SIZE.y), SIZE), SHEET_FRAME)

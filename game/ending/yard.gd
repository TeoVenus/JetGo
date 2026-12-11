@tool
class_name Yard
extends Node2D
## The plant yard outside the dock door on the last screen: the stage of the
## ending (docs/GDD.md, Ending). Landing on the dock floor ends the climb: the
## worker walks out to `Stand`, and as he passes `Door` the camera pans to
## `View`, a whole screen of the yard with the door at its left edge
## (main.gd). Its origin is the dock floor's right end, at its top: the yard's
## ground (`Ground`, ending/sprites/yard_ground.png) runs on from there at the
## same height. Presentation only: nothing here collides.
##
## The ending's scene (play(), docs/GDD.md, Ending), once the worker stands
## here: the player is hidden and this stage's own Worker takes his place.
## His jetpack sputters out with a puff of smoke, he takes it off and sets it
## down, pulls off his mask and drops it, and sinks to his knees, breathing
## hard (ending/sprites/ending_worker_frames.tres; what he sets down stays on
## the ground as GroundJetpack and GroundMask),
## the loading bay caves in behind him (the quake's shake and rumble, the
## wall over the door crumbling into a heap of rubble that blocks it, dust
## bursting out of the door), far off the factory's chimney topples
## (`Chimney`), a silence, then the music comes in and the camera rises slowly
## into the sky. `finished` comes at the top: the end card's moment.

signal finished

## When each moment comes, in seconds from the start of play().
const SPUTTER_AT := 0.8
const JETPACK_OFF_AT := 1.8
const UNMASK_AT := 3.6
const KNEEL_AT := 5.4
const CAVE_IN_AT := 7.2
const CHIMNEY_AT := 8.8
const MUSIC_AT := 11.2
const RISE_AT := 11.7
## The cave-in's shake (px at its start) and how long it rolls on, s.
const CAVE_IN_SHAKE := 3.0
const CAVE_IN_SECONDS := 3.0
## The cave-in's frames a second (`CaveIn`, its frames in a row); the dock
## door's art keeps this many rows above it, the rest is in its frames.
const CAVE_IN_FPS := 8.0
const DOOR_KEPT_ROWS := 80
## Where the door's art sits in a cave-in frame, from the frame's left.
const CAVE_IN_DOOR_X := 16
## The chimney's fall, frames a second (`Chimney`, frame 0 standing).
const CHIMNEY_FPS := 6.0
## How far the camera rises into the sky, px, and over how long, s.
const RISE := 128
const RISE_SECONDS := 9.0
## The end comes at the top of the rise.
const END_AT := RISE_AT + RISE_SECONDS
## Seconds the music takes to fade in.
const MUSIC_FADE := 3.0
## Where the dust bursts out, from the origin: the door's opening.
const DOOR_DUST := Vector2(-176, -24)
## The jetpack's nozzle on the Worker, facing right.
const NOZZLE := Vector2(-14, -16)
## What he drops stays on the ground once his clip ends: the clip, and the
## sprite left in its place.
const DROPS := {&"jetpack_off": ^"GroundJetpack", &"unmask": ^"GroundMask"}
## Where each dropped thing lands, from his feet (its top left): where his
## clips leave them (art_source/ending/relief.md).
const DROP_AT := {^"GroundJetpack": Vector2(-29, -29), ^"GroundMask": Vector2(9, -14)}
## The colors of the sky above the picture (its top row) and of the dust
## and smoke (docs/ART.md, Color roles).
const SKY_TOP := Color("3a4466")
## The sky's picture (levels/backgrounds/surface.png) stands on the ground's
## top: its top edge is this far up.
const SKY_HEIGHT := 336
const DUST: Array[Color] = [Color("733e39"), Color("b86f50"), Color("c28569"), Color("e8b796")]
const SMOKE: Array[Color] = [Color("3a4466"), Color("5a6988"), Color("8b9bb4")]

## Below the ground's picture (`Ground`, its top on the origin) the earth goes
## on dark this far, px, so the pan from the shaft never shows past it.
const EARTH_HEIGHT := 176
const EARTH := Color("181425")

## The dock door's art, cut down to its top when the wall over the door caves
## in (`CaveIn` draws the rest, falling).
@export var dock_door: Sprite2D

var _playing := false
var _tween: Tween
var _tuning := Tuning.current()
var _sputter_sound: AudioStreamPlayer
var _cave_in_sound: AudioStreamPlayer
var _music: AudioStreamPlayer
var _puff: CPUParticles2D
var _door_dust: CPUParticles2D

@onready var _worker: AnimatedSprite2D = $Worker
@onready var _quake: Quake = $Quake
@onready var _cave_in_art: Sprite2D = $CaveIn
@onready var _chimney: Sprite2D = $Chimney


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_worker.visible = false
	_cave_in_art.visible = false
	if dock_door != null:
		_cave_in_art.global_position = dock_door.global_position \
				+ Vector2(-CAVE_IN_DOOR_X, DOOR_KEPT_ROWS)
	for drop: NodePath in DROPS.values():
		var dropped := get_node(drop) as Sprite2D
		dropped.visible = false
		dropped.position = _worker.position + DROP_AT[drop]
	_worker.position = ($Stand as Marker2D).position
	_worker.animation_finished.connect(_on_worker_finished)
	# Stand-ins until the ending's own sounds and music are made (docs/AUDIO.md).
	_sputter_sound = _add_sound(&"Sputter", preload("res://player/sounds/launch_small.wav"))
	_cave_in_sound = _add_sound(&"CaveIn", preload("res://intro/sounds/quake.wav"))
	_music = _add_sound(&"Music", preload("res://ui/title/sounds/title_theme.ogg"))
	_music.bus = &"Music"
	_puff = _add_burst(&"Puff", _worker.position + NOZZLE, 16, Vector2(-1, -0.6), 30.0, SMOKE)
	_puff.lifetime = 1.8
	_puff.gravity = Vector2(0, -12)
	_door_dust = _add_burst(&"DoorDust", DOOR_DUST, 220, Vector2(1, -0.15), 220.0, DUST)
	_door_dust.lifetime = 4.0
	_door_dust.explosiveness = 0.5
	_door_dust.spread = 35.0
	_door_dust.scale_amount_max = 7.0
	_door_dust.gravity = Vector2(0, -5)
	_door_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_door_dust.emission_rect_extents = Vector2(4, 24)


## Plays the ending with the worker at the stand; `finished` comes at the top
## of the rise.
func play() -> void:
	_playing = true
	_worker.visible = true
	_worker.play(&"idle")
	_tween = create_tween().set_parallel(true)
	_tween.tween_callback(_sputter).set_delay(SPUTTER_AT)
	_tween.tween_callback(_worker.play.bind(&"jetpack_off")).set_delay(JETPACK_OFF_AT)
	_tween.tween_callback(_worker.play.bind(&"unmask")).set_delay(UNMASK_AT)
	_tween.tween_callback(_worker.play.bind(&"kneel")).set_delay(KNEEL_AT)
	_tween.tween_callback(_cave_in).set_delay(CAVE_IN_AT)
	_tween.tween_callback(_topple_chimney).set_delay(CHIMNEY_AT)
	_tween.tween_callback(_start_music).set_delay(MUSIC_AT)
	_tween.tween_callback(_rise).set_delay(RISE_AT)
	_tween.tween_callback(_finish).set_delay(END_AT)


## Whether the ending is playing now.
func is_playing() -> bool:
	return _playing


## The view at the top of the rise, in the world.
func sky_view() -> Rect2:
	return Rect2(view().position - Vector2(0, RISE), view().size)


## The screen the camera shows in the ending, in the world.
func view() -> Rect2:
	var frame := $View as ReferenceRect
	return Rect2(frame.global_position, frame.size)


## Where the worker stops in the yard: x of his feet.
func stand_x() -> float:
	return ($Stand as Marker2D).global_position.x


## The door's outer face: the camera pans to the yard as he passes it.
func door_x() -> float:
	return ($Door as Marker2D).global_position.x


## What he dropped stays on the ground; on his knees he goes on breathing
## hard.
func _on_worker_finished() -> void:
	if DROPS.has(_worker.animation):
		(get_node(DROPS[_worker.animation]) as Sprite2D).visible = true
	if _worker.animation == &"kneel":
		_worker.play(&"kneel_breathe")


## The jetpack gives out: a last sputter and a puff of smoke.
func _sputter() -> void:
	_play_sound(_sputter_sound, _tuning.launch_volume)
	_puff.restart()


## The loading bay caves in behind him: the shake, the rumble, the dust out
## of the door.
func _cave_in() -> void:
	_quake.rumble(CAVE_IN_SHAKE, CAVE_IN_SECONDS)
	if dock_door != null:
		dock_door.region_enabled = true
		dock_door.region_rect = Rect2(0, 0, dock_door.texture.get_width(), DOOR_KEPT_ROWS)
	_cave_in_art.visible = true
	var frames := _cave_in_art.hframes
	create_tween().tween_property(_cave_in_art, ^"frame", frames - 1, (frames - 1) / CAVE_IN_FPS) \
			.from(0)
	_play_sound(_cave_in_sound, _tuning.quake_volume)
	_door_dust.restart()


## Far off, the factory's chimney leans, topples and breaks on the horizon.
func _topple_chimney() -> void:
	var frames := _chimney.hframes
	create_tween().tween_property(_chimney, ^"frame", frames - 1, (frames - 1) / CHIMNEY_FPS)


func _start_music() -> void:
	if not AudioGate.is_open:
		return
	_music.volume_db = linear_to_db(0.001) + _tuning.title_theme_volume
	_music.play()
	create_tween().tween_property(_music, ^"volume_db", _tuning.title_theme_volume, MUSIC_FADE)


func _rise() -> void:
	var camera := get_viewport().get_camera_2d() as ClimbCamera
	if camera != null:
		camera.pan_to(sky_view(), RISE_SECONDS)


func _finish() -> void:
	_playing = false
	finished.emit()


func _play_sound(sound: AudioStreamPlayer, volume_db: float) -> void:
	if not AudioGate.is_open:
		return
	sound.volume_db = volume_db
	sound.play()


func _add_sound(sound_name: StringName, stream: AudioStream) -> AudioStreamPlayer:
	var sound := AudioStreamPlayer.new()
	sound.name = sound_name
	sound.stream = stream
	sound.bus = &"SFX"
	add_child(sound)
	return sound


## A one-shot burst of square specks drifting along `direction` and settling,
## each one of `colors` (picked, never blended).
func _add_burst(burst_name: StringName, at: Vector2, amount: int, direction: Vector2,
		speed: float, colors: Array[Color]) -> CPUParticles2D:
	var burst := CPUParticles2D.new()
	burst.name = burst_name
	burst.position = at
	burst.emitting = false
	burst.one_shot = true
	burst.explosiveness = 0.8
	burst.amount = amount
	burst.lifetime = 2.5
	burst.direction = direction
	burst.spread = 25.0
	burst.initial_velocity_min = speed * 0.3
	burst.initial_velocity_max = speed
	burst.damping_min = speed * 0.3
	burst.damping_max = speed * 0.5
	burst.gravity = Vector2(0, 6)
	burst.scale_amount_min = 2.0
	burst.scale_amount_max = 4.0
	var pick := Gradient.new()
	pick.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	pick.offsets = PackedFloat32Array()
	pick.colors = PackedColorArray()
	for i in colors.size():
		pick.add_point(float(i) / colors.size(), colors[i])
	burst.color_initial_ramp = pick
	burst.local_coords = false
	add_child(burst)
	return burst


func _draw() -> void:
	# The sky above the picture, for the rise: its top row's color.
	var left := view().position.x - global_position.x
	draw_rect(Rect2(left, -SKY_HEIGHT - RISE, Level.SIZE.x, RISE), SKY_TOP)
	var ground := ($Ground as Sprite2D).texture.get_size()
	draw_rect(Rect2(0, ground.y, ground.x, EARTH_HEIGHT), EARTH)

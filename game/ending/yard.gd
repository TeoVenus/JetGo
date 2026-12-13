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
## wall over the door crumbling into a heap of rubble that blocks it, the
## dock's canopy (`DockCanopy`, over the dock floor by the door with a
## forklift and a crate under it) torn off the wall and swinging down, dust
## bursting out of the door, a flock of birds startled up out of the ruins),
## far off the factory's chimney topples with a muffled boom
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
## The dock's canopy (`DockCanopy`, its origin on its post's top) loses its
## hold on the facade as the wall caves in: after this long, s, its wall end
## swings down this far, rad (counterclockwise about the post), over this
## long, s, landing on the rubble with a bounce.
const CANOPY_DELAY := 0.35
const CANOPY_DROP := -0.45
const CANOPY_SECONDS := 0.6
## The chimney's fall, frames a second (`Chimney`, frame 0 standing).
const CHIMNEY_FPS := 6.0
## How far the camera rises into the sky, px (the sky above the picture,
## levels/backgrounds/surface_top.png, is as tall), and over how long, s.
## The rise is timed to the music (ending/sounds/ending_music.ogg, its last
## phrase from a breath): its long B♭ lands 14.64 s in, as the end card comes
## at the top, and rings under it.
const RISE := 128
const RISE_SECONDS := 14.0
## The end comes at the top of the rise.
const END_AT := RISE_AT + RISE_SECONDS
## Seconds the music takes to fade in: barely, it begins on a phrase.
const MUSIC_FADE := 0.5
## The jetpack's nozzle on the Worker, facing right, and where its puff of
## smoke starts in a frame of `JetpackPuff` (its frames in a row).
const NOZZLE := Vector2(-14, -16)
const PUFF_START := Vector2(36, 49)
## The drawn effects' frames a second (`JetpackPuff`, `DoorDust`,
## `CaveInDebris`, `CaveInBirds`).
const EFFECT_FPS := 12.0
## What he drops stays on the ground once his clip ends: the clip, and the
## sprite left in its place.
const DROPS := {&"jetpack_off": ^"GroundJetpack", &"unmask": ^"GroundMask"}
## The clip after each of those: once a thing is down he waits on its first
## frame (the same pose, without it), so it is never on screen twice.
const NEXT_CLIP := {&"jetpack_off": &"unmask", &"unmask": &"kneel"}
## Where each dropped thing lands, from his feet (its top left): where his
## clips leave them (art_source/ending/relief.md).
const DROP_AT := {^"GroundJetpack": Vector2(-62, -32), ^"GroundMask": Vector2(9, -14)}
## A dropped thing with frames plays them through once it is down at this
## rate: the jetpack topples over onto its side.
const DROP_FPS := 12.0
## The frame of the jetpack's topple (`GroundJetpack`) where it hits the
## ground, with a hollow thunk.
const JETPACK_DOWN_FRAME := 5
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
var _chimney_sound: AudioStreamPlayer
var _canopy_sound: AudioStreamPlayer
var _jetpack_drop_sound: AudioStreamPlayer
var _music: AudioStreamPlayer

@onready var _worker: AnimatedSprite2D = $Worker
@onready var _door_dust: Sprite2D = $DoorDust
@onready var _cave_in_birds: Sprite2D = $CaveInBirds
@onready var _cave_in_debris: Sprite2D = $CaveInDebris
@onready var _puff: Sprite2D = $JetpackPuff
@onready var _quake: Quake = $Quake
@onready var _cave_in_art: Sprite2D = $CaveIn
@onready var _chimney: Sprite2D = $Chimney
@onready var _canopy: Sprite2D = $DockCanopy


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
	_canopy_sound = _add_sound(&"CanopyFall", preload("res://ending/sounds/canopy_fall.wav"))
	_chimney_sound = _add_sound(&"ChimneyFall", preload("res://ending/sounds/chimney_fall.wav"))
	_jetpack_drop_sound = _add_sound(&"JetpackDrop", preload("res://ending/sounds/jetpack_drop.wav"))
	var jetpack := $GroundJetpack as Sprite2D
	jetpack.frame_changed.connect(func() -> void:
		if jetpack.visible and jetpack.frame == JETPACK_DOWN_FRAME:
			_play_sound(_jetpack_drop_sound, _tuning.jetpack_drop_volume))
	_music = _add_sound(&"Music", preload("res://ending/sounds/ending_music.ogg"))
	_music.bus = &"Music"
	# Stand-ins until the ending's own sounds are made (docs/AUDIO.md).
	_sputter_sound = _add_sound(&"Sputter", preload("res://player/sounds/launch_small.wav"))
	_cave_in_sound = _add_sound(&"CaveIn", preload("res://intro/sounds/quake.wav"))
	_puff.position = _worker.position + NOZZLE - PUFF_START
	_puff.visible = false
	_door_dust.visible = false
	_cave_in_birds.visible = false
	_cave_in_debris.visible = false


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


## What he dropped stays on the ground (the jetpack tipping over) and he waits
## on the next clip's first frame, without it; on his knees he goes on
## breathing hard.
func _on_worker_finished() -> void:
	# Judged by the clip that finished: the unmask leaves him waiting on the
	# kneel's first frame, which must not count as the kneel being done.
	var done := _worker.animation
	if DROPS.has(done):
		var dropped := get_node(DROPS[done]) as Sprite2D
		dropped.visible = true
		_worker.animation = NEXT_CLIP[done]
		_worker.frame = 0
		var last := dropped.hframes - 1
		if last > 0:
			create_tween().tween_property(dropped, ^"frame", last, last / DROP_FPS).from(0)
	elif done == &"kneel":
		_worker.play(&"kneel_breathe")


## The jetpack sound's player, for the tests.
func jetpack_drop_player() -> AudioStreamPlayer:
	return _jetpack_drop_sound


## The jetpack gives out: a last sputter and a puff of smoke.
func _sputter() -> void:
	_play_sound(_sputter_sound, _tuning.launch_volume)
	_play_once(_puff)


## The loading bay caves in behind him: the shake, the rumble, chunks
## of the facade raining down from above, the dock's canopy torn off the wall
## and swinging down, the dust out of the door, the birds flying up.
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
	# Its crash lands with the canopy's first bounce.
	_play_sound(_canopy_sound, _tuning.canopy_fall_volume)
	create_tween().tween_property(_canopy, ^"rotation", CANOPY_DROP, CANOPY_SECONDS) \
			.set_delay(CANOPY_DELAY).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_play_once(_cave_in_debris)
	_play_once(_door_dust)
	_play_once(_cave_in_birds)


## Far off, the factory's chimney leans, topples and breaks on the horizon,
## heard muffled across the yard.
func _topple_chimney() -> void:
	_play_sound(_chimney_sound, _tuning.chimney_fall_volume)
	var frames := _chimney.hframes
	create_tween().tween_property(_chimney, ^"frame", frames - 1, (frames - 1) / CHIMNEY_FPS)


func _start_music() -> void:
	if not AudioGate.is_open:
		return
	_music.volume_db = linear_to_db(0.001) + _tuning.ending_music_volume
	_music.play()
	create_tween().tween_property(_music, ^"volume_db", _tuning.ending_music_volume, MUSIC_FADE)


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


## Shows a drawn effect (its frames in rows), plays it through once and
## hides it.
func _play_once(effect: Sprite2D) -> void:
	effect.visible = true
	var last := effect.hframes * effect.vframes - 1
	var tween := create_tween()
	tween.tween_property(effect, ^"frame", last, last / EFFECT_FPS).from(0)
	tween.tween_callback(effect.hide)


func _draw() -> void:
	var ground := ($Ground as Sprite2D).texture.get_size()
	draw_rect(Rect2(0, ground.y, ground.x, EARTH_HEIGHT), EARTH)

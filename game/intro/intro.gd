class_name Intro
extends Node2D
## The opening on the first screen (docs/GDD.md, Story: the quake hits and
## the only way out is up). Its origin is the Start marker, where the worker
## stands. Presentation only: the rules node (main.gd) asks for it and waits
## for `finished`; the player is hidden meanwhile and gets the controls only
## after.
##
## Before (prepare(), under the title screen): the worker, his jetpack still
## on its charging rack behind him, cranks a stuck valve with a wrench; the
## emergency beacon is dark. The opening (play()): the quake hits, the view
## shakes and dust comes down (Quake), he jumps in fright, the lights cut out,
## come back and the amber beacon starts turning, a klaxon blasts once, he
## grabs his jetpack off the rack and straps it on, and the climb begins.
## The quake breaks things: a chunk of ceiling crashes down beside him and
## tumbles off the platform, steam starts hissing from the reactor's base
## pipe, and the snapped cable on the wall over the reactor, live again once
## the power is back, spits sparks now and then.
## A click (jet) or Esc skips to the end. After (the default, also for
## Continue, restarts and tests): the rack is empty, the beacon turns, the
## steam hisses and the cable sparks.

signal finished

## When each moment comes, in seconds from the start of play().
const QUAKE_AT := 0.8
const LIGHTS_OFF_AT := 1.25
const AFTERSHOCK_AT := 2.3
const LIGHTS_ON_AT := 2.6
const KLAXON_AT := 2.75
const STRAP_AT := 3.4
## The strap-on clip lasts 0.8 s; the climb begins as it ends.
const END_AT := 4.3
## The quake's shake (px at its start) and how long it rolls on, s; the
## aftershock's the same (the quake sound's second jolt).
const QUAKE_SHAKE := 4.0
const QUAKE_SECONDS := 4.6
const AFTERSHOCK_SHAKE := 3.0
const AFTERSHOCK_SECONDS := 2.2
## How dark the blackout gets (the shade's opacity).
const DARK := 0.9
## The wrench clip's frame where the wrench comes down: its clank.
const WRENCH_HIT_FRAME := 3
## The strap-on clip's frame where the jetpack leaves the rack.
const STRAP_GRAB_FRAME := 1
## The chunk of ceiling (`CeilingChunk`, its top left): where it starts above
## the view, lands on the platform's right corner and falls to below the
## view, and when: it lands as he jumps in fright, tips over the edge and
## drops out of sight.
const CHUNK_FROM := Vector2(46, -330)
const CHUNK_LAND := Vector2(46, -23)
const CHUNK_TIP := Vector2(58, -29)
const CHUNK_GONE := Vector2(74, 90)
const CHUNK_AT := 0.4
const CHUNK_FALL := 0.45
const CHUNK_TIP_SECONDS := 0.14
const CHUNK_DROP := 0.4
## The drawn effects' frames a second (`CableSparks` and `SteamLeak`, their
## frames in a row), and the cable's rest between two spits of sparks, s.
const EFFECT_FPS := 12.0
const SPARK_REST_MIN := 1.2
const SPARK_REST_MAX := 3.6

var _playing := false
var _tween: Tween
var _tuning := Tuning.current()
var _quake_sound: AudioStreamPlayer
var _lights_off_sound: AudioStreamPlayer
var _lights_on_sound: AudioStreamPlayer
var _klaxon_sound: AudioStreamPlayer
var _wrench_sound: AudioStreamPlayer
var _steam_tween: Tween
var _spark_tween: Tween
var _rng := RandomNumberGenerator.new()

@onready var _worker: AnimatedSprite2D = $Worker
@onready var _hung_jetpack: Sprite2D = $HungJetpack
@onready var _beacon: Beacon = $Beacon
@onready var _quake: Quake = $Quake
@onready var _shade: ColorRect = $Dark/Shade
@onready var _chunk: Sprite2D = $CeilingChunk
@onready var _sparks: Sprite2D = $CableSparks
@onready var _steam: Sprite2D = $SteamLeak
@onready var _chunk_dust: Sprite2D = $ChunkDust
@onready var _panel: ControlPanel = $ControlPanel


func _ready() -> void:
	_quake_sound = _add_sound(&"Quake", preload("res://intro/sounds/quake.wav"))
	_lights_off_sound = _add_sound(&"LightsOff", preload("res://intro/sounds/lights_off.wav"))
	_lights_on_sound = _add_sound(&"LightsOn", preload("res://intro/sounds/lights_on.wav"))
	_klaxon_sound = _add_sound(&"Klaxon", preload("res://intro/sounds/klaxon.wav"))
	_wrench_sound = _add_sound(&"Wrench", preload("res://intro/sounds/wrench.wav"))
	_worker.frame_changed.connect(_on_worker_frame_changed)
	_show_after()


## The scene before the quake: he works at the valve, the jetpack on its rack.
func prepare() -> void:
	_stop()
	_worker.visible = true
	_worker.play(&"wrench")
	_hung_jetpack.visible = true
	_beacon.on = false
	_shade.color.a = 0.0
	_chunk.visible = false
	_chunk_dust.visible = false
	_panel.mood = ControlPanel.Mood.CALM
	_mend()


## Plays the opening from the scene prepare() set; `finished` comes as he
## stands ready with the jetpack on (or at once on a skip).
func play() -> void:
	prepare()
	_playing = true
	_tween = create_tween().set_parallel(true)
	_tween.tween_callback(_hit).set_delay(QUAKE_AT)
	_tween.tween_callback(_drop_chunk).set_delay(CHUNK_AT)
	_tween.tween_callback(_lights_off).set_delay(LIGHTS_OFF_AT)
	_tween.tween_callback(_quake.rumble.bind(AFTERSHOCK_SHAKE, AFTERSHOCK_SECONDS)).set_delay(AFTERSHOCK_AT)
	_tween.tween_callback(_lights_on).set_delay(LIGHTS_ON_AT)
	_tween.tween_callback(_play_sound.bind(_klaxon_sound, _tuning.klaxon_volume)).set_delay(KLAXON_AT)
	_tween.tween_callback(_worker.play.bind(&"strap")).set_delay(STRAP_AT)
	_tween.tween_callback(_finish).set_delay(END_AT)


## Jumps to the end of the opening: the climb can begin.
func skip() -> void:
	if not _playing:
		return
	_stop()
	_quake.stop()
	for sound: AudioStreamPlayer in [_quake_sound, _lights_off_sound, _lights_on_sound, _klaxon_sound, _wrench_sound]:
		sound.stop()
	_finish()


## Whether the opening is playing now.
func is_playing() -> bool:
	return _playing


func _unhandled_input(event: InputEvent) -> void:
	if _playing and (event.is_action_pressed(&"jet") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		skip()


## The quake hits: the shake, the dust, the rumble, and he jumps in fright.
func _hit() -> void:
	_quake.rumble(QUAKE_SHAKE, QUAKE_SECONDS)
	_play_sound(_quake_sound, _tuning.quake_volume)
	_worker.play(&"startled")
	_panel.mood = ControlPanel.Mood.HAYWIRE
	_start_steam()


## The power cuts out: the lights flicker and go dark.
func _lights_off() -> void:
	_play_sound(_lights_off_sound, _tuning.intro_lights_volume)
	_panel.mood = ControlPanel.Mood.DARK
	var flicker := create_tween()
	flicker.tween_property(_shade, ^"color:a", DARK, 0.03)
	flicker.tween_property(_shade, ^"color:a", 0.35, 0.03).set_delay(0.05)
	flicker.tween_property(_shade, ^"color:a", DARK, 0.03).set_delay(0.06)


## The emergency lights: a flicker, the hall back, the beacon turning.
func _lights_on() -> void:
	_play_sound(_lights_on_sound, _tuning.intro_lights_volume)
	_beacon.on = true
	_panel.mood = ControlPanel.Mood.ALARM
	_spark_soon()
	var flicker := create_tween()
	flicker.tween_property(_shade, ^"color:a", 0.4, 0.03)
	flicker.tween_property(_shade, ^"color:a", DARK, 0.03).set_delay(0.05)
	flicker.tween_property(_shade, ^"color:a", 0.0, 0.12).set_delay(0.06)


func _finish() -> void:
	_playing = false
	_show_after()
	finished.emit()


## The scene after the opening: the rack empty, the beacon turning, the
## worker's stand-in gone (the player stands in his place).
func _show_after() -> void:
	_worker.stop()
	_worker.visible = false
	_hung_jetpack.visible = false
	_beacon.on = true
	_shade.color.a = 0.0
	_chunk.visible = false
	if _panel.mood != ControlPanel.Mood.ALARM:
		_panel.mood = ControlPanel.Mood.ALARM
	_start_steam()
	if _spark_tween == null:
		_spark_soon()


func _stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


func _on_worker_frame_changed() -> void:
	if _worker.animation == &"wrench" and _worker.frame == WRENCH_HIT_FRAME and _playing:
		_play_sound(_wrench_sound, _tuning.wrench_volume)
	elif _worker.animation == &"strap" and _worker.frame >= STRAP_GRAB_FRAME:
		_hung_jetpack.visible = false


## The chunk of ceiling crashes down onto the platform's corner, tips over
## the edge and drops out of sight.
func _drop_chunk() -> void:
	_chunk.visible = true
	_chunk.position = CHUNK_FROM
	_chunk.flip_h = false
	var fall := create_tween()
	fall.tween_property(_chunk, ^"position", CHUNK_LAND, CHUNK_FALL) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void: _chunk.flip_h = true)
	fall.tween_callback(_puff_dust)
	fall.tween_property(_chunk, ^"position", CHUNK_TIP, CHUNK_TIP_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.tween_property(_chunk, ^"position", CHUNK_GONE, CHUNK_DROP) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(_chunk.hide)


## Dust kicked up where the chunk lands.
func _puff_dust() -> void:
	_chunk_dust.visible = true
	var last := _chunk_dust.hframes - 1
	var puff := create_tween()
	puff.tween_property(_chunk_dust, ^"frame", last, last / EFFECT_FPS).from(0)
	puff.tween_callback(_chunk_dust.hide)


## Before the quake (under the title screen): no steam, no sparks.
func _mend() -> void:
	for tween: Tween in [_steam_tween, _spark_tween]:
		if tween != null:
			tween.kill()
	_steam_tween = null
	_spark_tween = null
	_steam.visible = false
	_sparks.visible = false


func _start_steam() -> void:
	if _steam_tween != null:
		return
	_steam.visible = true
	var last := _steam.hframes - 1
	_steam_tween = create_tween().set_loops()
	_steam_tween.tween_property(_steam, ^"frame", last, last / EFFECT_FPS).from(0)
	_steam_tween.tween_interval(1.0 / EFFECT_FPS)


## The cable spits sparks after a short rest, again and again.
func _spark_soon() -> void:
	if _spark_tween != null:
		_spark_tween.kill()
	var last := _sparks.hframes - 1
	_spark_tween = create_tween()
	_spark_tween.tween_interval(_rng.randf_range(SPARK_REST_MIN, SPARK_REST_MAX))
	_spark_tween.tween_callback(_sparks.show)
	_spark_tween.tween_property(_sparks, ^"frame", last, last / EFFECT_FPS).from(0)
	_spark_tween.tween_callback(_sparks.hide)
	_spark_tween.tween_callback(_spark_soon)


func _play_sound(sound: AudioStreamPlayer, volume: float) -> void:
	sound.volume_db = volume
	sound.play()


func _add_sound(sound_name: StringName, stream: AudioStream) -> AudioStreamPlayer:
	var sound := AudioStreamPlayer.new()
	sound.name = sound_name
	sound.bus = &"SFX"
	sound.stream = stream
	add_child(sound)
	return sound

@tool
class_name Fan
extends Node2D
## A fan (see docs/GDD.md, Fans): a stream of air that pushes any flight
## through it one way (up, left or right), weak or strong, the same at every
## thrust multiplier. Constant and visible, so every flight stays
## deterministic: the worker is pushed for as long as the middle of his body
## is in the stream. Standing and skidding are never pushed.
##
## The node's position is the stream's top-left corner; `size` is the stream.
## The housing is drawn just outside the stream on the side the air comes
## from: a duct in the background (or the face of the pipe it is built into),
## in background values so it never reads as a place to stand. It never
## collides. Greybox look: a steel housing and moving streaks (the
## streaks are presentation; the push never depends on them).
##
## Its air is heard (docs/AUDIO.md, Fan): a breathy loop for a small duct
## fan, a lower, rumbling one for a strong fan or the big wall vent, louder
## the closer the worker's middle is to the stream (levels: tuning, Audio).
## Machinery, so it sits under the worker's own sounds. Each fan starts at a
## random point of its loop, so several blend into one bed instead of
## doubling one sound (presentation only, like the streaks).

enum Blow { UP, LEFT, RIGHT }

## The most a stream may push, as a share of gravity: below 1, or an updraft
## could hold a flight in the air forever (the game has no mid-air control).
const MAX_LIFT := 0.95

## Thickness of the drawn housing, outside the stream.
const HOUSING := 12.0
## The big wall vent: a louvered exhaust unit bolted to a screen wall,
## drawn facing right (mirrored to blow left). A sideways stream only, as
## tall as the sprite, placed so the vent's back touches the screen wall.
const WALL_VENT := preload("res://fan/sprites/fan_wall_vent.png")
const WALL_VENT_SIZE := Vector2(32, 112)
## Streak lanes across the stream, and the streaks along each lane.
const LANE_GAP := 8.0
const STREAK_LENGTH := 6.0
const STREAK_GAP := 18.0
## How fast the streaks move, pixels a second: weak and strong.
const STREAK_SPEED_WEAK := 50.0
const STREAK_SPEED_STRONG := 140.0

## The duct housing, in the wall vent's colours: a steel frame (lit top
## and left edges, dark bottom and right) around a dark cavity crossed by
## louver slats, each a lit edge and a body.
const COLOR_FRAME := Color("262b44")
const COLOR_FRAME_LIGHT := Color("5a6988")
const COLOR_CAVITY := Color("181425")
const COLOR_SLAT_EDGE := Color("8b9bb4")
const COLOR_SLAT := Color("5a6988")
## Frame thickness and the louver slats' spacing, pixels.
const FRAME := 2.0
const SLAT_PERIOD := 4.0
const COLOR_STREAK := Color("8b9bb4")
const COLOR_STREAK_STRONG := Color("c0cbdc")
const COLOR_EDITOR_FRAME := Color("2ce8f5")

const SOUND_WEAK: AudioStream = preload("res://fan/sounds/fan_weak.wav")
const SOUND_STRONG: AudioStream = preload("res://fan/sounds/fan_strong.wav")
## The distance from the stream (to the worker's middle) where the air
## starts to fade and where it dies out.
const SOUND_NEAR := 24.0
const SOUND_FAR := 320.0
## Quieter than this is off (paused).
const SOUND_SILENT_DB := -60.0

## Every fan in play (not in the editor), so a flight finds them fast.
static var _active: Array[Fan] = []

## The stream, from the node's position.
@export var size := Vector2(64, 160):
	set(value):
		size = value.round()
		queue_redraw()
## Which way the air blows.
@export var blow := Blow.UP:
	set(value):
		blow = value
		queue_redraw()
## A strong fan pushes harder (tuning: fan_strong_lift, else fan_weak_lift).
@export var strong := false:
	set(value):
		strong = value
		queue_redraw()
## Drawn as the big wall vent against a screen wall instead of a duct
## (a fan whose housing would otherwise stand alone in the air).
@export var wall_vent := false:
	set(value):
		wall_vent = value
		queue_redraw()
		update_configuration_warnings()

var _tuning := Tuning.current()
var _sound: AudioStreamPlayer
## Started (after the first input); it may be paused while silent.
var _sound_started := false
var _player: Player


## The sum of the pushes of every fan whose stream holds `point` (global),
## in px/s².
static func wind_at(point: Vector2) -> Vector2:
	var wind := Vector2.ZERO
	for fan in _active:
		if fan.stream_rect().has_point(point):
			wind += fan.push()
	return wind


## The stream in global coordinates.
func stream_rect() -> Rect2:
	return Rect2(global_position, size)


## The acceleration the stream gives a flight in it, px/s²: a share of
## gravity, always less than gravity, so every flight comes back down.
func push() -> Vector2:
	var lift: float = _tuning.fan_strong_lift if strong else _tuning.fan_weak_lift
	return direction() * minf(lift, MAX_LIFT) * _tuning.gravity


## Unit vector of the air's direction.
func direction() -> Vector2:
	match blow:
		Blow.LEFT:
			return Vector2.LEFT
		Blow.RIGHT:
			return Vector2.RIGHT
	return Vector2.UP


## The air's loudness for the worker's middle `distance` px from the
## stream (0 inside it): `loudest` dB within SOUND_NEAR, gone at SOUND_FAR.
static func sound_volume_db(distance: float, loudest: float) -> float:
	var closeness := clampf((SOUND_FAR - distance) / (SOUND_FAR - SOUND_NEAR), 0.0, 1.0)
	if closeness <= 0.0:
		return SOUND_SILENT_DB
	return maxf(loudest + linear_to_db(closeness * closeness), SOUND_SILENT_DB)


## The rumbling loop for a strong fan or a big wall vent, the light one for a
## small duct fan.
func rumbles() -> bool:
	return strong or wall_vent


## The air's loudest level, dB, from the tuning's sound board.
func loud_db() -> float:
	if wall_vent:
		return _tuning.fan_wall_vent_volume
	return _tuning.fan_strong_volume if strong else _tuning.fan_weak_volume


## How far `point` (global) is from the stream; 0 inside it.
func distance_to_stream(point: Vector2) -> float:
	var rect := stream_rect()
	return point.distance_to(point.clamp(rect.position, rect.end))


## The air's sound player; null in the editor.
func sound() -> AudioStreamPlayer:
	return _sound


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		_active.append(self)


func _exit_tree() -> void:
	_active.erase(self)
	# Out of play (its section left): never started by the gate after this.
	if not Engine.is_editor_hint() and AudioGate.opened.is_connected(_start_sound):
		AudioGate.opened.disconnect(_start_sound)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_sound = AudioStreamPlayer.new()
	_sound.name = "Air"
	_sound.bus = &"SFX"
	_sound.stream = SOUND_STRONG if rumbles() else SOUND_WEAK
	_sound.volume_db = SOUND_SILENT_DB
	add_child(_sound)
	if AudioGate.is_open:
		_start_sound()
	else:
		AudioGate.opened.connect(_start_sound)


func _process(_delta: float) -> void:
	queue_redraw()
	if not Engine.is_editor_hint():
		_update_sound()


func _start_sound() -> void:
	# A random point of the loop: presentation only (CLAUDE.md).
	_sound.play(randf() * _sound.stream.get_length())
	_sound_started = true
	_update_sound()


func _update_sound() -> void:
	if not _sound_started:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
		if _player == null:
			return
	var volume := sound_volume_db(distance_to_stream(_player.global_position), loud_db())
	_sound.volume_db = volume
	_sound.stream_paused = volume <= SOUND_SILENT_DB


func _draw() -> void:
	_draw_streaks()
	_draw_housing()
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), COLOR_EDITOR_FRAME, false)


## Short dashes moving with the air along lanes across the stream.
func _draw_streaks() -> void:
	var along := direction()
	var across := Vector2(absf(along.y), absf(along.x))
	var length := absf(size.dot(along))
	var width := size.dot(across)
	var speed := STREAK_SPEED_STRONG if strong else STREAK_SPEED_WEAK
	var color := COLOR_STREAK_STRONG if strong else COLOR_STREAK
	var travel := Time.get_ticks_msec() / 1000.0 * speed
	var period := STREAK_LENGTH + STREAK_GAP
	# Where the air enters the stream, and the lane's start along it.
	var source := Vector2.ZERO
	match blow:
		Blow.UP:
			source = Vector2(0.0, size.y)
		Blow.LEFT:
			source = Vector2(size.x, 0.0)
	var lane := LANE_GAP / 2.0
	var index := 0
	while lane < width:
		# Lanes staggered so the streaks never line up in rows.
		var offset := fposmod(travel + index * 7.0, period) - period
		while offset < length:
			var from := clampf(offset, 0.0, length)
			var to := clampf(offset + STREAK_LENGTH, 0.0, length)
			if to > from:
				var a := (source + across * lane + along * from).floor()
				var b := (source + across * lane + along * to).floor()
				draw_rect(Rect2(a.min(b), (b - a).abs() + Vector2.ONE), color)
			offset += period
		lane += LANE_GAP
		index += 1


## Where the housing is drawn, in the parent's coordinates (the stream is
## left out: streaks may cross the background).
func drawn_rect() -> Rect2:
	var rect := _housing_rect()
	return Rect2(rect.position + position, rect.size)


## The housing, just outside the stream on the side the air comes from.
func _housing_rect() -> Rect2:
	var depth := WALL_VENT_SIZE.x if wall_vent else HOUSING
	var top := floorf((size.y - WALL_VENT_SIZE.y) / 2.0) if wall_vent else 0.0
	var height := WALL_VENT_SIZE.y if wall_vent else size.y
	match blow:
		Blow.LEFT:
			return Rect2(size.x, top, depth, height)
		Blow.RIGHT:
			return Rect2(-depth, top, depth, height)
	return Rect2(0.0, size.y, size.x, HOUSING)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if wall_vent and (blow == Blow.UP or size.y != WALL_VENT_SIZE.y):
		warnings.append("A wall vent blows left or right, with a stream %d px tall." % WALL_VENT_SIZE.y)
	return warnings


## A louvered duct outlet just outside the stream where the air comes from,
## drawn in the wall vent's style so it fits any size: slats across the
## opening, upright for an updraft, flat for a sideways stream.
func _draw_housing() -> void:
	if wall_vent:
		_draw_wall_vent()
		return
	var rect := _housing_rect()
	draw_rect(rect, COLOR_FRAME)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1.0)), COLOR_FRAME_LIGHT)
	draw_rect(Rect2(rect.position, Vector2(1.0, rect.size.y)), COLOR_FRAME_LIGHT)
	draw_rect(Rect2(rect.position.x, rect.end.y - 1.0, rect.size.x, 1.0), COLOR_CAVITY)
	draw_rect(Rect2(rect.end.x - 1.0, rect.position.y, 1.0, rect.size.y), COLOR_CAVITY)
	var cavity := rect.grow(-FRAME)
	draw_rect(cavity, COLOR_CAVITY)
	# The frame shades the cavity's top and left pixel; slats start past it.
	var upright := blow == Blow.UP
	var span := cavity.size.x if upright else cavity.size.y
	var depth := (cavity.size.y if upright else cavity.size.x) - 1.0
	var at := 1.0
	while at + 2.0 <= span:
		if upright:
			var x := cavity.position.x + at
			draw_rect(Rect2(x, cavity.position.y + 1.0, 1.0, depth), COLOR_SLAT_EDGE)
			draw_rect(Rect2(x + 1.0, cavity.position.y + 1.0, 1.0, depth), COLOR_SLAT)
		else:
			var y := cavity.position.y + at
			draw_rect(Rect2(cavity.position.x + 1.0, y, depth, 1.0), COLOR_SLAT_EDGE)
			draw_rect(Rect2(cavity.position.x + 1.0, y + 1.0, depth, 1.0), COLOR_SLAT)
		at += SLAT_PERIOD


## The big wall vent, its back against the screen wall, its outlet on the
## stream; mirrored when it blows left.
func _draw_wall_vent() -> void:
	var rect := _housing_rect()
	if blow == Blow.LEFT:
		draw_set_transform(Vector2(rect.end.x, rect.position.y), 0.0, Vector2(-1, 1))
	else:
		draw_set_transform(rect.position)
	draw_texture(WALL_VENT, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)

class_name Quake
extends Node2D
## A rumble of the building (docs/GDD.md, The collapsing factory): the view
## shakes and dust comes down from the top of the screen. Presentation only:
## it moves the camera's drawing offset, never the camera or anything the
## rules read, so the view and the fall line stay where they are.
##
## The shake jumps the camera's offset to a new whole-pixel spot every
## SHAKE_STEP seconds, as far as the strength allows, fading to nothing over
## the rumble. The dust falls in the world from just above the view while the
## rumble lasts: a fine sprinkle of 1 px specks across the whole width, thin
## streams pouring from a few cracks, and a few small pebbles. It is drawn
## behind the platforms (docs/ART.md, Collapse effects: never in front of a
## platform top) and in front of the back wall.

## Seconds between two jumps of the shake.
const SHAKE_STEP := 0.05
## The dust's colours (docs/ART.md, Color roles: background values).
const DUST_COLORS: Array[Color] = [Color("8b9bb4"), Color("8b9bb4"), Color("5a6988"), Color("3a4466")]
const PEBBLE_LIT := Color("8b9bb4")
const PEBBLE := Color("5a6988")
const OUTLINE := Color("181425")
## Over the back wall (z -10), under the levels (z 0).
const DUST_Z := -5
## How many cracks pour dust in a rumble, and how far from the screen's sides
## they stay, px.
const STREAMS := 5
const STREAM_MARGIN := 40.0

## Whether dust comes down in a rumble: off outdoors, with no ceiling (the
## ending's yard), where only the view shakes.
@export var falls_dust := true

var _strength := 0.0
var _seconds := 0.0
var _left := 0.0
var _next_step := 0.0
var _offset := Vector2.ZERO
var _sprinkle: CPUParticles2D
var _pebbles: CPUParticles2D
var _streams: Array[CPUParticles2D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_sprinkle = _add_dust(&"Sprinkle", 420, 2.4)
	_sprinkle.emission_rect_extents = Vector2(Level.SIZE.x / 2.0, 2.0)
	_sprinkle.gravity = Vector2(0, 160)
	_sprinkle.initial_velocity_min = 40.0
	_sprinkle.initial_velocity_max = 90.0
	_sprinkle.direction = Vector2(0, 1)
	_sprinkle.spread = 25.0
	_pebbles = _add_dust(&"Pebbles", 22, 1.6)
	_pebbles.emission_rect_extents = Vector2(Level.SIZE.x / 2.0 - 40.0, 2.0)
	_pebbles.gravity = Vector2(0, 420)
	_pebbles.initial_velocity_min = 0.0
	_pebbles.initial_velocity_max = 40.0
	_pebbles.direction = Vector2(0, 1)
	_pebbles.spread = 30.0
	_pebbles.texture = _pebble_texture()
	_pebbles.color_initial_ramp = null
	for i in STREAMS:
		var stream := _add_dust(StringName("Stream%d" % (i + 1)), 110, 1.8)
		stream.emission_rect_extents = Vector2(1.0, 1.0)
		stream.gravity = Vector2(0, 320)
		stream.initial_velocity_min = 0.0
		stream.initial_velocity_max = 10.0
		stream.direction = Vector2(0, 1)
		stream.spread = 4.0
		_streams.append(stream)


## Shakes the view and brings dust down for `seconds`, starting at
## `strength` px of shake. A new rumble while one goes on takes over with
## whichever is stronger now.
func rumble(strength: float, seconds: float) -> void:
	if _left > 0.0 and _current_strength() >= strength:
		return
	_strength = strength
	_seconds = seconds
	_left = seconds
	_next_step = 0.0
	if not falls_dust:
		return
	_sprinkle.emitting = true
	_pebbles.emitting = true
	for stream in _streams:
		stream.position.x = _rng.randf_range(STREAM_MARGIN, Level.SIZE.x - STREAM_MARGIN)
		stream.emitting = true
	_follow_view()


## Stops at once: the view back in place and no more dust (what has fallen
## keeps falling).
func stop() -> void:
	_left = 0.0
	_set_offset(Vector2.ZERO)
	for dust in _all_dust():
		dust.emitting = false


## Whether the view is shaking now.
func is_rumbling() -> bool:
	return _left > 0.0


## The shake's offset of the camera now, px.
func shake_offset() -> Vector2:
	return _offset


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_follow_view()
	_left -= delta
	if _left <= 0.0:
		stop()
		return
	# Most of the dust comes in the strong first part of the rumble.
	if _left < _seconds * 0.35:
		_sprinkle.emitting = false
		_pebbles.emitting = false
	_next_step -= delta
	if _next_step <= 0.0:
		_next_step = SHAKE_STEP
		var reach := roundi(_current_strength())
		_set_offset(Vector2(_rng.randi_range(-reach, reach), _rng.randi_range(-reach, reach)))


func _current_strength() -> float:
	return _strength * (_left / _seconds) if _seconds > 0.0 else 0.0


## The emitters sit just above the view: the dust falls from out of sight.
func _follow_view() -> void:
	var camera := get_viewport().get_camera_2d()
	var top := camera.global_position.y if camera != null else global_position.y
	global_position = Vector2(0.0, top - 4.0)
	_sprinkle.position.x = Level.SIZE.x / 2.0
	_pebbles.position.x = Level.SIZE.x / 2.0


func _set_offset(offset: Vector2) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != null:
		camera.offset += offset - _offset
	_offset = offset


func _all_dust() -> Array[CPUParticles2D]:
	var all: Array[CPUParticles2D] = [_sprinkle, _pebbles]
	all.append_array(_streams)
	return all


func _add_dust(dust_name: StringName, amount: int, lifetime: float) -> CPUParticles2D:
	var dust := CPUParticles2D.new()
	dust.name = dust_name
	dust.emitting = false
	dust.amount = amount
	dust.lifetime = lifetime
	dust.local_coords = false
	dust.z_index = DUST_Z
	dust.z_as_relative = false
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	for i in DUST_COLORS.size():
		offsets.append(float(i) / DUST_COLORS.size())
	colors.offsets = offsets
	colors.colors = PackedColorArray(DUST_COLORS)
	dust.color_initial_ramp = colors
	add_child(dust)
	return dust


## A 4x4 pebble of broken concrete: a lit top-left pixel, outlined.
func _pebble_texture() -> Texture2D:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(OUTLINE)
	image.set_pixel(1, 1, PEBBLE_LIT)
	image.set_pixel(2, 1, PEBBLE)
	image.set_pixel(1, 2, PEBBLE)
	image.set_pixel(2, 2, PEBBLE)
	image.set_pixel(0, 0, Color.TRANSPARENT)
	image.set_pixel(3, 3, Color.TRANSPARENT)
	return ImageTexture.create_from_image(image)

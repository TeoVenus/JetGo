class_name TryCounter
extends Node2D
## The try counter in the HUD's top-right corner (docs/ART.md, UI): a steel
## panel like the thrust gauge's with a mechanical odometer, four number
## wheels showing the try of the whole climb ("0012"). When the try goes up by
## one (a fail), the wheels that change roll up to their next number, the
## ones wheel and any it carries into together, overshoot a little and settle,
## with a soft ratchet. Any other change (a new climb, Continue) just shows
## the number. Presentation only (see CLAUDE.md, Architecture): the rules
## node sets `value`.
##
## The housing is cut from the gauge's PixelLab drawing by
## art_source/ui/try_counter.py; the wheels are drawn here, the digits in
## m6x11, the game's font.

const HOUSING := preload("res://ui/try_counter/sprites/try_counter.png")
const ROLL_SOUND: AudioStream = preload("res://ui/try_counter/sounds/try_counter_roll.wav")
const FONT := preload("res://shared/fonts/m6x11.ttf")
const FONT_SIZE := 16
## Height of an m6x11 digit at 16 px, from its baseline up.
const DIGIT_HEIGHT := 11
## The wheels, in housing pixels (art_source/ui/try_counter.py, WINDOW): the
## top-left of the first, each wheel's size, and the step to the next (a 1 px
## divider between them).
const WHEELS := 4
const FIRST_WHEEL := Vector2i(7, 15)
const WHEEL_SIZE := Vector2i(9, 19)
const WHEEL_STEP := 10
## The highest number the wheels show.
const MAX_VALUE := 9999
## docs/ART.md, Color roles: cream numbers printed on a dark steel drum, the
## drum turning away into shadow at its top and bottom rows.
const DRUM := Color("3a4466")
const SHADOW := Color("262b44")
const DARK := Color("181425")
const NUMBER := Color("ead4aa")

## The try shown, from 1.
var value := 1:
	set(new_value):
		new_value = clampi(new_value, 0, MAX_VALUE)
		if new_value == value:
			return
		var rolls := new_value == value + 1 and is_inside_tree()
		value = new_value
		if rolls:
			_roll()
		else:
			_snap()

var _wheels: Array[Wheel] = []
var _sound: AudioStreamPlayer
var _tween: Tween


func _ready() -> void:
	for index in WHEELS:
		var wheel := Wheel.new()
		wheel.name = "Wheel%d" % index
		wheel.position = Vector2(FIRST_WHEEL + Vector2i(index * WHEEL_STEP, 0))
		add_child(wheel)
		_wheels.append(wheel)
	_sound = AudioStreamPlayer.new()
	_sound.name = "RollSound"
	_sound.bus = &"SFX"
	_sound.stream = ROLL_SOUND
	add_child(_sound)
	_snap()


## The number on the wheels once they stop: "0012".
func digits() -> String:
	return "%0*d" % [WHEELS, value]


## Whether the wheels are rolling to the number.
func is_rolling() -> bool:
	return _tween != null and _tween.is_running()


## The roll's sound player (for tests).
func sound() -> AudioStreamPlayer:
	return _sound


func _draw() -> void:
	draw_texture(HOUSING, Vector2.ZERO)


## Shows `value` at once, every wheel at rest.
func _snap() -> void:
	if _tween != null:
		_tween.kill()
	var shown := digits()
	for index in _wheels.size():
		_wheels[index].digit = int(shown[index])
		_wheels[index].turn = 0.0


## Rolls each wheel whose number changes from the last number to `value`.
func _roll() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	var before := "%0*d" % [WHEELS, value - 1]
	var after := digits()
	var turning: Array[Wheel] = []
	for index in _wheels.size():
		var wheel := _wheels[index]
		wheel.digit = int(before[index])
		wheel.turn = 0.0
		if before[index] != after[index]:
			turning.append(wheel)
	var tuning := Tuning.current()
	_sound.volume_db = tuning.try_counter_volume
	_sound.play()
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(turn: float) -> void:
		for wheel in turning:
			wheel.turn = turn, 0.0, 1.0, tuning.try_counter_roll_time)
	_tween.tween_callback(_snap)


## One number wheel: its digits printed down a drum, `digit` facing out and
## the next one coming up from below as `turn` goes from 0 to 1. Clips to its
## slot in the window.
class Wheel extends Control:
	## The number facing out, 0-9.
	var digit := 0:
		set(new_digit):
			digit = new_digit
			queue_redraw()
	## How far the wheel has turned toward the next number, 0 to 1 (a little
	## past 1 while it overshoots).
	var turn := 0.0:
		set(new_turn):
			turn = new_turn
			queue_redraw()

	func _init() -> void:
		size = Vector2(WHEEL_SIZE)
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), DRUM)
		# Each number a whole wheel height below the last: one shows at a time.
		var shift := roundf(turn * WHEEL_SIZE.y)
		var top := roundf((WHEEL_SIZE.y - DIGIT_HEIGHT) / 2.0)
		for step in range(-1, 3):
			var number := str(posmod(digit + step, 10))
			# Every glyph's advance holds a blank column after it.
			var width := FONT.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x - 1.0
			var x := roundf((WHEEL_SIZE.x - width) / 2.0)
			var baseline := top + DIGIT_HEIGHT + step * WHEEL_SIZE.y - shift
			draw_string(FONT, Vector2(x, baseline), number, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, NUMBER)
		# The drum turning away at its top and bottom.
		var rows := WHEEL_SIZE.y
		for row: int in [0, rows - 1]:
			draw_rect(Rect2(0, row, WHEEL_SIZE.x, 1), DARK)
		for row: int in [1, 2, rows - 3, rows - 2]:
			draw_rect(Rect2(0, row, WHEEL_SIZE.x, 1), SHADOW)

@tool
class_name CheckpointPost
extends Node2D
## The signal post on a checkpoint (see docs/ART.md, Environment): a caged
## lamp over a small 7-segment display, the same hardware as the thrust
## gauge, so it reads as "the number changes here". Presentation only (see
## CLAUDE.md, Architecture): the rules node says which number it stands for
## and whether it is reached, and it draws that.
##
## Until reached the lamp is dark and the display flickers through random
## digits. Once reached the lamp lights green at once and the display keeps
## flickering while the worker is held still, then settles on the number,
## as the HUD gauge changes to it.
##
## The node's origin is the bottom center of the post, where its foot plate
## stands on the deck. The sprite is a PixelLab drawing finished by
## art_source/platform/checkpoint_post.py; the digits are drawn here.

## Two frames side by side: lamp dark, lamp lit.
const SHEET := preload("res://platform/checkpoint_post.png")
const FRAME := Vector2i(32, 48)
## Where the frame's foot plate ends: its last row stands on the deck.
const FOOT := Vector2i(16, 46)
## The display window on the frame (checkpoint_post.py, WINDOW) holds two
## of the gauge's small digits with a point between them: their top-left
## corners and the point, in frame pixels.
const FIRST_DIGIT := Vector2i(10, 18)
const SECOND_DIGIT := Vector2i(19, 18)
const POINT := Vector2i(17, 28)
## How often the unsettled display shows new random digits, in seconds.
const FLICKER_INTERVAL := 0.07

## The thrust multiplier of the screen this checkpoint starts; NAN for none
## (the top of the climb): dashes.
var multiplier := NAN:
	set(value):
		if not is_same(value, multiplier):
			multiplier = value
			queue_redraw()
## The worker has reached this checkpoint (it is his restart point or one
## below it).
var reached := false:
	set(value):
		if value == reached:
			return
		reached = value
		_settle_left = Tuning.current().level_clear_delay if reached else 0.0
		queue_redraw()

## Seconds of flicker left after being reached.
var _settle_left := 0.0
var _flicker_left := 0.0
## The digits on show while flickering (segment bits).
var _flicker: Array[int] = [0, 0]


func _ready() -> void:
	_new_flicker()


## The display shows the number (or dashes), not random digits.
func is_settled() -> bool:
	return reached and _settle_left <= 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or is_settled():
		return
	if reached:
		_settle_left -= delta
		if is_settled():
			queue_redraw()
			return
	_flicker_left -= delta
	if _flicker_left <= 0.0:
		_new_flicker()
		queue_redraw()


func _new_flicker() -> void:
	_flicker_left = FLICKER_INTERVAL
	for i in _flicker.size():
		# Random lit segments, not only whole digits: a broken readout.
		_flicker[i] = ThrustGauge.DIGIT_SEGMENTS[randi() % 10] if randf() < 0.7 \
				else randi() % 128


func _draw() -> void:
	var origin := -FOOT
	var frame := 1 if reached else 0
	draw_texture_rect_region(SHEET, Rect2(origin, FRAME), Rect2(frame * FRAME.x, 0, FRAME.x, FRAME.y))
	var digits: Array[int] = _flicker
	if is_settled() or Engine.is_editor_hint():
		if is_nan(multiplier):
			digits = [ThrustGauge.MINUS, ThrustGauge.MINUS]
		else:
			var tenths := clampi(roundi(multiplier * 10.0), 0, 99)
			digits = [ThrustGauge.DIGIT_SEGMENTS[floori(tenths / 10.0)],
					ThrustGauge.DIGIT_SEGMENTS[tenths % 10]]
	_draw_digit(origin + FIRST_DIGIT, digits[0])
	_draw_digit(origin + SECOND_DIGIT, digits[1])
	draw_rect(Rect2(origin + POINT, Vector2.ONE), ThrustGauge.COLOR_LIT)


func _draw_digit(at: Vector2i, lit: int) -> void:
	for s in ThrustGauge.SMALL_SEGMENTS.size():
		if lit & (1 << s):
			var rect := ThrustGauge.SMALL_SEGMENTS[s]
			draw_rect(Rect2(at + rect.position, rect.size), ThrustGauge.COLOR_LIT)

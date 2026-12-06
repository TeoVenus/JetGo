@tool
class_name CheckpointPost
extends Node2D
## The signal post on a checkpoint (see docs/ART.md, Environment): a caged
## lamp over a small 7-segment display, the same hardware as the thrust
## gauge, so it reads as "the number changes here". Presentation only (see
## CLAUDE.md, Architecture): the rules node says which number it stands for
## and whether it is reached, and it draws that.
##
## The display always shows the number of the screen the checkpoint starts.
## The lamp is dark until the worker reaches the checkpoint, then green.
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
const FIRST_DIGIT := Vector2i(9, 18)
const SECOND_DIGIT := Vector2i(18, 18)
const POINT := Rect2i(16, 27, 1, 2)

## The thrust multiplier of the screen this checkpoint starts; NAN for none
## (the top of the climb): dashes.
var multiplier := NAN:
	set(value):
		if not is_same(value, multiplier):
			multiplier = value
			queue_redraw()
## The worker has reached this checkpoint (it is his restart point or one
## below it): the lamp is lit.
var reached := false:
	set(value):
		if value != reached:
			reached = value
			queue_redraw()


func _draw() -> void:
	var origin := -FOOT
	var frame := 1 if reached else 0
	draw_texture_rect_region(SHEET, Rect2(origin, FRAME), Rect2(frame * FRAME.x, 0, FRAME.x, FRAME.y))
	var digits: Array[int] = [ThrustGauge.MINUS, ThrustGauge.MINUS]
	if not is_nan(multiplier):
		var tenths := clampi(roundi(multiplier * 10.0), 0, 99)
		digits = [ThrustGauge.DIGIT_SEGMENTS[floori(tenths / 10.0)],
				ThrustGauge.DIGIT_SEGMENTS[tenths % 10]]
	_draw_digit(origin + FIRST_DIGIT, digits[0])
	_draw_digit(origin + SECOND_DIGIT, digits[1])
	draw_rect(Rect2(origin + POINT.position, POINT.size), ThrustGauge.COLOR_LIT)


func _draw_digit(at: Vector2i, lit: int) -> void:
	for s in ThrustGauge.SMALL_SEGMENTS.size():
		if lit & (1 << s):
			var rect := ThrustGauge.SMALL_SEGMENTS[s]
			draw_rect(Rect2(at + rect.position, rect.size), ThrustGauge.COLOR_LIT)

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
## Reached as he climbs (`pop`), it pops on: it flickers on and off and a
## few sparks fly off its cage and fall.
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
## The lamp popping on: lit or dark for each step and how long it lasts.
const POP_FLICKER: Array = [[true, 0.04], [false, 0.05], [true, 0.03], [false, 0.08]]
## The sparks: where they leave the cage (from the node's origin, the cage
## spans 4 px either side), how many, how fast they fly and fall, how long
## they live, and their colors as they cool: white-hot amber for most of
## their flight, then cooling. A fast spark leaves a 1 px streak behind it.
const SPARK_FROM := Vector2(0, -38)
const SPARK_SPREAD := 4.0
const SPARK_COUNT := 6
const SPARK_SPEED_X := 70.0
const SPARK_SPEED_UP := Vector2(30.0, 90.0)
const SPARK_GRAVITY := 300.0
const SPARK_LIFE := Vector2(0.3, 0.55)
const SPARK_COLORS: Array[Color] = [Color("fee761"), Color("feae34"), Color("f77622")]
## Where each color ends, as a share of the spark's life.
const SPARK_COOLING: Array[float] = [0.45, 0.8, 1.0]
const STREAK_SPEED := 40.0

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

## Seconds since the lamp popped on, while it flickers or sparks fly.
var _pop_time := 0.0
var _sparks: Array[Spark] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_process(false)


## Lights the lamp as the worker reaches the checkpoint: it pops on,
## flickering, and throws a few sparks.
func pop() -> void:
	reached = true
	_pop_time = 0.0
	_sparks.clear()
	for _spark in SPARK_COUNT:
		var spark := Spark.new()
		spark.position = SPARK_FROM + Vector2(_rng.randf_range(-SPARK_SPREAD, SPARK_SPREAD), 0.0)
		spark.velocity = Vector2(_rng.randf_range(-SPARK_SPEED_X, SPARK_SPEED_X),
				-_rng.randf_range(SPARK_SPEED_UP.x, SPARK_SPEED_UP.y))
		spark.life = _rng.randf_range(SPARK_LIFE.x, SPARK_LIFE.y)
		_sparks.append(spark)
	set_process(not Engine.is_editor_hint())
	queue_redraw()


## Whether the lamp is still popping on (flickering or throwing sparks).
func is_popping() -> bool:
	return is_processing()


## How many sparks are flying.
func spark_count() -> int:
	return _sparks.size()


func _process(delta: float) -> void:
	_pop_time += delta
	for spark in _sparks.duplicate():
		spark.age += delta
		spark.velocity.y += SPARK_GRAVITY * delta
		spark.position += spark.velocity * delta
		if spark.age >= spark.life:
			_sparks.erase(spark)
	if _sparks.is_empty() and not _flickering():
		set_process(false)
	queue_redraw()


## Whether the lamp is in its flicker, and if so, whether it is lit now.
func _flickering() -> bool:
	return _flicker_step() >= 0


func _flicker_step() -> int:
	if not is_processing():
		return -1
	var t := _pop_time
	for step in POP_FLICKER.size():
		t -= POP_FLICKER[step][1]
		if t < 0.0:
			return step
	return -1


func _draw() -> void:
	var origin := -FOOT
	var lit := reached
	var step := _flicker_step()
	if step >= 0:
		lit = POP_FLICKER[step][0]
	var frame := 1 if lit else 0
	draw_texture_rect_region(SHEET, Rect2(origin, FRAME), Rect2(frame * FRAME.x, 0, FRAME.x, FRAME.y))
	var digits: Array[int] = [ThrustGauge.MINUS, ThrustGauge.MINUS]
	if not is_nan(multiplier):
		var tenths := clampi(roundi(multiplier * 10.0), 0, 99)
		digits = [ThrustGauge.DIGIT_SEGMENTS[floori(tenths / 10.0)],
				ThrustGauge.DIGIT_SEGMENTS[tenths % 10]]
	_draw_digit(origin + FIRST_DIGIT, digits[0])
	_draw_digit(origin + SECOND_DIGIT, digits[1])
	draw_rect(Rect2(origin + POINT.position, POINT.size), ThrustGauge.COLOR_LIT)
	for spark in _sparks:
		var heat := 0
		while heat < SPARK_COOLING.size() - 1 and spark.age / spark.life > SPARK_COOLING[heat]:
			heat += 1
		var at := spark.position.round()
		if spark.velocity.length() > STREAK_SPEED:
			var behind := (spark.position - spark.velocity.normalized() * 1.5).round()
			if behind != at:
				draw_rect(Rect2(behind, Vector2.ONE), SPARK_COLORS[mini(heat + 1, SPARK_COLORS.size() - 1)])
		draw_rect(Rect2(at, Vector2.ONE), SPARK_COLORS[heat])


func _draw_digit(at: Vector2i, lit: int) -> void:
	for s in ThrustGauge.SMALL_SEGMENTS.size():
		if lit & (1 << s):
			var rect := ThrustGauge.SMALL_SEGMENTS[s]
			draw_rect(Rect2(at + rect.position, rect.size), ThrustGauge.COLOR_LIT)


## One spark off the lamp: where it is, how fast it flies, how long it has
## flown and will.
class Spark:
	var position := Vector2.ZERO
	var velocity := Vector2.ZERO
	var age := 0.0
	var life := 0.0

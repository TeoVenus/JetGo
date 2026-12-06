class_name ThrustGauge
extends Node2D
## The thrust gauge in the HUD's top-left corner: an 80s control panel
## showing the level's thrust multiplier on a big 7-segment display, and the
## aimed nozzle angle as a needle on a round dial and in small 7-segment
## digits. Presentation only (see CLAUDE.md, Architecture): the rules node
## sets the values and it draws them, always the true numbers.
##
## The housing is a PixelLab drawing (art_source/ui/thrust_gauge.md); the
## digits and the needle are drawn here pixel by pixel. Every segment is its
## own shape, so the level-start glitch can flicker single segments. Unlit
## segments are not drawn: on the black glass any ghost made 1 read as 8.

const HOUSING := preload("res://ui/thrust_gauge/sprites/thrust_gauge.png")

## The segments of a 7-segment digit, a to g (top, top right, bottom right,
## bottom, bottom left, top left, middle), as rects on the big 12x21 digit:
## bold 3 px strokes whose ends overlap, so the corners are filled (open
## corners read as broken dashes), the most readable thing on screen.
const BIG_SEGMENTS: Array[Rect2i] = [
	Rect2i(0, 0, 12, 3), Rect2i(9, 0, 3, 12), Rect2i(9, 9, 3, 12), Rect2i(0, 18, 12, 3),
	Rect2i(0, 9, 3, 12), Rect2i(0, 0, 3, 12), Rect2i(0, 9, 12, 3),
]
const BIG_SIZE := Vector2i(12, 21)
## The same on the small 6x11 digit of the angle (and the checkpoint posts):
## 2 px strokes whose ends overlap, so the corners are filled. With 1 px
## strokes and open corners the small digits read as broken dashes.
const SMALL_SEGMENTS: Array[Rect2i] = [
	Rect2i(0, 0, 6, 2), Rect2i(4, 0, 2, 6), Rect2i(4, 4, 2, 7), Rect2i(0, 9, 6, 2),
	Rect2i(0, 4, 2, 7), Rect2i(0, 0, 2, 6), Rect2i(0, 4, 6, 2),
]
const SMALL_SIZE := Vector2i(6, 11)
## Lit segments of 0-9 (bits a to g, a lowest) and the minus sign.
const DIGIT_SEGMENTS: Array[int] = [
	0b0111111, 0b0000110, 0b1011011, 0b1001111, 0b1100110,
	0b1101101, 0b1111101, 0b0000111, 0b1111111, 0b1101111,
]
const MINUS := 0b1000000

## The multiplier's readout, "x" then digit, point, digit, in housing pixels:
## where the x and the first digit's top-left corner go.
const THRUST_X := Vector2i(10, 29)
## The "x", 7x7 with 3 px strokes, as bold as the digits ("#" lit).
const THRUST_X_GLYPH: Array[String] = [
	"##...##",
	"###.###",
	".#####.",
	"..###..",
	".#####.",
	"###.###",
	"##...##",
]
const THRUST_DIGITS := Vector2i(19, 15)
const THRUST_DIGIT_GAP := 7  # room for the point between the digits
const THRUST_POINT := Rect2i(33, 33, 3, 3)
## The angle's three digits (or minus and two), top-left of the first.
const ANGLE_DIGITS := Vector2i(88, 19)
const ANGLE_DIGIT_GAP := 2
## The dial's center and needle length, in housing pixels.
const DIAL_CENTER := Vector2i(73, 24)
const NEEDLE_LENGTH := 8

const COLOR_LIT := Color("fee761")
const COLOR_NEEDLE_HUB := Color("feae34")

## The level's thrust multiplier, shown with one decimal.
var multiplier := 1.0:
	set(value):
		if value != multiplier:
			multiplier = value
			queue_redraw()
## The aimed nozzle angle in whole degrees, counterclockwise from
## horizontal-right.
var angle_deg := 90:
	set(value):
		if value != angle_deg:
			angle_deg = value
			queue_redraw()


func _draw() -> void:
	draw_texture(HOUSING, Vector2.ZERO)
	_draw_thrust()
	_draw_angle()


func _draw_thrust() -> void:
	# The "x", its bottom on the digits' baseline.
	for y in THRUST_X_GLYPH.size():
		for x in THRUST_X_GLYPH[y].length():
			if THRUST_X_GLYPH[y][x] == "#":
				_pixel(THRUST_X + Vector2i(x, y), COLOR_LIT)
	var tenths := clampi(roundi(multiplier * 10.0), 0, 99)
	_draw_digit(THRUST_DIGITS, DIGIT_SEGMENTS[floori(tenths / 10.0)], BIG_SEGMENTS)
	draw_rect(Rect2(THRUST_POINT), COLOR_LIT)
	var second := THRUST_DIGITS + Vector2i(BIG_SIZE.x + THRUST_DIGIT_GAP, 0)
	_draw_digit(second, DIGIT_SEGMENTS[tenths % 10], BIG_SEGMENTS)


func _draw_angle() -> void:
	# Three places, right-aligned: "-45", " 90", "270".
	var value := clampi(angle_deg, -99, 999)
	var places: Array[int] = [0, 0, 0]  # segment bits, 0 for blank
	var magnitude := absi(value)
	var i := 2
	while true:
		places[i] = DIGIT_SEGMENTS[magnitude % 10]
		magnitude = floori(magnitude / 10.0)
		i -= 1
		if magnitude == 0 or i < 0:
			break
	if value < 0 and i >= 0:
		places[i] = MINUS
	for place in 3:
		var at := ANGLE_DIGITS + Vector2i(place * (SMALL_SIZE.x + ANGLE_DIGIT_GAP), 0)
		_draw_digit(at, places[place], SMALL_SEGMENTS)
	_draw_needle()


## A needle from the dial's center the way the nozzle aims, pixel by pixel.
func _draw_needle() -> void:
	var direction := Vector2.from_angle(-deg_to_rad(float(angle_deg)))
	var tip := Vector2i((Vector2(DIAL_CENTER) + direction * NEEDLE_LENGTH).round())
	var steps := maxi(absi(tip.x - DIAL_CENTER.x), absi(tip.y - DIAL_CENTER.y))
	for step in steps + 1:
		var t := float(step) / float(maxi(steps, 1))
		_pixel(Vector2i(Vector2(DIAL_CENTER).lerp(Vector2(tip), t).round()), COLOR_LIT)
	_pixel(DIAL_CENTER, COLOR_NEEDLE_HUB)


## The lit segments of a digit at `at`: those whose bit `lit` has.
func _draw_digit(at: Vector2i, lit: int, segments: Array[Rect2i]) -> void:
	for s in segments.size():
		if lit & (1 << s):
			var rect := segments[s]
			draw_rect(Rect2(at + rect.position, rect.size), COLOR_LIT)


func _pixel(at: Vector2i, color: Color) -> void:
	draw_rect(Rect2(at, Vector2.ONE), color)

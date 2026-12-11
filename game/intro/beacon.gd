class_name Beacon
extends Node2D
## The amber emergency beacon on top of the jetpack's charging station
## (docs/GDD.md, The collapsing factory: the lights come back as dim amber
## emergency lights, never red). A rotating lamp drawn pixel by pixel: off, a
## dull dark dome; on, its reflector turns, so a bright band slides across
## the dome and two soft fans of amber light sweep the hall, one each way,
## widest as they face the viewer. Presentation only. Its origin is the
## middle of its base's bottom edge; it is 14 px wide and 12 tall above it.

## Turns a second.
const TURN_SPEED := 0.8
## Length and half width (at the far end) of a light fan, px.
const BEAM_LENGTH := 230.0
const BEAM_HALF_WIDTH := 46.0
## How strong a fan is facing the viewer (it fades to nothing edge on).
const BEAM_ALPHA := 0.22
## docs/ART.md, Color roles (amber: hazard stripes and warm light, never red).
const OUTLINE := Color("181425")
const STEEL := Color("3a4466")
const STEEL_LIT := Color("5a6988")
const DOME_OFF := Color("733e39")
const DOME_OFF_LIT := Color("b86f50")
const DOME := Color("f77622")
const DOME_LIT := Color("feae34")
const DOME_HOT := Color("fee761")
## The dome's glass, inside its outline: 10 px wide, a row narrower on top.
const GLASS := Rect2(-5, -10, 10, 7)
const GLASS_TOP := Rect2(-4, -11, 8, 1)

## Lit and turning.
var on := false:
	set(value):
		on = value
		queue_redraw()

var _turn := 0.0


func _process(delta: float) -> void:
	if not on:
		return
	_turn = fmod(_turn + delta * TURN_SPEED, 1.0)
	queue_redraw()


func _draw() -> void:
	if on:
		_draw_beams()
	# The base: a steel collar, lit along its top.
	draw_rect(Rect2(-7, -3, 14, 3), OUTLINE)
	draw_rect(Rect2(-6, -2, 12, 1), STEEL)
	draw_rect(Rect2(-6, -3, 12, 1), STEEL_LIT)
	# The dome's outline, then its glass.
	draw_rect(Rect2(-6, -10, 12, 7), OUTLINE)
	draw_rect(Rect2(-5, -11, 10, 1), OUTLINE)
	draw_rect(Rect2(-4, -12, 8, 1), OUTLINE)
	var glass := DOME if on else DOME_OFF
	draw_rect(GLASS, glass)
	draw_rect(GLASS_TOP, glass)
	if not on:
		# A dull glint, top left.
		draw_rect(Rect2(-4, -10, 1, 2), DOME_OFF_LIT)
		return
	# The reflector's bright band, 3 px wide with a hot core, sliding across.
	var x := GLASS.position.x + floori(_turn * (GLASS.size.x - 2.0))
	draw_rect(Rect2(x, GLASS.position.y, 3, GLASS.size.y), DOME_LIT)
	draw_rect(Rect2(x + 1, GLASS.position.y + 1, 1, GLASS.size.y - 2), DOME_HOT)


## Two fans of light from the dome, opposite each other: each points the way
## the reflector faces, sideways, and is drawn while it faces the viewer.
func _draw_beams() -> void:
	for side: float in [0.0, 0.5]:
		var angle := TAU * (_turn + side)
		var facing := sin(angle)
		if facing <= 0.0:
			continue
		var reach := cos(angle) * BEAM_LENGTH
		var spread := BEAM_HALF_WIDTH * (0.4 + 0.6 * facing)
		var origin := Vector2(0, -7)
		var color := Color(DOME_LIT, BEAM_ALPHA * facing)
		draw_colored_polygon(PackedVector2Array([origin,
				origin + Vector2(reach, -spread), origin + Vector2(reach, spread)]), color)

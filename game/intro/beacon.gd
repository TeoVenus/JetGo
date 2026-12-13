class_name Beacon
extends Node2D
## The amber emergency beacon on top of the jetpack's charging station
## (docs/GDD.md, The collapsing factory: the lights come back as dim amber
## emergency lights, never red). A rotating lamp drawn pixel by pixel: off, a
## dull dark dome; on, its reflector turns, so a bright band slides across
## the dome and two fans of amber light sweep the hall, one each way, widest
## as they face the viewer. The light stays in the palette: under a fan every
## pixel turns into its lit color (LIGHT_MAP, PaletteLight), never
## a blend. Presentation only. Its origin is the middle of its base's bottom
## edge; it is 14 px wide and 12 tall above it.

## Turns a second.
const TURN_SPEED := 0.35
## Length and half width (at the far end) of a light fan, px, facing the
## viewer; it narrows as it turns edge on and is gone under MIN_FACING.
const BEAM_LENGTH := 80.0
const BEAM_HALF_WIDTH := 12.0
const MIN_FACING := 0.25
## What the amber light turns each Endesga 32 color into (PaletteLight).
const LIGHT_MAP := PaletteLight.AMBER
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
		if _beams != null:
			_beams.queue_redraw()

var _turn := 0.0
## The light fans, under the lamp: their own canvas item, for the shader.
var _beams: Node2D


func _ready() -> void:
	_beams = Node2D.new()
	_beams.name = "Beams"
	_beams.show_behind_parent = true
	_beams.material = PaletteLight.material(LIGHT_MAP)
	_beams.draw.connect(_draw_beams)
	# The lamps' light read the screen before the catwalks were drawn: the
	# fans, drawn over them, need a fresh copy.
	var fresh := PaletteLight.fresh_screen()
	fresh.show_behind_parent = true
	add_child(fresh)
	add_child(_beams)


func _process(delta: float) -> void:
	if not on:
		return
	_turn = fmod(_turn + delta * TURN_SPEED, 1.0)
	queue_redraw()
	_beams.queue_redraw()


func _draw() -> void:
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
## the reflector faces, sideways, and is drawn while it faces the viewer. The
## shader decides the colors; the fill only marks the shape.
func _draw_beams() -> void:
	if not on:
		return
	for side: float in [0.0, 0.5]:
		var angle := TAU * (_turn + side)
		var facing := sin(angle)
		if facing < MIN_FACING:
			continue
		var reach := roundf(cos(angle) * BEAM_LENGTH)
		var spread := roundf(BEAM_HALF_WIDTH * facing)
		var origin := Vector2(0, -7)
		_beams.draw_colored_polygon(PackedVector2Array([origin,
				origin + Vector2(reach, -spread), origin + Vector2(reach, spread)]), Color.WHITE)


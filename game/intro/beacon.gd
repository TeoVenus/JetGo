class_name Beacon
extends Node2D
## The amber emergency beacon on top of the jetpack's charging station
## (docs/GDD.md, The collapsing factory: the lights come back as dim amber
## emergency lights, never red). A rotating lamp drawn pixel by pixel: off, a
## dull dark dome; on, its reflector turns, so a bright band slides across
## the dome and two fans of amber light sweep the hall, one each way, widest
## as they face the viewer. The light stays in the palette: under a fan every
## pixel turns into its lit color (LIGHT_MAP, palette_light.gdshader), never
## a blend. Presentation only. Its origin is the middle of its base's bottom
## edge; it is 14 px wide and 12 tall above it.

## Turns a second.
const TURN_SPEED := 0.8
## Length and half width (at the far end) of a light fan, px, facing the
## viewer; it narrows as it turns edge on and is gone under MIN_FACING.
const BEAM_LENGTH := 140.0
const BEAM_HALF_WIDTH := 22.0
const MIN_FACING := 0.25
## What the amber light turns each Endesga 32 color into: one step warmer and
## lighter (steel to rust, grey to tan, amber to yellow). The hazard reds, the
## exit's greens and the reactor's blues stay as they are, so the light never
## changes what a color means (docs/ART.md, Color roles).
const LIGHT_MAP := {
	"181425": "3e2731", "262b44": "733e39", "3a4466": "733e39", "5a6988": "b86f50",
	"8b9bb4": "e4a672", "c0cbdc": "ead4aa", "ffffff": "ffffff", "3e2731": "733e39",
	"733e39": "b86f50", "be4a2f": "d77643", "d77643": "e4a672", "e4a672": "ead4aa",
	"ead4aa": "ead4aa", "b86f50": "e4a672", "a22633": "a22633", "e43b44": "e43b44",
	"ff0044": "ff0044", "f77622": "feae34", "feae34": "fee761", "fee761": "fee761",
	"63c74d": "63c74d", "3e8948": "3e8948", "265c42": "265c42", "193c3e": "193c3e",
	"124e89": "124e89", "0099db": "0099db", "2ce8f5": "2ce8f5", "68386c": "68386c",
	"b55088": "b55088", "f6757a": "f6757a", "e8b796": "ead4aa", "c28569": "e8b796",
}
const LIGHT_SHADER := preload("res://intro/palette_light.gdshader")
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
	var light := ShaderMaterial.new()
	light.shader = LIGHT_SHADER
	var from := PackedVector3Array()
	var to := PackedVector3Array()
	for color: String in LIGHT_MAP:
		from.append(_rgb(Color(color)))
		to.append(_rgb(Color(LIGHT_MAP[color])))
	light.set_shader_parameter(&"from_colors", from)
	light.set_shader_parameter(&"to_colors", to)
	light.set_shader_parameter(&"count", from.size())
	_beams.material = light
	_beams.draw.connect(_draw_beams)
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


static func _rgb(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)

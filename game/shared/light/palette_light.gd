class_name PaletteLight
## Light in the palette (docs/ART.md, Color roles; palette_light.gdshader):
## under a light shape every pixel turns into its lit color from a map of
## Endesga 32 colors, never a blend, so light never adds a color off the
## palette. Presentation only.
##
## A shape drawn with one of these materials reads the screen as it stands
## when the first such shape of the frame is drawn. A light drawn later over
## things drawn since (the beacon's beams over the catwalks) needs a fresh
## copy of the screen first: put a BackBufferCopy (fresh_screen()) right
## before it.

const SHADER := preload("res://shared/light/palette_light.gdshader")

## Amber light, full strength: each color one step warmer and lighter
## (steel to rust, grey to tan, amber to yellow). The hazard reds, the exit's
## greens and the reactor's blues stay as they are, so the light never
## changes what a color means.
const AMBER := {
	"181425": "3e2731", "262b44": "733e39", "3a4466": "733e39", "5a6988": "b86f50",
	"8b9bb4": "e4a672", "c0cbdc": "ead4aa", "ffffff": "ffffff", "3e2731": "733e39",
	"733e39": "b86f50", "be4a2f": "d77643", "d77643": "e4a672", "e4a672": "ead4aa",
	"ead4aa": "ead4aa", "b86f50": "e4a672", "a22633": "a22633", "e43b44": "e43b44",
	"ff0044": "ff0044", "f77622": "feae34", "feae34": "fee761", "fee761": "fee761",
	"63c74d": "63c74d", "3e8948": "3e8948", "265c42": "265c42", "193c3e": "193c3e",
	"124e89": "124e89", "0099db": "0099db", "2ce8f5": "2ce8f5", "68386c": "68386c",
	"b55088": "b55088", "f6757a": "f6757a", "e8b796": "ead4aa", "c28569": "e8b796",
}

## Glow, right at a lamp: two steps up, so the hot spot reads as light on the
## steel, not a rust stain (steel to tan, dark steel to rust).
const GLOW := {
	"181425": "3e2731", "262b44": "733e39", "3a4466": "b86f50", "5a6988": "e4a672",
	"8b9bb4": "ead4aa", "3e2731": "733e39", "733e39": "b86f50", "b86f50": "e4a672",
}

## Dim light, the edge of a lamp's pool: the dark steel one step lighter
## (still cool), rust one step warmer. Every other color stays.
const DIM := {
	"181425": "262b44", "262b44": "3a4466", "3a4466": "5a6988", "3e2731": "733e39",
}

## Glow on the Cooling and Ventilation's plum brick: as GLOW, but the brick
## two steps up to tan, since one step (rust) is already its dim pool.
const BRICK_GLOW := {
	"181425": "3e2731", "262b44": "733e39", "3a4466": "b86f50", "5a6988": "e4a672",
	"8b9bb4": "ead4aa", "3e2731": "b86f50", "733e39": "b86f50", "b86f50": "e4a672",
}

## Dim light on the Control Room's teal tiles: the tiles one step up to their
## own lines' teal, the grout to the tiles' teal, steel as DIM. Never further:
## the next green up is the exit's.
const TILE_DIM := {
	"181425": "193c3e", "193c3e": "265c42", "262b44": "3a4466", "3a4466": "5a6988",
	"3e2731": "733e39",
}

## Glow on the teal tiles: the tiles as TILE_DIM (a warm spot on teal reads as
## rust, not light), steel and rust as GLOW.
const TILE_GLOW := {
	"181425": "193c3e", "193c3e": "265c42", "262b44": "733e39", "3a4466": "b86f50",
	"5a6988": "e4a672", "8b9bb4": "ead4aa", "3e2731": "733e39", "733e39": "b86f50",
	"b86f50": "e4a672",
}


## A material that lights what is under its shapes with `map`.
static func material(map: Dictionary) -> ShaderMaterial:
	var light := ShaderMaterial.new()
	light.shader = SHADER
	var from := PackedVector3Array()
	var to := PackedVector3Array()
	for color: String in map:
		from.append(_rgb(Color(color)))
		to.append(_rgb(Color(map[color])))
	light.set_shader_parameter(&"from_colors", from)
	light.set_shader_parameter(&"to_colors", to)
	light.set_shader_parameter(&"count", from.size())
	return light


## A fresh copy of the whole screen for the lights drawn after it.
static func fresh_screen() -> BackBufferCopy:
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	return copy


static func _rgb(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)

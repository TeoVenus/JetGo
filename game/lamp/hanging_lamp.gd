@tool
class_name HangingLamp
extends Node2D
## An emergency lamp hanging under a catwalk (docs/ART.md, Lamps), lit on the
## plant's emergency power: a warm pool of light on the wall and the
## structure behind it. Placed by the middle of its fixture's top row, flush
## under the platform it hangs from. Presentation only: it never collides.
##
## The light stays in the palette (PaletteLight): a small hot spot at the
## bulb, a wider dim pool around it, dithered at the edges, the classic pixel
## way to fade. Drawn behind the platforms, so they keep their exact colors
## and always read as places to stand; in front of the wall and the
## structure, which it lights. The lamp hangs in the levels' plane, so as the
## camera moves its light slides over the slower wall: depth.

## The fixtures, each made for its section's ceilings (art_source/lamps):
## Reactor Core's steel shade throwing a cone of light down and caged
## bulkhead lamp glowing all round; Cooling and Ventilation's lamp clamped
## under a pipe; the Control Room's small caged ceiling lamp; the Loading
## Bay's wide high-bay lamp.
enum Kind { SHADE, CAGE, CLAMP, CEILING, HIGH_BAY }

## The wall the light falls on, which decides its colors: steel panels
## (Reactor Core, Loading Bay), plum brick (Cooling and Ventilation), teal
## tiles (Control Room).
enum Wall { STEEL, BRICK, TILE }

const FIXTURES: Array[Texture2D] = [
	preload("res://lamp/sprites/shade_lamp.png"),
	preload("res://lamp/sprites/cage_lamp.png"),
	preload("res://lamp/sprites/clamp_lamp.png"),
	preload("res://lamp/sprites/ceiling_lamp.png"),
	preload("res://lamp/sprites/high_bay_lamp.png"),
]
## Where the light starts, up from the fixture's bottom row: the bulb.
const BULB_UP := 3
## Behind the platforms, the reactor and the elevator; in front of the
## structure (z -8) and the wall.
const LIGHT_Z := -7
## The fixture: behind the worker and the platforms, like a bracket.
const FIXTURE_Z := -1
## The falloff, as shares of the reach: each tier ends at its first share
## and is dithered into the next one out up to its second.
## No amber tier between them: on the wall's steel it gives rust, the
## drips' color, and reads as a stain, not light.
const HOT := [0.11, 0.18]
const POOL := [0.72, 0.86]
const BOUNDS := [HOT, POOL]
## Each wall's light, a map a tier, inside out: hot, dim (PaletteLight).
## On the walls here the dim pool lights every other pixel only: the teal
## tiles' one step up is a green, and a solid green patch would read as the
## exit's color.
const SOFT_WALLS: Array[int] = [Wall.TILE]
const LIGHTS: Array[Array] = [
	[PaletteLight.GLOW, PaletteLight.DIM],
	[PaletteLight.BRICK_GLOW, PaletteLight.DIM],
	[PaletteLight.TILE_GLOW, PaletteLight.TILE_DIM],
]

@export var kind := Kind.SHADE:
	set(value):
		kind = value
		_rebuild()

## The wall behind the lamp.
@export var wall := Wall.STEEL:
	set(value):
		wall = value
		_rebuild()

## How far the light reaches from the bulb, px.
@export_range(32, 200, 1) var reach := 120:
	set(value):
		reach = value
		_rebuild()

## Half the angle of the cone, from straight down: 180 lights all round.
@export_range(20, 180, 1) var spread := 58:
	set(value):
		spread = value
		_rebuild()

var _fixture: Sprite2D
## The light, one sprite a tier: hot, dim.
var _tiers: Array[Sprite2D] = []


func _ready() -> void:
	_rebuild()


## The fixture's texture.
func fixture() -> Texture2D:
	return FIXTURES[kind]


## Where the light starts, in the lamp's frame.
func bulb() -> Vector2:
	return Vector2(0, fixture().get_height() - BULB_UP)


## The light masks, one a tier (hot, dim), as images the size of the
## lit square around the bulb (side 2 * reach + 1, the bulb in the middle).
## Every pixel is in at most one; the shapes and dither are the same on every
## run. Soft: the dim pool on every other pixel only (SOFT_WALLS).
static func masks(reach_: int, spread_: float, soft := false) -> Array[Image]:
	var side := 2 * reach_ + 1
	var images: Array[Image] = []
	for i in BOUNDS.size():
		images.append(Image.create_empty(side, side, false, Image.FORMAT_RGBA8))
	for y in side:
		for x in side:
			var tier := _tier(x - reach_, y - reach_, reach_, spread_, x, y)
			if soft and tier == BOUNDS.size() - 1 and (x + y) % 2 == 1:
				continue
			if tier >= 0:
				images[tier].set_pixel(x, y, Color.WHITE)
	return images


## The tier lighting one pixel, dx, dy from the bulb: 0 hot, 1 dim, -1 dark.
static func _tier(dx: int, dy: int, reach_: int, spread_: float, x: int, y: int) -> int:
	var r := Vector2(dx, dy * 1.1).length() / reach_
	# From straight down; measured from a little above the bulb so the cone
	# has a rounded top, not a point.
	var angle := rad_to_deg(absf(atan2(dx, dy + 6.0)))
	var checker := (x + y) % 2 == 0
	var sparse := checker and ((x >> 1) + y) % 2 == 0
	var dim := BOUNDS.size() - 1
	if angle > spread_:
		# A sparse fringe along the cone's sides.
		return dim if angle <= spread_ + 8.0 and r <= POOL[1] and sparse else -1
	if r > 1.0:
		return -1
	var tier := -1
	for i in BOUNDS.size():
		var bounds: Array = BOUNDS[i]
		if r < bounds[0]:
			tier = i
			break
		if r < bounds[1]:
			tier = i if checker else (i + 1 if i < dim else -1)
			break
	if tier == -1 and r >= POOL[1]:
		tier = dim if sparse else -1
	# The hot spot stays in the cone's middle.
	if tier >= 0 and tier < dim and angle > spread_ - 8.0:
		tier = dim
	return tier


func _rebuild() -> void:
	if not is_inside_tree():
		return
	# Built here, not in _ready: in the editor a lamp can get this script
	# while already in the tree, and then _ready never runs.
	if _fixture == null:
		_fixture = _add_sprite(&"Fixture", FIXTURE_Z)
		for i in BOUNDS.size():
			_tiers.append(_add_sprite(StringName("Light%d" % i), LIGHT_Z))
	for i in _tiers.size():
		_tiers[i].material = PaletteLight.material(LIGHTS[wall][i])
	_fixture.texture = fixture()
	_fixture.position = Vector2(-floorf(fixture().get_width() / 2.0), 0)
	var images := masks(reach, spread, wall in SOFT_WALLS)
	var corner := bulb() - Vector2(reach, reach)
	for i in _tiers.size():
		_tiers[i].texture = ImageTexture.create_from_image(images[i])
		_tiers[i].position = corner


func _add_sprite(sprite_name: StringName, z: int) -> Sprite2D:
	var stale := get_node_or_null(NodePath(sprite_name))
	if stale != null:
		remove_child(stale)
		stale.queue_free()
	var sprite := Sprite2D.new()
	sprite.name = sprite_name
	sprite.centered = false
	sprite.z_index = z
	add_child(sprite)
	return sprite

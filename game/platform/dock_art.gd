class_name DockArt
extends RefCounted
## Draws a Loading Bay platform pixel by pixel (see docs/ART.md, Environment):
## the edge of a concrete loading dock slab seen from the side, exactly the
## size of the platform. Along the top a worn pale edge, the brightest thing
## (where the worker stands); under it a painted band of black and yellow
## safety stripes; then the concrete face, pitted and darker going down, cut
## by expansion joints, and on slabs tall enough black rubber dock bumpers.
## Every row and column of the rectangle is filled, so everything that looks
## solid is. Lit from the top left. Coordinates are local to the platform:
## its top-left corner is (0, 0).

## Width of one stripe, measured along the edge; a yellow and a black one
## make one repeat.
const STRIPE := 6
## A joint cuts the face every this many px from the left end.
const JOINT_SPACING := 64
## Slabs at least this tall carry rubber bumpers on their face.
const BUMPER_MIN_HEIGHT := 40
## A bumper every this many px, centered on the slab.
const BUMPER_SPACING := 48
const BUMPER_WIDTH := 10

const TOP := Color("c0cbdc")
const CONCRETE := Color("8b9bb4")
const CONCRETE_DARK := Color("5a6988")
const SHADE := Color("3a4466")
const SHADOW := Color("262b44")
const BLACK := Color("181425")
## Safety paint. Never the gauge's and flame's brighter fee761.
const YELLOW := Color("feae34")
## Yellow paint worn through to the concrete.
const WORN := Color("e4a672")


## The platform's picture. `pick` varies the wear, so platforms of the same
## size differ (pass the same value for the same look).
static func render(size: Vector2i, pick: int) -> Image:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = pick
	var band := band_rows(size.y)
	var face_top := band.y + 1
	_draw_face(image, size, face_top, rng)
	# The top edge: 2 px of worn pale concrete, a darker line under it.
	image.fill_rect(Rect2i(0, 0, size.x, 2), TOP)
	image.fill_rect(Rect2i(0, 2, size.x, 1), CONCRETE_DARK)
	_draw_stripes(image, size, band, rng)
	if size.y >= BUMPER_MIN_HEIGHT:
		for x in bumper_xs(size.x):
			_draw_bumper(image, x, face_top + 3, size.y - 4)
	# The ends: lit on the left, in shade on the right.
	image.fill_rect(Rect2i(0, 3, 1, size.y - 3), CONCRETE)
	image.fill_rect(Rect2i(size.x - 1, 3, 1, size.y - 3), SHADE)
	# The underside in shadow.
	image.fill_rect(Rect2i(0, size.y - 1, size.x, 1), SHADOW)
	return image


## The first and last row of the stripe band.
static func band_rows(height: int) -> Vector2i:
	var rows := clampi(roundi(height * 0.25), 5, 10)
	return Vector2i(3, 3 + rows - 1)


## The left edge of every bumper, spread evenly around the slab's middle.
static func bumper_xs(width: int) -> Array[int]:
	var xs: Array[int] = []
	var count := maxi(1, floori(float(width) / BUMPER_SPACING))
	var first := roundi((width - (count - 1) * BUMPER_SPACING - BUMPER_WIDTH) / 2.0)
	for i in count:
		xs.append(first + i * BUMPER_SPACING)
	return xs


static func _draw_face(image: Image, size: Vector2i, top: int, rng: RandomNumberGenerator) -> void:
	# Pale under the band, darker going down.
	var split := top + maxi(2, roundi((size.y - top) * 0.45))
	image.fill_rect(Rect2i(0, top, size.x, split - top), CONCRETE)
	image.fill_rect(Rect2i(0, split, size.x, size.y - split), CONCRETE_DARK)
	image.fill_rect(Rect2i(0, size.y - 3, size.x, 2), SHADE)
	# Pits, one shade darker than the concrete around them.
	for i in roundi(size.x * (size.y - top) / 40.0):
		var x := rng.randi_range(1, size.x - 2)
		var y := rng.randi_range(top, size.y - 4)
		var under := image.get_pixel(x, y)
		image.set_pixel(x, y, CONCRETE_DARK if under == CONCRETE else SHADE)
	# Expansion joints: a dark seam with a lit edge on its left.
	var joint := JOINT_SPACING
	while joint < size.x - 8:
		image.fill_rect(Rect2i(joint, top, 1, size.y - top - 1), SHADE)
		image.fill_rect(Rect2i(joint - 1, top, 1, size.y - top - 3), CONCRETE)
		joint += JOINT_SPACING


static func _draw_stripes(image: Image, size: Vector2i, band: Vector2i, rng: RandomNumberGenerator) -> void:
	for y in range(band.x, band.y + 1):
		for x in size.x:
			# Leaning right going up, like hazard tape.
			var yellow := posmod(x + y, 2 * STRIPE) < STRIPE
			image.set_pixel(x, y, YELLOW if yellow else BLACK)
	# Scuffs where boots and pallets wore the paint off.
	for i in roundi(size.x / 12.0):
		var x := rng.randi_range(0, size.x - 3)
		var y := rng.randi_range(band.x, band.y)
		for dx in rng.randi_range(1, 3):
			if image.get_pixel(x + dx, y) == YELLOW:
				image.set_pixel(x + dx, y, WORN)
	# The band's bottom edge in shadow.
	image.fill_rect(Rect2i(0, band.y + 1, size.x, 1), SHADOW)


## A black rubber bumper bolted to the face, from `top` to `bottom`.
static func _draw_bumper(image: Image, x: int, top: int, bottom: int) -> void:
	image.fill_rect(Rect2i(x, top, BUMPER_WIDTH, bottom - top), BLACK)
	image.fill_rect(Rect2i(x + 1, top + 1, BUMPER_WIDTH - 2, bottom - top - 2), SHADOW)
	image.fill_rect(Rect2i(x + 1, top + 1, BUMPER_WIDTH - 2, 1), SHADE)
	# Two bolt heads.
	for y in [top + 3, bottom - 4]:
		image.set_pixel(x + floori(BUMPER_WIDTH / 2.0), y, CONCRETE_DARK)

class_name RaisedFloorArt
extends RefCounted
## Draws a Control Room platform pixel by pixel (see docs/ART.md, Environment):
## a broken-off section of 1980s computer room raised floor seen from the side,
## exactly the size of the platform. Along the top a row of pale floor tiles,
## their top row the brightest thing (where the worker stands); under them a
## dark stringer, then the black void under the floor with steel pedestals and
## sagging cables; along the bottom a steel base plate. Every row and column of
## the rectangle is filled, so everything that looks solid is. Lit from the top
## left. Coordinates are local to the platform: its top-left corner is (0, 0).

## Width of one floor tile; its seams fall every this many px from the left end,
## and a pedestal stands under each seam.
const TILE_WIDTH := 24
## How far an end pedestal's center is from the platform's end.
const END_POST := 4
## A pedestal under a seam closer than this to an end pedestal is left out.
const POST_GAP := 10

const TOP := Color("c0cbdc")
const TILE_SHADE := Color("8b9bb4")
const STEEL := Color("5a6988")
const STEEL_DARK := Color("3a4466")
const SHADOW := Color("262b44")
const VOID := Color("181425")
const RUST := Color("733e39")
const RUST_DARK := Color("3e2731")


## The platform's picture. `pick` varies the cables and the wear, so
## platforms of the same size differ (pass the same value for the same look).
static func render(size: Vector2i, pick: int) -> Image:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = pick
	var tiles := tile_depth(size.y)
	var base := clampi(roundi(size.y * 0.12), 3, 6)
	var void_top := tiles + 2
	var void_bottom := size.y - base - 1

	_draw_tiles(image, size, tiles, rng)
	# The stringer under the tiles.
	image.fill_rect(Rect2i(0, tiles, size.x, 1), SHADOW)
	image.fill_rect(Rect2i(0, tiles + 1, size.x, 1), STEEL_DARK)
	# The void, darkest at the top, the far side of the floor lit faintly low down.
	var back := void_bottom - maxi(2, roundi((void_bottom - void_top + 1) / 3.0)) + 1
	image.fill_rect(Rect2i(0, void_top, size.x, back - void_top), VOID)
	image.fill_rect(Rect2i(0, back, size.x, void_bottom - back + 1), SHADOW)
	var posts := post_xs(size.x)
	_draw_cables(image, posts, void_top, back, rng)
	for x in posts:
		_draw_post(image, x, void_top, void_bottom)
	# Steel end caps close the void, so its outline holds on a dark wall.
	image.fill_rect(Rect2i(0, void_top, 1, void_bottom - void_top + 1), STEEL)
	image.fill_rect(Rect2i(1, void_top, 1, void_bottom - void_top + 1), STEEL_DARK)
	image.fill_rect(Rect2i(size.x - 2, void_top, 1, void_bottom - void_top + 1), SHADOW)
	image.fill_rect(Rect2i(size.x - 1, void_top, 1, void_bottom - void_top + 1), STEEL_DARK)
	_draw_base(image, size, base, posts)
	return image


## How deep the floor tiles are on a platform `height` px tall.
static func tile_depth(height: int) -> int:
	return clampi(roundi(height * 0.27), 5, 12)


## The center x of every pedestal: one in from each end and one under each
## tile seam that is not too close to them.
static func post_xs(width: int) -> Array[int]:
	var xs: Array[int] = [END_POST]
	var x := TILE_WIDTH
	while x < width - END_POST - POST_GAP:
		if x - END_POST >= POST_GAP:
			xs.append(x)
		x += TILE_WIDTH
	xs.append(width - 1 - END_POST)
	return xs


static func _draw_tiles(image: Image, size: Vector2i, depth: int, rng: RandomNumberGenerator) -> void:
	var shade := 2 if depth >= 8 else 1
	image.fill_rect(Rect2i(0, 0, size.x, depth - shade), TOP)
	image.fill_rect(Rect2i(0, depth - shade, size.x, shade), TILE_SHADE)
	# The ends: lit on the left, in shade on the right. The top row runs whole.
	for y in range(1, depth):
		image.set_pixel(size.x - 1, y, TILE_SHADE if y < depth - shade else STEEL)
	# Seams, a lit edge then a dark gap, below the top row.
	var x := TILE_WIDTH
	while x < size.x - 2:
		for y in range(1, depth):
			image.set_pixel(x - 1, y, STEEL)
			image.set_pixel(x, y, SHADOW)
		x += TILE_WIDTH
	# A scuff or two low on some tiles.
	var left := 1
	while left < size.x - 4:
		var right := mini(left + TILE_WIDTH - 2, size.x - 2)
		if rng.randf() < 0.6 and depth - shade - 2 >= 1 and right - left > 6:
			var at := rng.randi_range(left + 1, right - 5)
			var y := depth - shade - 1 - rng.randi_range(0, 1)
			for i in rng.randi_range(2, 4):
				image.set_pixel(at + i, y, TILE_SHADE)
		left += TILE_WIDTH


## A thick cable bundle sagging between each pair of pedestals, under their
## heads, now and then with a thin cable beside it.
static func _draw_cables(image: Image, posts: Array[int], top: int, low: int, rng: RandomNumberGenerator) -> void:
	for i in posts.size() - 1:
		var from := posts[i] + 2
		var to := posts[i + 1] - 2
		if to - from < 4:
			continue
		var start := top + 2
		var sag := (low - 2 - start) * rng.randf_range(0.45, 0.9)
		var thin := rng.randf() < 0.35
		for x in range(from, to + 1):
			var t := float(x - from) / float(to - from)
			var y := start + roundi(sag * 4.0 * t * (1.0 - t))
			image.set_pixel(x, y, STEEL)
			image.set_pixel(x, y + 1, STEEL_DARK)
			if y + 2 < low:
				image.set_pixel(x, y + 2, SHADOW)
			if thin:
				var y2 := start + roundi(sag * 0.6 * 4.0 * t * (1.0 - t))
				if y2 < y - 1:
					image.set_pixel(x, y2, STEEL_DARK)


## A pedestal: a rusty head plate under the stringer, a steel post lit on the
## left, a rusty foot plate on the base.
static func _draw_post(image: Image, x: int, top: int, bottom: int) -> void:
	var width := image.get_width()
	_row(image, x - 3, x + 3, top, RUST, width)
	_row(image, x - 3, x + 3, top + 1, RUST_DARK, width)
	for y in range(top + 2, bottom - 2):
		_put(image, x - 1, y, TILE_SHADE, width)
		_put(image, x, y, STEEL, width)
		_put(image, x + 1, y, STEEL_DARK, width)
	_row(image, x - 4, x + 4, bottom - 2, RUST, width)
	_row(image, x - 4, x + 4, bottom - 1, RUST_DARK, width)
	_row(image, x - 4, x + 4, bottom, STEEL, width)
	_put(image, x - 4, bottom, TILE_SHADE, width)
	_put(image, x - 3, bottom, TILE_SHADE, width)


## The base plate: a lit top edge with rust under each foot, dark below.
static func _draw_base(image: Image, size: Vector2i, depth: int, posts: Array[int]) -> void:
	var top := size.y - depth
	image.fill_rect(Rect2i(0, top, size.x, 1), STEEL)
	image.fill_rect(Rect2i(0, top + 1, size.x, depth - 1), STEEL_DARK)
	image.fill_rect(Rect2i(0, size.y - 1, size.x, 1), SHADOW)
	for x in posts:
		_row(image, x - 2, x + 1, top, RUST, size.x)
		_put(image, x - 1, top + 1, RUST_DARK, size.x)


static func _row(image: Image, from: int, to: int, y: int, color: Color, width: int) -> void:
	for x in range(from, to + 1):
		_put(image, x, y, color, width)


static func _put(image: Image, x: int, y: int, color: Color, width: int) -> void:
	if x >= 0 and x < width:
		image.set_pixel(x, y, color)

class_name CartArt
extends RefCounted
## Draws a moving platform pixel by pixel (see docs/ART.md, Environment): a
## small motorized rail cart seen from the side, exactly the size of the
## platform. A steel deck with a diamond tread on top, its top row the
## brightest thing (where the worker stands); under it a riveted steel body
## one step darker, a bumper at each end, a motor grille between two wheels
## that roll along the rail under them. Lit from the top left, no outline.
## Coordinates are local to the platform: its top-left corner is (0, 0).
##
## The wheels' hub mark is drawn apart (wheel_mark), so the cart's picture
## is built once and only the marks move as it rolls.

## Rows of the deck: the bright top, the tread, the lip.
const DECK := 5
## How far the body stands in from each end; the bumpers fill the gap.
const BODY_INSET := 3
## Wheel diameter, px.
const WHEEL := 10
## How far a wheel's edge is from the body's end.
const WHEEL_INSET := 1
## About how wide one body panel is, px.
const PANEL := 20
## The wheel, a pixel per letter: t the dark tire, r the steel rim (lit
## top left), g the groove, h the hub, c its cap.
const WHEEL_PIXELS: Array[String] = [
	"..tttttt..",
	".trrrrrrt.",
	"trrggggrrt",
	"trghhhhgrt",
	"trghcchgrt",
	"trghcchgrt",
	"trghhhhgrt",
	"trrggggrrt",
	".trrrrrrt.",
	"..tttttt..",
]
## Where the hub mark sits in the wheel for each quarter turn, clockwise
## from the top: a lit pixel in the groove.
const WHEEL_MARKS: Array[Vector2i] = [Vector2i(4, 2), Vector2i(7, 4), Vector2i(5, 7), Vector2i(2, 5)]
## A quarter turn of a wheel, px rolled: the mark steps once every this far.
const QUARTER_TURN := 8.0

const TOP := Color("c0cbdc")
const LIGHT := Color("8b9bb4")
const STEEL := Color("5a6988")
const STEEL_DARK := Color("3a4466")
const SHADOW := Color("262b44")
const DARK := Color("181425")
const RUST := Color("733e39")
const RUST_DARK := Color("3e2731")


## The cart's picture, without the wheels' hub marks.
static func render(size: Vector2i) -> Image:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var body_bottom := size.y - floori(WHEEL / 2.0) - 1
	_draw_body(image, size, body_bottom)
	_draw_bumpers(image, size)
	_draw_grille(image, size)
	for center in wheel_centers(size):
		_draw_wheel(image, center)
	_draw_deck(image, size)
	return image


## The wheels' centers (between pixels: a 10 px wheel's center is a pixel
## corner), left first.
static func wheel_centers(size: Vector2i) -> Array[Vector2]:
	var y := size.y - WHEEL / 2.0
	var left := BODY_INSET + WHEEL_INSET + WHEEL / 2.0
	return [Vector2(left, y), Vector2(size.x - left, y)]


## Where the hub mark of the wheel at `center` is, `rolled` px along the
## rail (positive to the right, so the wheels turn clockwise): one pixel
## stepping a quarter turn around the groove every QUARTER_TURN px.
static func wheel_mark(center: Vector2, rolled: float) -> Vector2i:
	var corner := Vector2i(center - Vector2.ONE * WHEEL / 2.0)
	return corner + WHEEL_MARKS[posmod(floori(rolled / QUARTER_TURN), WHEEL_MARKS.size())]


static func _draw_deck(image: Image, size: Vector2i) -> void:
	image.fill_rect(Rect2i(0, 0, size.x, 1), TOP)
	# Diamond tread: raised diamonds lit on top, shaded below.
	image.fill_rect(Rect2i(0, 1, size.x, DECK - 2), LIGHT)
	for x in size.x:
		var phase := posmod(x, 4)
		if phase == 1:
			image.set_pixel(x, 1, TOP)
			image.set_pixel(x, 2, STEEL)
		elif phase == 3:
			image.set_pixel(x, 2, TOP)
			image.set_pixel(x, 3, STEEL)
	# The lip, lit on the left end, in shade on the right.
	image.fill_rect(Rect2i(0, DECK - 1, size.x, 1), STEEL)
	image.fill_rect(Rect2i(0, 0, 1, DECK), TOP)
	image.fill_rect(Rect2i(size.x - 1, 1, 1, DECK - 1), STEEL_DARK)


static func _draw_body(image: Image, size: Vector2i, bottom: int) -> void:
	var left := BODY_INSET
	var right := size.x - BODY_INSET - 1
	image.fill_rect(Rect2i(left, DECK, right - left + 1, bottom - DECK + 1), STEEL)
	# The deck's shadow, the lit left side, the shaded right side and bottom.
	image.fill_rect(Rect2i(left, DECK, right - left + 1, 1), SHADOW)
	image.fill_rect(Rect2i(left, DECK + 1, 1, bottom - DECK), LIGHT)
	image.fill_rect(Rect2i(right, DECK + 1, 1, bottom - DECK), STEEL_DARK)
	image.fill_rect(Rect2i(left, bottom, right - left + 1, 1), STEEL_DARK)
	# Panels about PANEL px wide, evenly spaced, a seam between each two.
	var width := right - left + 1
	var panels := maxi(1, roundi(width / float(PANEL)))
	for i in range(1, panels):
		var x := left + roundi(i * width / float(panels))
		image.fill_rect(Rect2i(x, DECK + 1, 1, bottom - DECK - 1), STEEL_DARK)
		image.set_pixel(x + 1, DECK + 1, LIGHT)
	for x in [left + 2, right - 2]:
		image.set_pixel(x, DECK + 2, STEEL_DARK)
	# Rust low in the corners.
	for corner in [[left + 1, 1], [right - 1, -1]]:
		var x: int = corner[0]
		var out: int = corner[1]
		image.set_pixel(x, bottom - 1, RUST)
		image.set_pixel(x, bottom - 2, RUST_DARK)
		image.set_pixel(x + out, bottom - 1, RUST_DARK)


static func _draw_bumpers(image: Image, size: Vector2i) -> void:
	var top := DECK + 3
	var height := 5
	for left in [true, false]:
		var x0 := 0 if left else size.x - BODY_INSET
		image.fill_rect(Rect2i(x0, top, BODY_INSET, height), STEEL)
		image.fill_rect(Rect2i(x0, top, BODY_INSET, 1), LIGHT)
		image.fill_rect(Rect2i(x0, top + height - 1, BODY_INSET, 1), STEEL_DARK)
		# The buffer face, lit on the left bumper, in shade on the right.
		var face := 0 if left else size.x - 1
		image.fill_rect(Rect2i(face, top, 1, height), LIGHT if left else STEEL_DARK)


## The motor housing between the wheels, where there is room for one.
static func _draw_grille(image: Image, size: Vector2i) -> void:
	var centers := wheel_centers(size)
	var gap := int(centers[1].x - centers[0].x) - WHEEL
	var width := mini(12, gap - 2)
	if width < 6:
		return
	var x0 := floori((size.x - width) / 2.0)
	var y0 := DECK + 4
	var height := size.y - 2 - y0
	image.fill_rect(Rect2i(x0, y0, width, height), STEEL)
	image.fill_rect(Rect2i(x0, y0, width, 1), LIGHT)
	image.fill_rect(Rect2i(x0, y0 + height - 1, width, 1), SHADOW)
	image.fill_rect(Rect2i(x0, y0, 1, height), LIGHT)
	image.fill_rect(Rect2i(x0 + width - 1, y0, 1, height), STEEL_DARK)
	var x := x0 + 2
	while x < x0 + width - 2:
		image.fill_rect(Rect2i(x, y0 + 2, 1, height - 4), DARK)
		x += 2


static func _draw_wheel(image: Image, center: Vector2) -> void:
	var corner := Vector2i(center - Vector2.ONE * WHEEL / 2.0)
	for y in WHEEL:
		for x in WHEEL:
			var key := WHEEL_PIXELS[y][x]
			var color: Color
			match key:
				"t":
					color = DARK
				"r":
					color = LIGHT if x + y < WHEEL - 1 else STEEL_DARK
				"g":
					color = SHADOW
				"h":
					color = STEEL
				"c":
					color = TOP
				_:
					continue
			image.set_pixel(corner.x + x, corner.y + y, color)

class_name PipeArt
extends RefCounted
## Draws a Cooling and Ventilation pipe platform pixel by pixel (see
## docs/ART.md, Environment): a horizontal steel pipe exactly the size of the
## platform, lit from the top left, that at both ends turns away from the
## viewer in a rounded elbow into a bolted plate on the wall behind it, so
## it is held up by the wall. The pipe itself is exactly the platform's
## hitbox; only the flat wall plates, drawn apart (plates()), show a few
## pixels around its ends. The shading comes from the pipe's round surface, so
## every length, thickness and elbow is lit the same way. Coordinates are
## local to the platform: its top-left corner is (0, 0).

## Width of a flange ring along the pipe.
const FLANGE := 6
## The light, from the top left and in front: x right, y down, z to the viewer.
const LIGHT := Vector3(-0.45, -1.0, 0.75)

## How long the elbow into the wall is at each end, as a share of the pipe's
## thickness, and its limits in px.
const BEND_SHARE := 0.3
const BEND_MIN := 6
const BEND_MAX := 14
## How much of the elbow's length rounds off at the pipe's top and bottom
## edge, where the bend leaves the hitbox's corners: kept small so the top
## edge, where the worker stands, runs nearly to the end.
const BEND_ROUNDING := 0.5
## The turn of each welded segment of an elbow, in radians.
const BEND_SEGMENT := PI / 6.0
## How far each wall plate's rim shows past the pipe, in px.
const PLATE_RIM := 4
## The bolts around a wall plate's rim: one every this many radians.
const PLATE_BOLT_STEP := PI / 4.0

## The steel ramp, dark to light (platform colors in docs/ART.md: body,
## shadow, top edge).
const STEEL: Array[Color] = [Color("262b44"), Color("3a4466"), Color("5a6988"),
		Color("8b9bb4"), Color("c0cbdc")]
## Where the brightness of the surface moves up one color of the ramp.
const STEEL_STEPS: Array[float] = [0.05, 0.38, 0.66, 0.86]
## The gap between two flanged parts.
const SEAM := Color("181425")

## The sight window: glass this wide between two flanges, on platforms wide
## enough to hold it with room for plain pipe on both sides.
const WINDOW_WIDTH := 24
const WINDOW_MARGIN := 12
## Coolant behind the glass (the reactor glow colors, docs/ART.md).
const COOLANT := Color("0099db")
const COOLANT_DEEP := Color("124e89")
const COOLANT_LIGHT := Color("2ce8f5")


## The glass of the sight window, or an empty rect on a pipe too short for one.
static func window_rect(size: Vector2i) -> Rect2i:
	var end := bend_length(size.y) + FLANGE
	if size.x < WINDOW_WIDTH + 2 * (end + WINDOW_MARGIN + FLANGE):
		return Rect2i()
	var rim := _rim(size.y)
	var x := floori((size.x - WINDOW_WIDTH) / 2.0)
	return Rect2i(x, rim + 1, WINDOW_WIDTH, size.y - 2 * rim - 2)


## How long the elbow into the wall is at each end of a pipe `d` px thick.
static func bend_length(d: int) -> int:
	return clampi(roundi(d * BEND_SHARE), BEND_MIN, BEND_MAX)


## The whole pipe as an image the platform's size.
static func render(size: Vector2i) -> Image:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var window := window_rect(size)
	for y in size.y:
		for x in size.x:
			var color := _pixel(Vector2i(x, y), size, window)
			if color.a > 0.0:
				image.set_pixel(x, y, color)
	return image


## The two wall plates the pipe's ends go into, as an image covering
## plates_rect(size): round bolted steel plates on the wall, centered on where
## each elbow goes in, their rim showing PLATE_RIM px around the pipe. Flat on
## the wall: drawn behind the pipe and the worker, they never collide.
static func plates(size: Vector2i) -> Image:
	var area := plates_rect(size)
	var image := Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	var r := size.y / 2.0
	var outer := r + PLATE_RIM
	var light := Vector2(LIGHT.x, LIGHT.y).normalized()
	for center_x: float in [r, size.x - r]:
		for y in area.size.y:
			for x in area.size.x:
				var offset := Vector2(x + area.position.x + 0.5 - center_x,
						y + area.position.y + 0.5 - r)
				var dist := offset.length()
				if dist > outer:
					continue
				var color := STEEL[2]
				if dist > outer - 1.0:
					color = SEAM
				elif dist > outer - 2.5:
					# The rim's bevel, lit at the top left.
					var facing := (offset / dist).dot(light)
					color = STEEL[3] if facing > 0.3 else (STEEL[1] if facing < -0.3 else STEEL[2])
				var angle := fposmod(atan2(offset.y, offset.x), PLATE_BOLT_STEP)
				if absf(dist - (outer - 1.5)) < 0.8 and absf(angle - PLATE_BOLT_STEP / 2.0) < 0.12:
					color = STEEL[0]
				image.set_pixel(x, y, color)
	return image


## Where plates() draws, relative to the platform's top-left corner.
static func plates_rect(size: Vector2i) -> Rect2i:
	return Rect2i(Vector2i.ZERO, size).grow(PLATE_RIM)


static func _pixel(p: Vector2i, size: Vector2i, window: Rect2i) -> Color:
	var d := size.y
	var t := _across(p.y, 0, d)
	var bend := bend_length(d)
	# Work as if at the right end: mirror the left half onto it.
	var at_left := p.x < size.x / 2.0
	var from_end := p.x if at_left else size.x - 1 - p.x
	if from_end < bend:
		return _bend_pixel(bend - 1 - from_end, bend, t, at_left)
	if window.has_area():
		var color := _window_pixel(p, window)
		if color.a > 0.0:
			return color
	var along := _flange_along(p.x, size.x, bend, window)
	return _shade(Vector3(0, t, sqrt(maxf(0.0, 1.0 - t * t))), along, t)


## A pixel of an elbow `length` px long that turns the pipe away from the
## viewer into the wall: `x` px past where it leaves the straight pipe, `t`
## across the pipe. Seen from the front, the elbow's outer side rounds off
## toward the wall and its surface turns from facing the viewer to facing
## along the pipe. Transparent past its rounded end.
static func _bend_pixel(x: int, length: int, t: float, at_left: bool) -> Color:
	var round_t := sqrt(maxf(0.0, 1.0 - t * t))
	var reach := length * (1.0 - BEND_ROUNDING + BEND_ROUNDING * round_t)
	var along := (x + 0.5) / reach
	if along > 1.0:
		return Color.TRANSPARENT
	# Where the steel goes into the wall plate: the dark gap around it.
	if reach - (x + 0.5) < 1.0:
		return SEAM
	# How far round the bend this point is, from 0 (still facing the viewer)
	# to a quarter turn (facing along the pipe, into the wall's side). The
	# elbow is welded from straight segments, each lit as one piece, so the
	# bend shows as steps that crowd together toward the wall.
	var segment := floori(asin(along) / BEND_SEGMENT)
	var turn := (segment + 0.5) * BEND_SEGMENT
	var normal := Vector3(round_t * sin(turn), t, round_t * cos(turn))
	if at_left:
		normal.x = -normal.x
	var color := _shade(normal, -1, t)
	var level := STEEL.find(color)
	# A dark weld seam where this pixel starts a new segment.
	if x > 0 and segment > floori(asin(minf((x - 0.5) / reach, 1.0)) / BEND_SEGMENT):
		return STEEL[maxi(level - 2, 0)]
	# The last segment, going into the wall, is in the wall's shade.
	if turn > PI / 2.0 - BEND_SEGMENT:
		return STEEL[maxi(level - 1, 0)]
	return color


## Where `x` falls on a flange of the straight pipe, as the column inside
## it (0 to FLANGE - 1), or -1 off every flange. The end flanges sit where
## the elbows join the straight pipe.
static func _flange_along(x: int, length: int, bend: int, window: Rect2i) -> int:
	if x >= bend and x < bend + FLANGE:
		return x - bend
	if x < length - bend and x >= length - bend - FLANGE:
		return length - bend - 1 - x
	if window.has_area():
		if x >= window.position.x - FLANGE and x < window.position.x:
			return x - (window.position.x - FLANGE)
		if x >= window.end.x and x < window.end.x + FLANGE:
			return window.end.x + FLANGE - 1 - x
	return -1


## The glass of the sight window and its frame lines, transparent elsewhere
## (the rim above and below it is pipe).
static func _window_pixel(p: Vector2i, window: Rect2i) -> Color:
	if p.x < window.position.x or p.x >= window.end.x:
		return Color.TRANSPARENT
	if p.y == window.position.y - 1 or p.y == window.end.y:
		return SEAM
	if p.y < window.position.y or p.y >= window.end.y:
		return Color.TRANSPARENT
	var depth := p.y - window.position.y
	if depth == 0:
		return COOLANT_LIGHT
	if p.y >= window.end.y - 2:
		return COOLANT_DEEP
	return COOLANT


## How far across the pipe `i` is, from -1 at `start` to 1 at `start + d`.
static func _across(i: int, start: int, d: int) -> float:
	return (i - start + 0.5) / d * 2.0 - 1.0


## How many rows of plain pipe stay above and below the sight window.
static func _rim(d: int) -> int:
	return maxi(3, roundi(d * 0.16))


## A steel pixel whose surface faces `normal`. `along` is the column inside
## a flange (or -1): a flange is a step brighter, with dark seams on both
## sides and a bolt. `t` is how far across the pipe it is.
static func _shade(normal: Vector3, along: int, t: float) -> Color:
	var level := 0
	var light := normal.dot(LIGHT.normalized())
	for step in STEEL_STEPS:
		if light >= step:
			level += 1
	if along >= 0:
		if along == 0 or along == FLANGE - 1:
			return STEEL[maxi(level - 2, 0)] if absf(t) < 0.9 else STEEL[level]
		level = mini(level + 1, STEEL.size() - 1)
		# Bolts across the ring, a third of the way in from each edge.
		if absi(2 * along - (FLANGE - 1)) <= 1 and absf(absf(t) - 0.55) < 0.08:
			return STEEL[maxi(level - 3, 0)]
	return STEEL[level]

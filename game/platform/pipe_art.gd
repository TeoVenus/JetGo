class_name PipeArt
extends RefCounted
## Draws a Cooling and Ventilation pipe platform pixel by pixel (see
## docs/ART.md, Environment): a horizontal steel pipe as thick as the
## platform, lit from the top left, that at each end either stops at a blind
## flange or bends up or down in an elbow into a dimmer pipe running into the
## wall. The shading comes from the pipe's round surface, so every length,
## thickness and elbow is lit the same way. Coordinates are local to the
## platform: its top-left corner is (0, 0), the elbows reach past its ends.

## What a pipe does at one end of the platform: stops at a blind flange,
## bends up or down into a run, or runs straight on to the screen wall (the
## run's length then reaches the wall).
enum End { CAP, UP, DOWN, WALL }

## The radius inside an elbow's bend.
const INNER_RADIUS := 6
## Width of a flange ring along the pipe.
const FLANGE := 6
## The light, from the top left and in front: x right, y down, z to the viewer.
const LIGHT := Vector3(-0.45, -1.0, 0.75)

## The steel ramp of the platform pipe and its elbows, dark to light
## (platform colors in docs/ART.md: body, shadow, top edge).
const STEEL: Array[Color] = [Color("262b44"), Color("3a4466"), Color("5a6988"),
		Color("8b9bb4"), Color("c0cbdc")]
## The dimmer runs into the wall, background values only so they never read
## as a place to stand.
const DIM: Array[Color] = [Color("262b44"), Color("3a4466"), Color("5a6988")]
## Where the brightness of the surface moves up one color of a ramp.
const STEEL_STEPS: Array[float] = [0.05, 0.38, 0.66, 0.86]
const DIM_STEPS: Array[float] = [0.25, 0.55]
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


## Everything a pipe of `size` draws, relative to the platform's top-left
## corner: the straight pipe, its elbows and their runs.
static func bounds(size: Vector2i, left: End, right: End, left_run: int, right_run: int) -> Rect2i:
	var rect := Rect2i(Vector2i.ZERO, size)
	for piece in pieces(size, left, right, left_run, right_run):
		rect = rect.merge(piece)
	return rect


## The boxes a pipe of `size` draws in, relative to the platform's top-left
## corner: first the straight pipe (the platform), then each elbow's box and
## its run.
static func pieces(size: Vector2i, left: End, right: End, left_run: int,
		right_run: int) -> Array[Rect2i]:
	var boxes: Array[Rect2i] = [Rect2i(Vector2i.ZERO, size)]
	var reach := INNER_RADIUS + size.y
	for at_left: bool in [true, false]:
		var end := left if at_left else right
		if end == End.CAP:
			continue
		var run := left_run if at_left else right_run
		if end == End.WALL:
			boxes.append(Rect2i(-run if at_left else size.x, 0, run, size.y))
			continue
		var x := -reach if at_left else size.x
		# The elbow's box, from the pipe to where the run starts.
		var y := 0 if end == End.DOWN else -INNER_RADIUS
		boxes.append(Rect2i(x, y, reach, size.y + INNER_RADIUS))
		boxes.append(_run_rect(size, at_left, end, run))
	return boxes


## The glass of the sight window, or an empty rect on a pipe too short for one.
static func window_rect(size: Vector2i) -> Rect2i:
	if size.x < WINDOW_WIDTH + 2 * (FLANGE + WINDOW_MARGIN + FLANGE):
		return Rect2i()
	var rim := _rim(size.y)
	var x := floori((size.x - WINDOW_WIDTH) / 2.0)
	return Rect2i(x, rim + 1, WINDOW_WIDTH, size.y - 2 * rim - 2)


## The whole pipe as an image covering `bounds()`.
static func render(size: Vector2i, left: End, right: End, left_run: int, right_run: int) -> Image:
	var area := bounds(size, left, right, left_run, right_run)
	var image := Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	for y in area.size.y:
		for x in area.size.x:
			var color := _pixel(Vector2i(x, y) + area.position, size, left, right, left_run, right_run)
			if color.a > 0.0:
				image.set_pixel(x, y, color)
	return image


static func _pixel(p: Vector2i, size: Vector2i, left: End, right: End,
		left_run: int, right_run: int) -> Color:
	var d := size.y
	# The straight pipe: the platform itself.
	if p.x >= 0 and p.x < size.x and p.y >= 0 and p.y < d:
		var t := _across(p.y, 0, d)
		var window := window_rect(size)
		if window.has_area():
			var color := _window_pixel(p, window)
			if color.a > 0.0:
				return color
		var along := _flange_along(p.x, size.x, window)
		return _steel(Vector2(0, t), along, t)
	for at_left: bool in [true, false]:
		var end := left if at_left else right
		if end == End.CAP:
			continue
		var run := left_run if at_left else right_run
		var color := _elbow_pixel(p, size, at_left, end, run)
		if color.a > 0.0:
			return color
	return Color.TRANSPARENT


## Where `p` falls on a flange of the straight pipe, as the column inside
## it (0 to FLANGE - 1), or -1 off every flange.
static func _flange_along(x: int, length: int, window: Rect2i) -> int:
	if x < FLANGE:
		return x
	if x >= length - FLANGE:
		return length - 1 - x
	if window.has_area():
		if x >= window.position.x - FLANGE and x < window.position.x:
			return x - (window.position.x - FLANGE)
		if x >= window.end.x and x < window.end.x + FLANGE:
			return window.end.x + FLANGE - 1 - x
	return -1


## A pixel of an elbow or its run at one end, transparent outside them.
static func _elbow_pixel(p: Vector2i, size: Vector2i, at_left: bool, end: End, run: int) -> Color:
	var d := size.y
	var radius := INNER_RADIUS + d
	# Work as if at the right end: mirror a left end onto it.
	var x := p.x - size.x if not at_left else -1 - p.x
	if end == End.WALL:
		if x < 0 or x >= run or p.y < 0 or p.y >= d:
			return Color.TRANSPARENT
		return _dim(Vector2(0, _across(p.y, 0, d)), -1, 0.0)
	var down := end == End.DOWN
	# The bend's center, below the pipe for a bend down, above it for up.
	var center := Vector2(0, d + INNER_RADIUS) if down else Vector2(0, -INNER_RADIUS)
	var point := Vector2(x + 0.5, p.y + 0.5)
	var past_bend := point.y > center.y if down else point.y < center.y
	if x >= 0 and not past_bend:
		var offset := point - center
		var dist := offset.length()
		if dist >= INNER_RADIUS and dist < radius:
			# Outward from the bend is the pipe's top for a bend down and its
			# bottom for a bend up, as on the straight pipe either side.
			var t := (dist - INNER_RADIUS) / d * 2.0 - 1.0
			var bend_normal := offset / dist * t
			if at_left:
				bend_normal.x = -bend_normal.x
			return _steel(bend_normal, -1, t)
		return Color.TRANSPARENT
	# The run, straight up or down from the bend into the wall.
	if x < INNER_RADIUS or x >= radius:
		return Color.TRANSPARENT
	var into := (point.y - center.y) if down else (center.y - point.y)
	if into < 0.0 or into >= run:
		return Color.TRANSPARENT
	var s := _across(x - INNER_RADIUS, 0, d)
	var normal := Vector2(-s if at_left else s, 0)
	var step := int(into)
	# A bright flange where the elbow meets the run, a dim one at the wall.
	if step < FLANGE:
		return _steel(normal, step, s)
	var to_wall := run - 1 - step
	return _dim(normal, to_wall if to_wall < FLANGE else -1, s)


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


## A steel pixel. `along` is the column inside a flange (or -1): a flange
## is a step brighter, with dark seams on both sides and a bolt.
static func _steel(normal: Vector2, along: int, t: float) -> Color:
	return _shade(normal, along, t, STEEL, STEEL_STEPS)


static func _dim(normal: Vector2, along: int, t: float) -> Color:
	return _shade(normal, along, t, DIM, DIM_STEPS)


static func _shade(normal: Vector2, along: int, t: float, ramp: Array[Color],
		steps: Array[float]) -> Color:
	var level := 0
	var light := _brightness(normal)
	for step in steps:
		if light >= step:
			level += 1
	if along >= 0:
		if along == 0 or along == FLANGE - 1:
			return ramp[maxi(level - 2, 0)] if absf(t) < 0.9 else ramp[level]
		level = mini(level + 1, ramp.size() - 1)
		# Bolts across the ring, a third of the way in from each edge.
		if absi(2 * along - (FLANGE - 1)) <= 1 and absf(absf(t) - 0.55) < 0.08:
			return ramp[maxi(level - 3, 0)]
	return ramp[level]


## How much light reaches the round surface whose outward direction across
## the pipe is `normal` (length 0 at the middle, 1 at the silhouette).
static func _brightness(normal: Vector2) -> float:
	var facing := sqrt(maxf(0.0, 1.0 - normal.length_squared()))
	return Vector3(normal.x, normal.y, facing).dot(LIGHT.normalized())


## The run's own rectangle past its elbow, for `bounds()`.
static func _run_rect(size: Vector2i, at_left: bool, end: End, run: int) -> Rect2i:
	var d := size.y
	var x := -INNER_RADIUS - d if at_left else size.x + INNER_RADIUS
	var y := d + INNER_RADIUS if end == End.DOWN else -INNER_RADIUS - run
	return Rect2i(x, y, d, run)

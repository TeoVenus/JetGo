extends Node2D
## The aim arrow: a dotted arrow from the worker toward the cursor, at the
## exact aimed angle. Presentation only (see CLAUDE.md, Architecture): it
## reads the player's public state and never changes gameplay.
##
## Drawn pixel by pixel on the whole-pixel grid, never a rotated image, so it
## stays crisp at every whole degree: the shaft is three 2x2 dots, the head is
## the PixelLab arrowhead design (art_source/player/aim_arrow.md) rasterized
## at the angle: steel fill, the side facing the top-left light lighter, a
## white tip pixel and a 1 px outline. While charging, the dots light up from
## the worker outward with the power, yellow to orange, and the head lights at
## full charge. In the over-charge warning the whole arrow flashes red.

## Distances from the body's center, in pixels, of the shaft dots and the
## center of the head.
const DOT_RADII: Array[float] = [24.0, 30.0, 36.0]
const HEAD_RADIUS := 46.0
## Arrowhead size: length along the aim and half its width at the back.
const HEAD_LENGTH := 10.0
const HEAD_HALF_WIDTH := 3.5

const COLOR_OUTLINE := Color("181425")
const COLOR_STEEL := Color("c0cbdc")
const COLOR_STEEL_SHADE := Color("8b9bb4")
const COLOR_TIP := Color("ffffff")
## Lit by the charge, low to high power: (color, shade) pairs.
const LIT_LOW: Array[Color] = [Color("fee761"), Color("feae34")]
const LIT_MID: Array[Color] = [Color("feae34"), Color("f77622")]
const LIT_HIGH: Array[Color] = [Color("f77622"), Color("be4a2f")]
## The over-charge warning flash (hazard colors).
const COLOR_WARNING := Color("e43b44")
const COLOR_WARNING_FLASH := Color("ff0044")

## Pixels of the arrow per aimed angle (whole degrees), worked out once:
## {Vector2i: kind} with kind one of the PIXEL_* values below.
const PIXEL_OUTLINE := 0
const PIXEL_LIGHT := 1
const PIXEL_SHADE := 2
const PIXEL_TIP := 3
const PIXEL_DOT := 4

var _shapes := {}
var _warning_seconds := 0.0

@onready var _player := get_parent() as Player


func _process(delta: float) -> void:
	var warning := _player.overcharge_warning_ratio() if _player.state == Player.State.CHARGING else 0.0
	_warning_seconds = _warning_seconds + delta if warning > 0.0 else 0.0
	queue_redraw()


func _draw() -> void:
	if _player.state != Player.State.IDLE and _player.state != Player.State.CHARGING:
		return
	var angle := roundi(_player.aim_angle_deg)
	if not _shapes.has(angle):
		_shapes[angle] = _rasterize(_player.launch_direction())
	var shape: Dictionary = _shapes[angle]
	var charging := _player.state == Player.State.CHARGING
	var power := _player.power_ratio() if charging else 0.0
	var lit := _lit_colors(power)
	var head_lit := charging and _player.charge_ratio() >= 1.0
	var warning := _player.overcharge_warning_ratio() if charging else 0.0
	var flash_on := false
	if warning > 0.0:
		var blink := lerpf(Player.WARNING_BLINK_START, Player.WARNING_BLINK_END, warning)
		flash_on = fmod(_warning_seconds * blink, 1.0) < 0.5
	for pixel: Vector2i in shape:
		var kind: int = shape[pixel]
		var color: Color
		if kind == PIXEL_OUTLINE:
			color = COLOR_OUTLINE
		elif warning > 0.0:
			color = COLOR_WARNING_FLASH if flash_on else COLOR_WARNING
		elif kind == PIXEL_DOT:
			color = lit[0] if charging and power > _dot_index(pixel) / float(DOT_RADII.size()) else COLOR_STEEL
		elif kind == PIXEL_TIP:
			color = COLOR_TIP
		elif head_lit:
			color = lit[0] if kind == PIXEL_LIGHT else lit[1]
		else:
			color = COLOR_STEEL if kind == PIXEL_LIGHT else COLOR_STEEL_SHADE
		draw_rect(Rect2(pixel, Vector2.ONE), color)


static func _lit_colors(power: float) -> Array[Color]:
	if power < 0.4:
		return LIT_LOW
	if power < 0.8:
		return LIT_MID
	return LIT_HIGH


## Which shaft dot (0 nearest the worker) a dot pixel belongs to.
static func _dot_index(pixel: Vector2i) -> int:
	var distance := (Vector2(pixel) + Vector2(0.5, 0.5)).length()
	var nearest := 0
	for i in DOT_RADII.size():
		if absf(distance - DOT_RADII[i]) < absf(distance - DOT_RADII[nearest]):
			nearest = i
	return nearest


## The arrow's pixels for the aim `direction`, in this node's space (the
## body's center on a pixel corner, as the worker stands on whole pixels).
static func _rasterize(direction: Vector2) -> Dictionary:
	var shape := {}
	# Across the arrow, toward the top-left light.
	var across := Vector2(-direction.y, direction.x)
	if across.x + across.y > 0.0:
		across = -across
	var center := direction * HEAD_RADIUS
	var reach := ceili(HEAD_LENGTH)
	var tip := Vector2i.ZERO
	var tip_along := -INF
	for y in range(floori(center.y) - reach, floori(center.y) + reach + 1):
		for x in range(floori(center.x) - reach, floori(center.x) + reach + 1):
			var offset := Vector2(x + 0.5, y + 0.5) - center
			var along := offset.dot(direction) + HEAD_LENGTH / 2.0
			var side := offset.dot(across)
			if along < 0.0 or along > HEAD_LENGTH:
				continue
			if absf(side) > HEAD_HALF_WIDTH * (1.0 - along / HEAD_LENGTH) + 0.000001:
				continue
			shape[Vector2i(x, y)] = PIXEL_LIGHT if side >= 0.0 else PIXEL_SHADE
			if along > tip_along:
				tip_along = along
				tip = Vector2i(x, y)
	if not shape.is_empty():
		shape[tip] = PIXEL_TIP
	for radius in DOT_RADII:
		var corner := Vector2i((direction * radius - Vector2(0.5, 0.5)).floor())
		for dot in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			shape[corner + dot] = PIXEL_DOT
	var outline := {}
	for pixel: Vector2i in shape:
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not shape.has(pixel + step):
				outline[pixel + step] = PIXEL_OUTLINE
	shape.merge(outline)
	return shape

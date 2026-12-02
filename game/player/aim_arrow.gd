extends Node2D
## The aim arrow: a dotted arrow from the worker toward the cursor, at the
## exact aimed angle, shown while standing and charging. Presentation only
## (see CLAUDE.md, Architecture): it reads the player's public state and never
## changes gameplay. Always steel: the charge bar shows the power and the
## warning.
##
## Drawn pixel by pixel on the whole-pixel grid, never a rotated image, so it
## stays crisp at every whole degree: the shaft is three 2x2 dots, the head is
## the PixelLab arrowhead design (art_source/player/aim_arrow.md) rasterized
## at the angle: steel fill, the side facing the top-left light lighter, a
## white tip pixel and a 1 px outline.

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

## Kinds of arrow pixel, and their colors.
const PIXEL_OUTLINE := 0
const PIXEL_LIGHT := 1
const PIXEL_SHADE := 2
const PIXEL_TIP := 3
const PIXEL_DOT := 4
const COLORS: Array[Color] = [COLOR_OUTLINE, COLOR_STEEL, COLOR_STEEL_SHADE, COLOR_TIP, COLOR_STEEL]

## Pixels of the arrow per aimed angle (whole degrees), worked out once:
## {Vector2i: kind}.
var _shapes := {}

@onready var _player := get_parent() as Player


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _player.state != Player.State.IDLE and _player.state != Player.State.CHARGING:
		return
	var angle := roundi(_player.aim_angle_deg)
	if not _shapes.has(angle):
		_shapes[angle] = _rasterize(_player.launch_direction())
	var shape: Dictionary = _shapes[angle]
	for pixel: Vector2i in shape:
		draw_rect(Rect2(pixel, Vector2.ONE), COLORS[shape[pixel]])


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

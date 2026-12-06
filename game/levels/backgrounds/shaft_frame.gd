@tool
class_name ShaftFrame
extends Node2D
## Greybox of the Reactor Core mid layer (see docs/ART.md, Background): the
## shaft's steel frame, a few vertical I-beam columns between the back wall
## and the platforms. Its parent Parallax2D scrolls it slower than the
## platforms and faster than the wall, which is where the depth comes from.
## Dark silhouettes, darker than the wall so they read as nearer, and only
## vertical shapes, so nothing in it reads as a place to stand. Presentation
## only: it never collides.
##
## Draws `height` pixels of columns from y 0; the parent repeats them.

## Left edge of each column, in screen pixels.
@export var columns: PackedInt32Array = [56, 568]:
	set(value):
		columns = value
		queue_redraw()
## Width of a column (the I-beam's flanges, seen face on).
@export var width := 16:
	set(value):
		width = value
		queue_redraw()
## Height drawn, the parent's repeat size.
@export var height := 256:
	set(value):
		height = value
		queue_redraw()
## Distance between bolted splice plates along a column.
@export var plate_gap := 128:
	set(value):
		plate_gap = value
		queue_redraw()

const COLOR_BEAM := Color("181425")
const COLOR_LINE := Color("262b44")
const COLOR_EDGE := Color("3a4466")
## Splice plate: how far it sticks out each side and how tall it is.
const PLATE_OVERHANG := 2
const PLATE_HEIGHT := 20


func _draw() -> void:
	for x in columns:
		_draw_column(x)


func _draw_column(x: int) -> void:
	# A dark beam lit from the left, its flanges marked by thin lines.
	draw_rect(Rect2(x, 0, width, height), COLOR_BEAM)
	draw_rect(Rect2(x, 0, 1, height), COLOR_EDGE)
	draw_rect(Rect2(x + 3, 0, 1, height), COLOR_LINE)
	draw_rect(Rect2(x + width - 4, 0, 1, height), COLOR_LINE)
	# Bolted splice plates, so the beam reads as steel, not as a pipe.
	var y := plate_gap * 0.5
	while y < height:
		var plate := Rect2(x - PLATE_OVERHANG, y, width + PLATE_OVERHANG * 2, PLATE_HEIGHT)
		draw_rect(plate, COLOR_BEAM)
		draw_rect(Rect2(plate.position, Vector2(plate.size.x, 1)), COLOR_EDGE)
		draw_rect(Rect2(plate.position, Vector2(1, plate.size.y)), COLOR_EDGE)
		draw_rect(Rect2(plate.position.x, plate.end.y - 1, plate.size.x, 1), COLOR_LINE)
		for bolt_x in [plate.position.x + 3, plate.end.x - 4]:
			for bolt_y in [plate.position.y + 4, plate.end.y - 5]:
				draw_rect(Rect2(bolt_x, bolt_y, 1, 1), COLOR_EDGE)
		y += plate_gap

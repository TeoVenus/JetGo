@tool
class_name Yard
extends Node2D
## The plant yard outside the dock door on the last screen: the stage of the
## ending (docs/GDD.md, Ending). Landing on the dock floor ends the climb: the
## worker walks out to `Stand`, and as he passes `Door` the camera pans to
## `View`, a whole screen of the yard with the door at its left edge
## (main.gd). Its origin is the dock floor's right end, at its top: the yard's
## ground runs on from there at the same height, drawn here pixel by pixel
## (a placeholder until its art is made: docs/ART.md). Presentation only:
## nothing here collides.

## Height of the asphalt under its top, px: down to the bottom of `View`;
## below it the ground goes on dark (EARTH_HEIGHT more), so the pan from the
## shaft never shows past it.
const GROUND_HEIGHT := 48
const EARTH_HEIGHT := 176
## docs/ART.md, Color roles: background values, so it never reads as a
## platform; the top edge a step lighter, where he walks.
const TOP := Color("5a6988")
const ASPHALT := Color("3a4466")
const ASPHALT_DARK := Color("262b44")
const CRACK := Color("181425")

## How far the ground runs right from the origin, px.
@export var ground_width := 432.0:
	set(value):
		ground_width = value
		queue_redraw()


## The screen the camera shows in the ending, in the world.
func view() -> Rect2:
	var frame := $View as ReferenceRect
	return Rect2(frame.global_position, frame.size)


## Where the worker stops in the yard: x of his feet.
func stand_x() -> float:
	return ($Stand as Marker2D).global_position.x


## The door's outer face: the camera pans to the yard as he passes it.
func door_x() -> float:
	return ($Door as Marker2D).global_position.x


func _draw() -> void:
	var width := int(ground_width)
	draw_rect(Rect2(0, GROUND_HEIGHT, width, EARTH_HEIGHT), CRACK)
	draw_rect(Rect2(0, 0, width, GROUND_HEIGHT), ASPHALT_DARK)
	draw_rect(Rect2(0, 0, width, 1), TOP)
	draw_rect(Rect2(0, 1, width, 3), ASPHALT)
	# Grit: the same speckles every time (a fixed seed), thinning out going down.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in floori(width * GROUND_HEIGHT / 24.0):
		var y := rng.randi_range(4, GROUND_HEIGHT - 1)
		if rng.randi_range(4, GROUND_HEIGHT) < y:
			continue
		draw_rect(Rect2(rng.randi_range(0, width - 1), y, 1, 1), ASPHALT)
	# A few cracks, wandering down from the top edge.
	for start in range(40, width, 112):
		var x := start + rng.randi_range(-16, 16)
		for y in range(1, rng.randi_range(10, 24)):
			x += rng.randi_range(-1, 1)
			draw_rect(Rect2(x, y, 1, 1), CRACK)

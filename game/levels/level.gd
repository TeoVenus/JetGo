class_name Level
extends Node2D
## One single-screen level. Holds the level's gauge value (the thrust
## multiplier), its start point and its exit platform (the Platform child
## with `exit` set); the rules node reads them and configures
## the player. The launch angle is the player's own aim, not level data.

## Emitted when the gauge values change while running (e.g. from the tuning panel).
signal gauge_changed

## Size of one level screen, matching the base resolution.
const SIZE := Vector2(640, 360)
## Width of the electrified wall on each side of the screen.
const WALL_WIDTH := 16.0
## Group holding only the current level (the rules node keeps it up to date),
## used by debug tools to find it.
const GROUP := &"level"

## Thrust multiplier the glitched gauge shows for this level (always honest).
@export_range(0.1, 5.0, 0.1, "prefix:x") var thrust_multiplier := 1.0:
	set(value):
		thrust_multiplier = value
		gauge_changed.emit()

## Where the player's feet start, on the start platform's top edge.
@onready var start: Marker2D = $Start


## The platform that clears the level when landed on.
func exit_platform() -> Platform:
	for child in get_children():
		if child is Platform and child.exit:
			return child
	push_error("Level %s has no exit platform" % name)
	return null


## The level's screen area in global coordinates.
func bounds() -> Rect2:
	return Rect2(global_position, SIZE)

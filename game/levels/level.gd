class_name Level
extends Node2D
## One single-screen level. Holds the level's gauge value (the thrust
## multiplier) and its start point; the rules node reads them and configures
## the player. The launch angle is the player's own aim, not level data.

## Emitted when the gauge values change while running (e.g. from the tuning panel).
signal gauge_changed

## Size of one level screen, matching the base resolution.
const SIZE := Vector2(320, 180)
## Group of the active level(s), used by debug tools to find them.
const GROUP := &"level"

## Thrust multiplier the glitched gauge shows for this level (always honest).
@export_range(0.1, 5.0, 0.1, "prefix:x") var thrust_multiplier := 1.0:
	set(value):
		thrust_multiplier = value
		gauge_changed.emit()

## Where the player's feet start, on the start platform's top edge.
@onready var start: Marker2D = $Start


func _ready() -> void:
	add_to_group(GROUP)


## The level's screen area in global coordinates.
func bounds() -> Rect2:
	return Rect2(global_position, SIZE)

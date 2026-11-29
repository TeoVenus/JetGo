class_name Level
extends Node2D
## One single-screen level. Holds the level's gauge values and its start
## point; the rules node reads them and configures the player.

## Size of one level screen, matching the base resolution.
const SIZE := Vector2(320, 180)

## Thrust multiplier the glitched gauge shows for this level (always honest).
@export_range(0.1, 5.0, 0.1) var thrust_multiplier := 1.0
## Launch angle in degrees above the horizontal. 90 is straight up; above 90 leans left.
@export_range(5.0, 175.0, 1.0) var launch_angle_deg := 60.0

## Where the player's feet start, on the start platform's top edge.
@onready var start: Marker2D = $Start


## The level's screen area in global coordinates.
func bounds() -> Rect2:
	return Rect2(global_position, SIZE)

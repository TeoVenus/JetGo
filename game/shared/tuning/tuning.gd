class_name Tuning
extends Resource
## All balance numbers in one place (see CLAUDE.md). Gameplay code reads the
## shared instance through Tuning.current(), so a live tuning panel can edit
## values at runtime and every reader sees the change on its next frame.
## Per-level values (thrust multiplier, launch angle) live on the level scenes.

const PATH := "res://shared/tuning/tuning.tres"

static var _current: Tuning

@export_group("Charge")
## Seconds of holding `jet` to go from empty to full charge.
@export_range(0.2, 5.0, 0.05, "suffix:s") var charge_time: float = 1.5
## Seconds past full during which the jetpack shows no warning yet.
## A release anywhere before explode_time still fires at full power.
@export_range(0.0, 2.0, 0.05, "suffix:s") var grace_time: float = 0.25
## Seconds past full after which the jetpack explodes (a fail).
@export_range(0.1, 5.0, 0.05, "suffix:s") var explode_time: float = 1.0

@export_group("Flight")
## Launch speed at full charge with a x1.0 level multiplier.
@export_range(10.0, 2000.0, 5.0, "suffix:px/s") var base_thrust: float = 340.0
## Downward acceleration during flight.
@export_range(10.0, 3000.0, 10.0, "suffix:px/s²") var gravity: float = 600.0


## The shared tuning instance every gameplay script reads.
static func current() -> Tuning:
	if _current == null:
		_current = load(PATH)
	return _current

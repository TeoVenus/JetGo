extends Node2D
## Temporary stand-in for the game rules node (its own roadmap item): wires
## the test level to the player and restarts the level after a fail.

## Pause after a fail before the level restarts (the fail animation slot).
const RESTART_DELAY := 0.6

@onready var _level: Level = $Level
@onready var _player: Player = $Player
@onready var _gauge: Label = $HUD/Gauge


func _ready() -> void:
	_player.failed.connect(_on_player_failed)
	_level.gauge_changed.connect(_apply_gauge)
	_start_level()


func _start_level() -> void:
	_apply_gauge()
	_player.reset(_level.start.global_position)


## Passes the level's gauge values to the player and the HUD.
func _apply_gauge() -> void:
	_player.configure(_level.thrust_multiplier, _level.launch_angle_deg, _level.bounds())
	_gauge.text = "THRUST x%.1f   ANGLE %d" % [_level.thrust_multiplier, roundi(_level.launch_angle_deg)]


func _on_player_failed(_kind: StringName) -> void:
	await get_tree().create_timer(RESTART_DELAY).timeout
	_start_level()

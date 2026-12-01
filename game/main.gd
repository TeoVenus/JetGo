extends Node2D
## The game rules node (see CLAUDE.md, Architecture): owns the current level,
## the attempt counter, fail and restart, level complete and the camera pan up
## to the next level. Levels stack upward, one screen each: level i sits at
## y = -i * Level.SIZE.y. Only the current level exists during play, so the
## player can never touch the next screen's platforms; the next one is added
## for the pan, and the cleared one is freed after it.

## The levels in play order, bottom to top.
@export var levels: Array[PackedScene] = []

var _index := 0
## Attempt at the current level, starting at 1, one more after every fail.
var _attempt := 1
var _level: Level

@onready var _player: Player = $Player
@onready var _camera: Camera2D = $Camera
@onready var _gauge: Label = $HUD/Gauge
@onready var _status: Label = $HUD/Status
@onready var _tuning := Tuning.current()


func _ready() -> void:
	_player.failed.connect(_on_player_failed)
	_player.landed.connect(_on_player_landed)
	_player.aim_changed.connect(_update_hud.unbind(1))
	_enter_level(0)
	_start_level()


## Makes level `index` the current one (spawning it) and frames it, without
## placing the player.
func _enter_level(index: int) -> void:
	if _level:
		_level.queue_free()
	_index = index
	_attempt = 1
	_level = _spawn_level(index)
	_camera.position = _level.position


func _spawn_level(index: int) -> Level:
	var level := levels[index].instantiate() as Level
	level.position = Vector2(0, -index * Level.SIZE.y)
	level.gauge_changed.connect(_apply_gauge)
	add_child(level)
	# Below the player in draw order.
	move_child(level, 0)
	return level


func _start_level() -> void:
	_apply_gauge()
	_player.reset(_level.start.global_position)


## Passes the level's gauge values to the player and the HUD.
func _apply_gauge() -> void:
	_player.configure(_level.thrust_multiplier, _level.bounds())
	_update_hud()


func _update_hud() -> void:
	_gauge.text = "THRUST x%.1f   ANGLE %d" % [_level.thrust_multiplier, roundi(_player.aim_angle_deg)]
	_status.text = "LEVEL %d   TRY %d" % [_index + 1, _attempt]


func _on_player_failed(_kind: StringName) -> void:
	_attempt += 1
	await get_tree().create_timer(_tuning.restart_delay).timeout
	_start_level()


func _on_player_landed(ground: Node) -> void:
	if ground != null and ground == _level.exit_platform():
		_complete_level()


func _complete_level() -> void:
	# Held still on the exit for a moment, so the player sees the landing
	# before the camera moves on.
	_player.wait()
	await get_tree().create_timer(_tuning.level_clear_delay, false, true).timeout
	if _index + 1 >= levels.size():
		# Past the last level: back to the first (greybox loop until there
		# is an end screen).
		_enter_level(0)
		_start_level()
		return
	var cleared := _level
	_level = _spawn_level(_index + 1)
	_index += 1
	_attempt = 1
	# The worker rides up with the camera to the next start.
	var feet := _level.start.global_position
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_camera, "position", _level.position, _tuning.level_pan_time)
	tween.tween_property(_player, "global_position",
			feet - Vector2(0, Player.SIZE.y / 2), _tuning.level_pan_time)
	await tween.finished
	cleared.queue_free()
	_start_level()

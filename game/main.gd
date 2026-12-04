extends Node2D
## The game rules node (see CLAUDE.md, Architecture): owns the current level,
## the attempt counter, fail and restart, level complete and the camera scroll
## up to the next level.
##
## Levels form one continuous climb. The first level brings its own start
## platform; every later level starts on the previous level's exit: it is
## placed so its Start marker sits on that exit's top. On a clear the camera
## scrolls up to the next level while the worker keeps standing. The next level
## is only added on the clear, so the player can never reach it early. The
## cleared level stays (solid, on screen) until the one after it is cleared.

## The levels in play order, bottom to top.
@export var levels: Array[PackedScene] = []

var _index := 0
## Attempt at the current level, starting at 1, one more after every fail.
var _attempt := 1
var _level: Level
## The cleared level below the current one, still on screen. Its exit is the
## current level's start platform.
var _previous: Level

@onready var _player: Player = $Player
@onready var _camera: Camera2D = $Camera
@onready var _gauge: ThrustGauge = $HUD/Gauge
@onready var _status: Label = $HUD/Status
@onready var _wall: SectionWall = $Background/Wall
@onready var _tuning := Tuning.current()


func _ready() -> void:
	_wall.lay_out(levels)
	_player.failed.connect(_on_player_failed)
	_player.landed.connect(_on_player_landed)
	_player.aim_changed.connect(_update_hud.unbind(1))
	_restart_climb()


## Starts the climb over from the first level, removing every level in play.
func _restart_climb() -> void:
	for level: Level in [_previous, _level]:
		if level:
			level.queue_free()
	_previous = null
	_index = 0
	_attempt = 1
	_set_current(_spawn_level(0, 0.0))
	_camera.position = _level.position
	_start_level()


## Adds level `index` with its screen's top at `top`.
func _spawn_level(index: int, top: float) -> Level:
	var level := levels[index].instantiate() as Level
	level.position = Vector2(0, top)
	level.gauge_changed.connect(_apply_gauge)
	add_child(level)
	# Below the player in draw order.
	move_child(level, 0)
	return level


## Makes `level` the one the rules and debug tools act on.
func _set_current(level: Level) -> void:
	if _level:
		_level.remove_from_group(Level.GROUP)
	_level = level
	_level.add_to_group(Level.GROUP)


## Places the worker on the current level's start, after a fail or at the
## beginning of the climb.
func _start_level() -> void:
	_apply_gauge()
	_player.reset(_level.start.global_position)


## Passes the level's gauge values to the player and the HUD.
func _apply_gauge() -> void:
	_player.configure(_level.thrust_multiplier, _level.bounds())
	_update_hud()


func _update_hud() -> void:
	_gauge.multiplier = _level.thrust_multiplier
	_gauge.angle_deg = roundi(_player.aim_angle_deg)
	_status.text = "LEVEL %d   TRY %d" % [_index + 1, _attempt]


func _on_player_failed(kind: StringName) -> void:
	_attempt += 1
	var delay := _tuning.restart_delay
	match kind:
		&"explode":
			delay = _tuning.explode_restart_delay
		&"wall":
			delay = _tuning.wall_restart_delay
		&"slam":
			delay = _tuning.slam_restart_delay
		&"slam_fence":
			delay = _tuning.slam_fence_restart_delay
	await get_tree().create_timer(delay).timeout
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
		_restart_climb()
		return
	var exit := _level.exit_platform()
	var next := levels[_index + 1].instantiate() as Level
	var start_y := (next.get_node("Start") as Node2D).position.y
	next.free()
	# The cleared exit is now just the next level's start platform.
	exit.exit = false
	# The next screen sits so its Start marker lands on this exit's top.
	var gone := _previous
	_previous = _level
	_index += 1
	_attempt = 1
	_set_current(_spawn_level(_index, exit.global_position.y - start_y))
	_warn_if_start_off_exit(exit)
	# The gauge shows the new level's number as its screen scrolls in.
	_apply_gauge()
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_camera, "position", _level.position, _tuning.level_pan_time)
	await tween.finished
	# Two levels down has scrolled out of view by now.
	if gone:
		gone.queue_free()
	# The worker never moved: they start the new level where they stand.
	_player.reset(_player.global_position + Vector2(0, Player.SIZE.y / 2))


## A level's Start marker must sit on the previous exit, or restarts would
## drop the worker into the air.
func _warn_if_start_off_exit(exit: Platform) -> void:
	var start := _level.start.global_position
	if start.x < exit.global_position.x or start.x > exit.global_position.x + exit.size.x \
			or not is_equal_approx(start.y, exit.global_position.y):
		push_warning("%s: Start %s is not on the previous exit %s" % [_level.name, start, exit.name])

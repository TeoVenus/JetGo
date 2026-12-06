extends Node2D
## The game rules node (see CLAUDE.md, Architecture): owns the climb, the
## screen whose gauge is in play, the view the worker stands in (the fall
## line), the attempt counter, fail and restart, and the end of the climb.
##
## The levels in `levels` are the screens of one climb, all in place from the
## start. The first brings its own start platform; every later screen is
## placed so its Start marker sits on the previous screen's exit, its
## checkpoint. The camera frames the worker after every landing
## (ClimbCamera), and the bottom of that view is the fall line of his next
## jump. The gauge is the screen's he stands in: landing on any platform of
## another screen, or on a checkpoint (which belongs to the screen above it),
## switches to that screen's gauge. A fail sends the worker back to the last
## checkpoint he landed on (one he skipped past does not count), or to the
## bottom of the climb before the first. Landing on the last screen's exit
## completes the climb.

## The screens in climb order, bottom to top.
@export var levels: Array[PackedScene] = []

## The screen whose gauge is in play and the rules act on.
var _screen := 0
## The view the worker stands in: its bottom edge is the fall line of his
## next jump.
var _view := Rect2(Vector2.ZERO, Level.SIZE)
## The screen whose Start a fail restarts on: the one above the last
## checkpoint landed on, 0 before the first.
var _checkpoint := 0
## Attempt at the climb, starting at 1, one more after every fail.
var _attempt := 1
## Every screen, in climb order.
var _screens: Array[Level] = []

@onready var _player: Player = $Player
@onready var _camera: ClimbCamera = $Camera
@onready var _gauge: ThrustGauge = $HUD/Gauge
@onready var _status: Label = $HUD/Status
@onready var _wall: SectionWall = $Background/Wall
@onready var _tuning := Tuning.current()


func _ready() -> void:
	_wall.lay_out(levels)
	_player.failed.connect(_on_player_failed)
	_player.landed.connect(_on_player_landed)
	_player.aim_changed.connect(_update_hud.unbind(1))
	_spawn_screens()
	_camera.target = _player
	_camera.lowest_top = _screens[0].position.y
	_camera.highest_top = _screens[-1].position.y
	_restart()


## Adds every screen, each on top of the one below it.
func _spawn_screens() -> void:
	for index in levels.size():
		var level := levels[index].instantiate() as Level
		if index > 0:
			var exit := _screens[index - 1].exit_platform()
			var start_y := (level.get_node("Start") as Node2D).position.y
			# The screen sits so its Start marker lands on the exit's top.
			level.position = Vector2(0, exit.global_position.y - start_y)
			_warn_if_start_off_exit(level, exit)
		level.gauge_changed.connect(_apply_gauge)
		add_child(level)
		# Below the player in draw order.
		move_child(level, index)
		_screens.append(level)


## Puts the worker back on the last checkpoint reached (the Start of the
## screen above it), or on the bottom of the climb before the first.
func _restart() -> void:
	var start := _screens[_checkpoint].start.global_position
	_show_screen(_checkpoint)
	_frame_standing(start.y, true)
	_apply_gauge()
	_player.reset(start)


## The worker stands with his feet at `feet_y`: frames him there, which also
## sets the fall line of his next jump.
func _frame_standing(feet_y: float, at_once := false) -> void:
	_view = ClimbCamera.view_for(feet_y, _camera.lowest_top, _camera.highest_top)
	_camera.frame(_view.position.y, at_once)


## Makes screen `index` the one the rules and debug tools act on.
func _show_screen(index: int) -> void:
	if _screens[_screen].is_in_group(Level.GROUP):
		_screens[_screen].remove_from_group(Level.GROUP)
	_screen = index
	_screens[_screen].add_to_group(Level.GROUP)


## Passes the screen's gauge values to the player, the HUD and the
## checkpoint posts.
func _apply_gauge() -> void:
	_player.configure(_screens[_screen].thrust_multiplier, _view)
	_update_hud()
	_update_posts()


## Each checkpoint's post shows the number of the screen it starts (none on
## the top of the climb) and is lit once it is the restart point or below it.
func _update_posts() -> void:
	for index in _screens.size():
		var post := _screens[index].exit_platform().checkpoint_post()
		post.multiplier = _screens[index + 1].thrust_multiplier 				if index + 1 < _screens.size() else NAN
		post.reached = index < _checkpoint


func _update_hud() -> void:
	var level := _screens[_screen]
	_gauge.multiplier = level.thrust_multiplier
	_gauge.angle_deg = roundi(_player.aim_angle_deg)
	_status.text = "SCREEN %d/%d   TRY %d" % [_screen + 1, _screens.size(), _attempt]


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
	_restart()


## Frames the worker where he landed, and moves the rules to the screen he
## now stands in: the screen of the platform, or the one above it for a
## checkpoint.
func _on_player_landed(ground: Node) -> void:
	_frame_standing(_player.global_position.y + Player.SIZE.y / 2.0)
	_apply_gauge()
	var level := ground.get_parent() as Level if ground != null else null
	var index := _screens.find(level)
	if index < 0:
		return
	if ground == level.exit_platform():
		index += 1
		_checkpoint = maxi(_checkpoint, mini(index, _screens.size() - 1))
		_update_posts()
		if index >= _screens.size():
			# The top of the climb is no restart point, but its post lights.
			(ground as Platform).checkpoint_post().reached = true
	if index != _screen:
		_move_to_screen(index)


## Holds the worker still a moment so the landing reads, then switches to
## screen `index`'s gauge, or past the last screen completes the climb.
func _move_to_screen(index: int) -> void:
	_player.wait()
	await get_tree().create_timer(_tuning.level_clear_delay, false, true).timeout
	if index >= _screens.size():
		# The top of the climb: back to the bottom (greybox loop until there
		# is an end screen).
		_attempt = 1
		_checkpoint = 0
		_restart()
		return
	_show_screen(index)
	_apply_gauge()
	# The worker never moved: he goes on from where he stands.
	_player.reset(_player.global_position + Vector2(0, Player.SIZE.y / 2))


## A screen's Start marker must sit on the previous exit, or the climb would
## have a gap.
func _warn_if_start_off_exit(level: Level, exit: Platform) -> void:
	var start := (level.get_node("Start") as Node2D).position + level.position
	if start.x < exit.global_position.x or start.x > exit.global_position.x + exit.size.x \
			or not is_equal_approx(start.y, exit.global_position.y):
		push_warning("%s: Start %s is not on the previous exit %s" % [level.name, start, exit.name])

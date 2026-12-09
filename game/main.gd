extends Node2D
## The game rules node (see CLAUDE.md, Architecture): owns the section being
## climbed, the screen whose gauge is in play, the view the worker stands in
## (the fall line), the attempt counter, fail and restart, and the move from
## one section to the next.
##
## Each section (`sections`, bottom of the factory first) is its own climb,
## built on its own: its levels are the screens of the climb, all in place
## from the start. The first brings its own start platform; every later
## screen is placed so its Start marker sits on the previous screen's exit.
## The camera frames the worker after every landing (ClimbCamera), and the
## bottom of that view is the fall line of his next jump. The gauge is the
## screen's he stands in: landing on any platform of another screen, or on a
## screen's exit (which belongs to the screen above it), switches to that
## screen's gauge. A screen's exit is a checkpoint unless the screen says
## otherwise (Level.checkpoint); then the screen above keeps its number, so
## the gauge changes only at checkpoints. A fail sends the worker back to the
## highest checkpoint at or below the screen he last stood in (one jumped past
## counts too: a skip saves time, never progress), or to the bottom of the
## section before the first. Landing on the last screen's exit
## walks him into the section's exit elevator, which rises out of view, then
## fades out and starts the next section at its bottom, where another cabin
## comes up and he walks out onto the start. The last section has no exit
## elevator: its top is the surface, and landing there ends the climb
## (climb_finished): he walks a few steps away from the shaft, the ending
## plays, then the climb starts over at the first section (until there is a
## title screen).

## A section was built and the worker is put in it: `index` 0 for the first.
signal section_entered(index: int)
## A new checkpoint became the restart point: its post lights up.
signal checkpoint_reached
## The worker landed on the section's top platform.
signal section_completed
## The worker reached the surface: the top of the last section. The ending
## plays (presentation listens to this).
signal climb_finished

const ELEVATOR_SCENE := preload("res://elevator/elevator.tscn")

## The sections in climb order, bottom of the factory first.
@export var sections: Array[Section] = []
## Debug builds only: the section the game starts in, 1 for the first. Set it
## in the inspector to test a later section without climbing the ones below;
## an exported game always starts at the first. Keep it at 1 in commits.
@export_range(1, 10) var start_section := 1
## Debug builds only: the screen of the start section the game starts on, 1
## for its bottom (later screens start on the checkpoint below them). Keep it
## at 1 in commits.
@export_range(1, 20) var start_screen := 1

## The section being climbed.
var _section := 0
## The screen whose gauge is in play and the rules act on.
var _screen := 0
## The view the worker stands in: its bottom edge is the fall line of his
## next jump.
var _view := Rect2(Vector2.ZERO, Level.SIZE)
## The screen whose Start a fail restarts on: the one above the last
## checkpoint landed on, 0 before the first.
var _checkpoint := 0
## Attempt at the section, starting at 1, one more after every fail.
var _attempt := 1
## Every screen of the section, in climb order.
var _screens: Array[Level] = []
## The exit elevator on the section's top platform.
var _elevator: Elevator = null

@onready var _player: Player = $Player
@onready var _camera: ClimbCamera = $Camera
@onready var _gauge: ThrustGauge = $HUD/Gauge
@onready var _status: Label = $HUD/Status
@onready var _fade: ColorRect = $HUD/Fade
@onready var _title: SectionTitle = $HUD/SectionTitle
@onready var _wall: SectionWall = $Background/Wall
@onready var _tuning := Tuning.current()


func _ready() -> void:
	_player.failed.connect(_on_player_failed)
	_player.landed.connect(_on_player_landed)
	_player.aim_changed.connect(_update_hud.unbind(1))
	_camera.target = _player
	section_entered.connect(_on_section_entered)
	if not OS.is_debug_build():
		enter_section(0)
		return
	enter_section(clampi(start_section - 1, 0, sections.size() - 1))
	var screen := clampi(start_screen - 1, 0, _screens.size() - 1)
	if screen > 0:
		_checkpoint = screen
		_update_posts()
		_restart()
	elif _section > 0:
		# As if he had just come up from the section below.
		_arrive_by_elevator()


## The section being climbed.
func current_section() -> Section:
	return sections[_section]


## Whether the section being climbed is the last: its top is the surface.
func on_last_section() -> bool:
	return _section == sections.size() - 1


## Builds section `index` in place of the one before and puts the worker on
## its bottom (also for tests and debug tools).
func enter_section(index: int) -> void:
	for level in _screens:
		remove_child(level)
		level.queue_free()
	_screens.clear()
	_section = index
	_screen = 0
	_checkpoint = 0
	_attempt = 1
	_gauge.visible = true
	_status.visible = true
	var section := current_section()
	_wall.tile_set = section.wall_tiles
	_wall.slab = section.floor_slab
	_wall.lay_out(section.levels)
	_spawn_screens(section.levels)
	_place_elevator()
	_camera.lowest_top = _screens[0].position.y
	_camera.highest_top = _screens[-1].position.y
	_restart()
	section_entered.emit(index)


## Stands the exit elevator in the middle of the top platform, in place of
## its checkpoint post. The last section's top is the surface: no elevator
## and no post there.
func _place_elevator() -> void:
	var top := _screens[-1].exit_platform()
	_elevator = null
	if on_last_section():
		top.checkpoint_post().visible = false
		return
	_elevator = ELEVATOR_SCENE.instantiate() as Elevator
	_elevator.position = Vector2(top.size.x / 2.0, 0.0)
	top.add_child(_elevator)
	top.checkpoint_post().visible = false


## Adds every screen, each on top of the one below it.
func _spawn_screens(levels: Array[PackedScene]) -> void:
	for index in levels.size():
		var level := levels[index].instantiate() as Level
		if index > 0:
			var exit := _screens[index - 1].exit_platform()
			var start_y := (level.get_node("Start") as Node2D).position.y
			# The screen sits so its Start marker lands on the exit's top.
			level.position = Vector2(0, exit.global_position.y - start_y)
			_warn_if_start_off_exit(level, exit)
			_warn_if_gauge_changes_off_checkpoint(_screens[index - 1], level)
		level.gauge_changed.connect(_apply_gauge)
		add_child(level)
		# Below the player in draw order.
		move_child(level, index)
		_screens.append(level)


## Puts the worker back on the last checkpoint reached (the Start of the
## screen above it), or on the bottom of the section before the first.
func _restart() -> void:
	# Every crumbling platform is whole again after a fail.
	get_tree().call_group(CrumblingPlatform.GROUP, &"restore")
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
	if _screen < _screens.size() and _screens[_screen].is_in_group(Level.GROUP):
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
## the top of the section) and is lit once it is the restart point or below
## it.
func _update_posts() -> void:
	for index in _screens.size():
		var post: CheckpointPost = _screens[index].exit_platform().checkpoint_post()
		var top := index + 1 >= _screens.size()
		post.multiplier = NAN if top else _screens[index + 1].thrust_multiplier
		post.reached = index < _checkpoint
		if not top:
			# The top's post makes way for the exit elevator.
			post.visible = _screens[index].checkpoint


func _update_hud() -> void:
	var level := _screens[_screen]
	_gauge.multiplier = level.thrust_multiplier
	_gauge.angle_deg = roundi(_player.aim_angle_deg)
	_status.text = "%s   SCREEN %d/%d   TRY %d" % [current_section().title.to_upper(), _screen + 1,
			_screens.size(), _attempt]


func _on_section_entered(index: int) -> void:
	_title.present(index + 1, sections[index].title, _tuning.section_title_time,
			_tuning.section_title_fade_time)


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
		&"reactor":
			delay = _tuning.reactor_restart_delay
	# Counted in physics frames like every rule, so a hitch never cuts a
	# fail's animation short.
	await get_tree().create_timer(delay, false, true).timeout
	_restart()


## Frames the worker where he landed, and moves the rules to the screen he
## now stands in: the screen of the platform, or the one above it for an
## exit. Every checkpoint up to that screen counts as reached, also one
## jumped past.
func _on_player_landed(ground: Node) -> void:
	if ground is CrumblingPlatform:
		(ground as CrumblingPlatform).step_on()
	_frame_standing(_player.global_position.y + Player.SIZE.y / 2.0)
	_apply_gauge()
	var level := ground.get_parent() as Level if ground != null else null
	var index := _screens.find(level)
	if index < 0:
		return
	if ground == level.exit_platform():
		index += 1
		if index >= _screens.size():
			# The top of the section is no restart point, but its post lights.
			_checkpoint = _screens.size() - 1
			_update_posts()
			(ground as Platform).checkpoint_post().reached = true
			section_completed.emit()
	_reach_checkpoints(mini(index, _screens.size() - 1))
	if index != _screen:
		_move_to_screen(index)


## Makes the highest checkpoint that starts screen `index` or one below it
## the restart point, unless a higher one already is.
func _reach_checkpoints(index: int) -> void:
	for screen in range(index, _checkpoint, -1):
		if _screens[screen - 1].checkpoint:
			_checkpoint = screen
			_update_posts()
			checkpoint_reached.emit()
			return


## Holds the worker still a moment so the landing reads, then switches to
## screen `index`'s gauge, or past the last screen moves on to the next
## section. A screen with the same number is switched to at once: there is
## no change to show.
func _move_to_screen(index: int) -> void:
	if index < _screens.size() \
			and _screens[index].thrust_multiplier == _screens[_screen].thrust_multiplier:
		_show_screen(index)
		_apply_gauge()
		return
	_player.wait()
	await get_tree().create_timer(_tuning.level_clear_delay, false, true).timeout
	if index >= _screens.size() and on_last_section():
		await _finish_climb()
		return
	if index >= _screens.size():
		await _ride_elevator()
		await _fade_to(1.0)
		enter_section((_section + 1) % sections.size())
		await _arrive_by_elevator()
		return
	_show_screen(index)
	_apply_gauge()
	# The worker never moved: he goes on from where he stands.
	_player.reset(_player.global_position + Vector2(0, Player.SIZE.y / 2))


## The worker stands on the surface: the gauge and status go, he walks a few
## steps away from the shaft's mouth (toward the far end of the ground from
## the screen's middle, where the shaft is) and the ending plays
## (climb_finished). Then the climb starts over at the first section.
func _finish_climb() -> void:
	_gauge.visible = false
	_status.visible = false
	climb_finished.emit()
	var ground := _screens[-1].exit_platform()
	var middle := ground.global_position.x + ground.size.x / 2.0
	var away := signf(middle - _screens[-1].global_position.x - Level.SIZE.x / 2.0)
	var target := _player.global_position.x + away * _tuning.ending_walk_distance
	# Never past the ground's ends.
	target = clampf(target, ground.global_position.x + Player.SIZE.x,
			ground.global_position.x + ground.size.x - Player.SIZE.x)
	await _player.walk_to(target, _tuning.elevator_walk_speed)
	_title.announce("THE SURFACE", "YOU MADE IT OUT", _tuning.ending_time,
			_tuning.section_title_fade_time, true)
	await get_tree().create_timer(_tuning.ending_time + 2.0 * _tuning.section_title_fade_time,
			false, true).timeout
	await _fade_to(1.0)
	enter_section(0)
	_fade_to(0.0)


## Walks the worker into the exit elevator, shuts its doors and sends it up
## out of the view.
func _ride_elevator() -> void:
	await _player.walk_to(_elevator.door_x(), _tuning.elevator_walk_speed)
	_elevator.hold_worker(true)
	await _elevator.close_doors(_tuning.elevator_door_time)
	_player.visible = false
	var floor_y := _elevator.global_position.y
	# Until its floor slab is out of the top of the view.
	await _elevator.rise(floor_y - _view.position.y + Elevator.SIZE.y + Elevator.FLOOR_DEPTH,
			_tuning.elevator_rise_time)


## Brings the worker into the section just built: a cabin comes up from below
## the view beside the start platform's left end, its floor level with the
## platform's top, the doors open and he walks out onto the Start. The screen
## fades in (if dark) as the cabin comes up.
func _arrive_by_elevator() -> void:
	var start := _screens[0].start.global_position
	var ground := _platform_under(_screens[0], start)
	var arrival := ELEVATOR_SCENE.instantiate() as Elevator
	arrival.doors_open = 0.0
	arrival.cable_below = true
	# Beside the platform's left end, in the gap the cabin rides up through.
	arrival.position = Vector2(-Elevator.SIZE.x / 2.0, 0.0)
	ground.add_child(arrival)
	_player.wait()
	_player.visible = false
	_player.global_position = Vector2(arrival.door_x(), start.y - Player.SIZE.y / 2.0)
	_fade_to(0.0)
	await arrival.arrive(_view.end.y - start.y + Elevator.SIZE.y, _tuning.elevator_rise_time)
	# It stays: a floor beside the start platform he can land on again.
	arrival.solid = true
	arrival.hold_worker(true)
	_player.visible = true
	await arrival.open_doors(_tuning.elevator_door_time)
	arrival.hold_worker(false)
	await _player.walk_to(start.x, _tuning.elevator_walk_speed)
	_player.reset(start)


## The platform of `level` whose top `point` (global) stands on.
func _platform_under(level: Level, point: Vector2) -> Platform:
	for child in level.get_children():
		var platform := child as Platform
		if platform != null and is_equal_approx(platform.global_position.y, point.y) \
				and platform.global_position.x <= point.x \
				and point.x <= platform.global_position.x + platform.size.x:
			return platform
	return null


## Fades the screen to black (`alpha` 1) or back (0). Greybox stand-in for
## the section exit elevator (docs/ART.md).
func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(_fade, ^"color:a", alpha, _tuning.section_fade_time)
	await tween.finished


## A screen's Start marker must sit on the previous exit, or the climb would
## have a gap.
func _warn_if_start_off_exit(level: Level, exit: Platform) -> void:
	var start := (level.get_node("Start") as Node2D).position + level.position
	if start.x < exit.global_position.x or start.x > exit.global_position.x + exit.size.x \
			or not is_equal_approx(start.y, exit.global_position.y):
		push_warning("%s: Start %s is not on the previous exit %s" % [level.name, start, exit.name])


## The gauge changes only at checkpoints: a screen above an exit that is no
## checkpoint keeps the number of the screen below.
func _warn_if_gauge_changes_off_checkpoint(below: Level, level: Level) -> void:
	if not below.checkpoint and below.thrust_multiplier != level.thrust_multiplier:
		push_warning("%s: x%.1f, but %s's exit is no checkpoint (x%.1f)" % [level.name,
				level.thrust_multiplier, below.name, below.thrust_multiplier])

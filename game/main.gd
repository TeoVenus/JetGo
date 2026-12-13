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
## (climb_finished): the screen walls go dead, he walks out through the dock
## door into the yard (ending/yard.gd) as the camera pans after him, the
## ending plays, then it is back to the title, the saved climb cleared (without
## `menus`, the climb starts over at the first section).
##
## Run as the game (`menus`), it starts on the title screen over the first
## screen of the climb, the worker at work there (the first screen's Intro);
## New climb plays the opening (the quake) before the climb begins, and
## Continue goes straight on. Esc during the climb
## pauses on the pause menu; and the climb's restart point (the section and
## its checkpoint) is saved for the title's Continue.

## A section was built and the worker is put in it: `index` 0 for the first.
signal section_entered(index: int)
## A new checkpoint became the restart point: its post lights up.
signal checkpoint_reached
## The worker landed on the section's top platform.
signal section_completed
## The worker reached the surface: the top of the last section. The ending
## plays (presentation listens to this).
signal climb_finished
## The climb began: the title screen closed (or there is none).
signal play_started
## The climb stopped: back on the title screen.
signal play_stopped

const ELEVATOR_SCENE := preload("res://elevator/elevator.tscn")
## The rules node's group, for presentation that waits for play to start.
const GROUP := &"main"

## The sections in climb order, bottom of the factory first.
@export var sections: Array[Section] = []
## Runs as the game: the title screen first, the pause menu on Esc, the
## progress saved. Tests and tools turn it off before adding the scene, to
## drive the climb from its bottom at once.
@export var menus := true
## Where the progress is saved (on the web, in the browser).
@export var save_path := "user://progress.cfg"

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
## Try of the whole climb, from 1 at a new climb, one more after every fail;
## saved with the progress, so Continue keeps counting.
var _attempt := 1
## Every screen of the section, in climb order.
var _screens: Array[Level] = []
## The exit elevator on the section's top platform.
var _elevator: Elevator = null
## The climb is on: not on the title screen.
var _playing := false
## Counts every start of play and return to the title, so a wait begun before
## one (a restart after a fail, a landing's pause) never acts after it.
var _run := 0

@onready var _player: Player = $Player
@onready var _camera: ClimbCamera = $Camera
@onready var _gauge: ThrustGauge = $HUD/Gauge
@onready var _tries: TryCounter = $HUD/Tries
@onready var _fade: ColorRect = $HUD/Fade
@onready var _title: SectionTitle = $HUD/SectionTitle
@onready var _wall: SectionWall = $Background/Wall
@onready var _structure: Parallax2D = $Structure
@onready var _frame: Sprite2D = $Structure/Frame
@onready var _title_screen: TitleScreen = $Menus/TitleScreen
@onready var _pause_menu: PauseMenu = $Menus/PauseMenu
@onready var _tuning := Tuning.current()


func _init() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_player.failed.connect(_on_player_failed)
	_player.landed.connect(_on_player_landed)
	_player.aim_changed.connect(_update_hud.unbind(1))
	_camera.target = _player
	section_entered.connect(_on_section_entered)
	section_entered.connect(_save_progress.unbind(1))
	checkpoint_reached.connect(_save_progress)
	_title_screen.continue_chosen.connect(_on_continue_chosen)
	_title_screen.new_climb_chosen.connect(_on_new_climb_chosen)
	_pause_menu.resume_chosen.connect(resume)
	_pause_menu.quit_chosen.connect(show_title)
	var start := debug_start(OS.get_cmdline_user_args()) if OS.is_debug_build() else Vector2i(-1, -1)
	if start.x < 0:
		if menus:
			show_title()
		else:
			play_from(0, 0)
		return
	var section := clampi(start.x, 0, sections.size() - 1)
	play_from(section, clampi(start.y, 0, sections[section].levels.size() - 1))


## Debug builds only: where `--start=<section>[.<screen>]` among the
## command-line user arguments starts the game, to test a later screen
## without climbing up to it (numbers from 1; a later screen starts on the
## checkpoint below it): (section, screen) from 0, or (-1, -1) without it.
## In the editor, set it in Project Settings > Editor > Run > Main Run
## Arguments, as `-- --start=4.7`; never commit it there. Never a setting in
## main.tscn, which the tests and tools run: they always start at the bottom.
static func debug_start(args: PackedStringArray) -> Vector2i:
	for arg in args:
		if not arg.begins_with("--start="):
			continue
		var parts := arg.trim_prefix("--start=").split(".")
		var section := parts[0].to_int() - 1
		var screen := parts[1].to_int() - 1 if parts.size() > 1 else 0
		if section >= 0 and screen >= 0:
			return Vector2i(section, screen)
	return Vector2i(-1, -1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and _playing and menus and not get_tree().paused:
		get_viewport().set_input_as_handled()
		pause()


## The title screen over the first screen of the climb, the worker at work
## under it (the opening's first scene; the player is hidden and held).
func show_title() -> void:
	_run += 1
	if _playing:
		_playing = false
		play_stopped.emit()
	get_tree().paused = false
	_pause_menu.close()
	_set_hud_visible(false)
	enter_section(0)
	_player.wait()
	var intro := _intro()
	if intro != null:
		intro.prepare()
		_player.visible = false
	_fade.color.a = 0.0
	var progress := Progress.load_from(save_path)
	_title_screen.open(progress.label() if progress != null and progress.is_past_start() else "")


## Starts the climb in section `section` (0 for the first) at the checkpoint
## that starts screen `checkpoint` (0: the bottom of the section, coming up
## by elevator above the first section), on try `try_number` of the climb.
## `built`: the section is already built as it should be (the first, after
## the opening), so it is entered without building it again.
func play_from(section: int, checkpoint: int, try_number := 1, built := false) -> void:
	_run += 1
	_playing = true
	_attempt = maxi(1, try_number)
	get_tree().paused = false
	_title_screen.close()
	_pause_menu.close()
	_set_hud_visible(true)
	_fade.color.a = 0.0
	if built:
		_restart()
		section_entered.emit(_section)
	else:
		enter_section(section)
	if checkpoint > 0:
		_checkpoint = clampi(checkpoint, 0, _screens.size() - 1)
		_update_posts()
		_restart()
		_save_progress()
	elif _section > 0:
		# As if he had just come up from the section below.
		_arrive_by_elevator()
	play_started.emit()


## Whether the climb is on (not on the title screen).
func is_playing() -> bool:
	return _playing


## Pauses the climb on the pause menu.
func pause() -> void:
	get_tree().paused = true
	_pause_menu.open()


## Closes the pause menu and goes on.
func resume() -> void:
	_pause_menu.close()
	get_tree().paused = false


## The screen being climbed, 0 for the section's first.
func current_screen() -> int:
	return _screen


## The try of the whole climb the worker is on, from 1.
func tries() -> int:
	return _attempt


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
	var section := current_section()
	_wall.tile_set = section.wall_tiles
	_wall.lay_out(section.levels, section.structure)
	_frame.texture = section.structure
	_structure.visible = section.structure != null
	_spawn_screens(section.levels)
	_place_elevator()
	_camera.lowest_top = _screens[0].position.y
	_camera.highest_top = _screens[-1].position.y
	_restart()
	if _playing:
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
## it. With `pop`, the worker has just reached them: the lamps that light
## pop on.
func _update_posts(pop := false) -> void:
	for index in _screens.size():
		var post: CheckpointPost = _screens[index].exit_platform().checkpoint_post()
		var top := index + 1 >= _screens.size()
		post.multiplier = NAN if top else _screens[index + 1].thrust_multiplier
		if pop and index < _checkpoint and not post.reached:
			post.pop()
		post.reached = index < _checkpoint
		if not top:
			# The top's post makes way for the exit elevator.
			post.visible = _screens[index].checkpoint


func _update_hud() -> void:
	var level := _screens[_screen]
	_gauge.multiplier = level.thrust_multiplier
	_gauge.angle_deg = roundi(_player.aim_angle_deg)
	_tries.value = _attempt


func _set_hud_visible(shown: bool) -> void:
	_gauge.visible = shown
	_tries.visible = shown


## Saves where a restart would put the worker, for the title's Continue.
func _save_progress() -> void:
	if menus and _playing:
		Progress.new(_section, _checkpoint, _attempt).save_to(save_path)


func _on_continue_chosen() -> void:
	var progress := Progress.load_from(save_path)
	if progress == null:
		play_from(0, 0)
		return
	play_from(clampi(progress.section, 0, sections.size() - 1), progress.checkpoint,
			progress.tries)


## The opening plays over the first screen the title showed, then the climb
## begins there.
func _on_new_climb_chosen() -> void:
	var intro := _intro()
	if intro == null or _section != 0:
		play_from(0, 0)
		return
	var run := _run
	_title_screen.close()
	intro.play()
	await intro.finished
	if run != _run:
		return
	play_from(0, 0, 1, true)


## The opening on the first screen of the section, if it has one.
func _intro() -> Intro:
	if _screens.is_empty():
		return null
	for child in _screens[0].get_children():
		if child is Intro:
			return child
	return null


func _on_section_entered(index: int) -> void:
	_title.present(index + 1, sections[index].title, _tuning.section_title_time,
			_tuning.section_title_fade_time)


func _on_player_failed(kind: StringName) -> void:
	_attempt += 1
	# The wheels roll as he fails, not later at the restart.
	_tries.value = _attempt
	# Kept at once, so quitting before the next checkpoint never loses a try.
	_save_progress()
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
	var run := _run
	await get_tree().create_timer(delay, false, true).timeout
	if run == _run:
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
			_update_posts(true)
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
	var run := _run
	await get_tree().create_timer(_tuning.level_clear_delay, false, true).timeout
	if run != _run:
		return
	if index >= _screens.size() and on_last_section():
		await _finish_climb()
		return
	if index >= _screens.size():
		await _ride_elevator()
		if run != _run:
			return
		await _fade_to(1.0)
		if run != _run:
			return
		enter_section((_section + 1) % sections.size())
		await _arrive_by_elevator()
		return
	_show_screen(index)
	_apply_gauge()
	# The worker never moved: he goes on from where he stands.
	_player.reset(_player.global_position + Vector2(0, Player.SIZE.y / 2))


## The worker stands on the surface: the gauge, the tries and the screen
## walls go (play is over: nothing kills now; the yard's fence goes dead and
## its gate swings open, wall/yard_fence.gd), and the ending plays
## (climb_finished). Once the gate is open he walks out through the dock door to the yard's stand,
## and as he passes the door the camera pans to the yard (ending/yard.gd);
## there the yard plays the ending's scene, and at the top of its rise into
## the sky the end card comes up. Then it is back to the title, with nothing left to continue (without
## `menus`, the climb starts over at the first section).
func _finish_climb() -> void:
	var run := _run
	_set_hud_visible(false)
	# Every screen's: the ones below overlap the last, and the pan shows them.
	# The yard's fence cuts its power and opens its gate instead.
	var fence: YardFence = null
	for level in _screens:
		for wall in level.find_children("*", "Wall", false, false):
			if wall is YardFence:
				fence = wall as YardFence
				fence.open()
			else:
				wall.queue_free()
	climb_finished.emit()
	if fence != null:
		await fence.opened
		if run != _run:
			return
	var yard := _screens[-1].get_node("Yard") as Yard
	_player.walk_to(yard.stand_x(), _tuning.elevator_walk_speed)
	while _player.state == Player.State.WALKING and _player.global_position.x < yard.door_x():
		await get_tree().physics_frame
	if run != _run:
		return
	_camera.pan_to(yard.view(), _tuning.ending_pan_time)
	if _player.state == Player.State.WALKING:
		await _player.walked
	if run != _run:
		return
	# The yard's own worker takes his place for the ending's scene.
	_player.visible = false
	yard.play()
	await yard.finished
	if run != _run:
		return
	_title.announce("THE SURFACE - %d %s" % [_attempt, "TRY" if _attempt == 1 else "TRIES"],
			"YOU MADE IT OUT", _tuning.ending_time,
			_tuning.section_title_fade_time, true)
	await get_tree().create_timer(_tuning.ending_time + 2.0 * _tuning.section_title_fade_time,
			false, true).timeout
	if run != _run:
		return
	await _fade_to(1.0)
	if run != _run:
		return
	if menus:
		Progress.new(0, 0).save_to(save_path)
		show_title()
	else:
		play_from(0, 0)
	_fade.color.a = 1.0
	_fade_to(0.0)


## Walks the worker into the exit elevator, shuts its doors and sends it up
## out of the view.
func _ride_elevator() -> void:
	var run := _run
	await _player.walk_to(_elevator.door_x(), _tuning.elevator_walk_speed)
	if run != _run:
		return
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
	# Quitting to the title on the way frees the cabin; the run check stops
	# the walk out from putting him back in play under the title.
	var run := _run
	await arrival.arrive(_view.end.y - start.y + Elevator.SIZE.y, _tuning.elevator_rise_time)
	if run != _run:
		return
	# It stays: a floor beside the start platform he can land on again.
	arrival.solid = true
	arrival.hold_worker(true)
	_player.visible = true
	await arrival.open_doors(_tuning.elevator_door_time)
	if run != _run:
		return
	arrival.hold_worker(false)
	await _player.walk_to(start.x, _tuning.elevator_walk_speed)
	if run != _run:
		return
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

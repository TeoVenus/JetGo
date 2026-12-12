extends Node
## Level solver: a debug tool, never part of the game. For each level, fires
## every shot a player can make (every whole-degree angle in the tuning's aim
## range times every hold, frame by frame, up to a full charge; a longer hold
## sputters back down through the same powers, see Player.charge_ratio) with the real
## Player flight code, and reports which platforms each standing spot reaches,
## with the angle and hold windows. Use it to tune layouts by the numbers and
## to catch unintended routes, like skipping a platform.
##
## Usage, from the repository root. Arguments optional, default every level
## of every section: a section number for all its levels, section.level for
## one (2.3: the third level of the second section).
##   godot --headless --path game --fixed-fps 60 res://tools/level_solver/level_solver.tscn -- 1 2.3
## Add --fast to search screens without moving platforms with the reach
## preview's flight copy on worker threads too (see below): minutes faster,
## for trying layouts; the plain run with the real physics stays the check.
##
## It runs as the main scene, not as a -s script: the game's scripts use
## autoloads (AudioGate), which only exist once the main loop has started,
## after a -s script and everything it uses have been compiled.
##
## Fans push the flights as in the game (they are part of the levels).
##
## A section entered by elevator keeps the arrival cabin beside its first
## start platform as a floor, as in the game: the solver adds it and also
## launches from its far end.
##
## Each level is built like main.gd builds it: on top of the previous level
## of its section, its Start on that level's exit. The search starts at Start
## and, as the first attempt starts wherever the worker landed on the previous
## exit, at both ends of that platform. It then launches again from every platform of the level a
## shot landed on (from its leftmost, middle and rightmost landing spot), until
## no new platform is reached.
##
## Each shot falls out at the bottom of the view the camera shows from its
## standing spot (ClimbCamera.view_for), as in the game.
##
## Moving platforms (MovingPlatform): a screen with one, or with one in the
## screens around it, is searched at every release moment, a step of
## TIMED_STEP_FRAMES apart over the time the screen's own platforms take to
## come back to where they were (those of the screens around it are wherever
## they are then). The flights are the reach preview's copy of the flight
## (addons/level_reach/reach_sim.gd, on worker threads: the real physics
## would take hours), which tests/reach_sim_test.gd keeps in line with the
## game, moving platforms included. A standing spot on a moving platform is
## a spot on it, carried wherever it is at the release. Each destination
## then also gives the share of release moments that can reach it and the
## longest stretch of them in a row: the timing window.
##
## After its routes, each screen gets a verdict: its easiest route to the
## exit (the one whose narrowest step has the widest hold window) and
## warnings marked "!!": no route leaves the screen, that easiest route has a
## step under ROUTE_MIN_WINDOW frames, or a platform of the screen is never
## landed on. A screen can be solvable only past its intended route (a skip
## around a step that cannot be made): read the easiest route too.
##
## The next screen of the climb is in place above, as in the game: a landing
## on one of its platforms skips this screen's exit (its checkpoint still
## counts), and one on its exit skips that whole screen (both marked in the
## routes). A layout should keep those rare.

## Shots simulated at once (each one its own worker; workers never collide).
const BATCH := 6000
const PLAYER_SCENE := preload("res://player/player.tscn")
const ELEVATOR_SCENE := preload("res://elevator/elevator.tscn")
## A flight still going after this long is reported as stuck.
const MAX_FLIGHT_FRAMES := 900
## Physics frames per second the hold windows are counted in.
const FPS := 60.0
## The narrowest hold window a step of a screen's easiest route to its exit
## should have (docs/LEVELS.md): a narrower one is reported as a warning.
const ROUTE_MIN_WINDOW := 6
const ReachSim := preload("res://addons/level_reach/reach_sim.gd")
## Release moments a timed search tries, physics frames apart (0.1 s).
const TIMED_STEP_FRAMES := 6
## The longest time a timed search covers, in physics frames: moving
## platforms whose cycles only line up again later are searched this long.
const TIMED_MAX_FRAMES := 60 * 30

var _tuning := Tuning.current()
## Top of the view at the bottom and at the top of the climb, in the solver's
## frame (INF and -INF where that end of the climb is not built here).
var _lowest_top := INF
var _highest_top := -INF
## The --fast option: every screen through the timed search.
var _fast := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var main_scene := load("res://main.tscn") as PackedScene
	var main := main_scene.instantiate()
	var sections: Array[Section] = main.sections
	main.free()
	# [section index, level index] pairs, in order.
	var chosen: Array[Vector2i] = []
	var picks := Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool:
		return not arg.begins_with("--"))
	_fast = OS.get_cmdline_user_args().has("--fast")
	for arg: String in picks:
		var section := int(arg.get_slice(".", 0)) - 1
		if section < 0 or section >= sections.size():
			printerr("No section %s (there are %d)" % [arg, sections.size()])
			continue
		var count := sections[section].levels.size()
		if arg.contains("."):
			chosen.append(Vector2i(section, int(arg.get_slice(".", 1)) - 1))
		else:
			for level in count:
				chosen.append(Vector2i(section, level))
	if picks.is_empty():
		for section in sections.size():
			for level in sections[section].levels.size():
				chosen.append(Vector2i(section, level))
	for pick in chosen:
		var levels := sections[pick.x].levels
		if pick.y < 0 or pick.y >= levels.size():
			printerr("No level %d in section %d (it has %d)" % [pick.y + 1, pick.x + 1, levels.size()])
			continue
		print("
##### Section %d: %s" % [pick.x + 1, sections[pick.x].title])
		await _solve_level(levels, pick.y, pick.x > 0)
	get_tree().quit()


## Builds level `index` on top of the one before it and searches its routes.
## `arrival`: the section is entered by elevator, whose cabin stays beside
## the first level's start platform as a floor (as main.gd leaves it).
func _solve_level(levels: Array[PackedScene], index: int, arrival: bool) -> void:
	var world := Node2D.new()
	get_tree().root.add_child(world)
	var previous: Level
	var level := levels[index].instantiate() as Level
	if index > 0:
		previous = levels[index - 1].instantiate() as Level
		world.add_child(previous)
		var exit := previous.exit_platform()
		level.position.y = exit.global_position.y - (level.get_node("Start") as Node2D).position.y
	world.add_child(level)
	var next: Level
	if index + 1 < levels.size():
		next = levels[index + 1].instantiate() as Level
		next.position.y = level.exit_platform().global_position.y \
				- (next.get_node("Start") as Node2D).position.y
		world.add_child(next)
	# The previous level is built at the origin: the climb's bottom only when
	# it is the first level.
	_lowest_top = 0.0 if index <= 1 else INF
	_highest_top = -INF
	if index == levels.size() - 1:
		_highest_top = level.position.y
	elif index + 1 == levels.size() - 1:
		_highest_top = next.position.y
	var cabin: Elevator = null
	if arrival and index <= 1:
		cabin = _place_arrival_cabin(level if index == 0 else previous)
	await get_tree().physics_frame
	print("\n=== Level %d: %s, thrust x%.1f ===" % [index + 1, level.name, level.thrust_multiplier])
	if _fast or not world.find_children("*", "MovingPlatform", true, false).is_empty():
		_solve_timed(world, level, previous, next, cabin)
		world.queue_free()
		await get_tree().physics_frame
		return
	var exit_name := _platform_name(level.exit_platform())
	# Standing spots still to launch from, and every platform reached so far.
	var spots: Array[Dictionary] = [{"name": "Start", "feet": level.start.global_position}]
	if previous:
		# The outermost spots the worker can stand on: one pixel of the body
		# still over the platform.
		var top := _top_rect(previous.exit_platform())
		var reach := Player.SIZE.x / 2.0 - 1.0
		for x in [top.position.x - reach, top.end.x + reach]:
			# Skip an end the worker cannot stand at (a wall is in the way).
			var body := Rect2(Vector2(x - Player.SIZE.x / 2.0, top.position.y - Player.SIZE.y), Player.SIZE)
			if _overlaps_platform([previous, level], body):
				continue
			spots.append({"name": "Start platform @x%d" % x, "feet": Vector2(x, top.position.y)})
	if cabin != null and index == 0:
		# Its far end: the near one joins the start platform.
		var x := cabin.global_position.x - Elevator.SIZE.x / 2.0 - (Player.SIZE.x / 2.0 - 1.0)
		var body := Rect2(Vector2(x - Player.SIZE.x / 2.0, cabin.global_position.y - Player.SIZE.y), Player.SIZE)
		if not _overlaps_platform([level], body):
			spots.append({"name": "Arrival elevator @x%d" % x, "feet": Vector2(x, cabin.global_position.y)})
	var expanded := {}
	var edges := {}
	while not spots.is_empty():
		var spot: Dictionary = spots.pop_front()
		var results := await _fire_all(world, level, spot.feet)
		var by_dest := _group(results)
		print("\nFrom %s, feet at (%d, %d):" % [spot.name, spot.feet.x - level.position.x, spot.feet.y - level.position.y])
		var windows := _print_destinations(by_dest)
		for dest: String in by_dest:
			if dest.begins_with("fail") or dest == "stuck":
				continue
			_add_edge(edges, spot.name.get_slice(" @", 0), dest, windows[dest])
			# Only the level's own platforms lead on; the exit ends the level.
			if dest == exit_name or not dest.begins_with(String(level.name) + "/") or expanded.has(dest):
				continue
			expanded[dest] = true
			for x in _landing_spots(by_dest[dest]):
				spots.append({"name": "%s @x%d" % [dest, x - level.position.x], "feet": Vector2(x, _top_of(level, dest))})
	_print_routes(edges, level, next, exit_name)
	world.queue_free()
	await get_tree().physics_frame


## The arrival cabin beside the left end of `level`'s start platform, its
## floor solid, placed as main.gd places it.
func _place_arrival_cabin(level: Level) -> Elevator:
	var start := level.start.global_position
	for child in level.get_children():
		var platform := child as Platform
		if platform != null and is_equal_approx(platform.global_position.y, start.y) 				and platform.global_position.x <= start.x 				and start.x <= platform.global_position.x + platform.size.x:
			var cabin := ELEVATOR_SCENE.instantiate() as Elevator
			cabin.position = Vector2(-Elevator.SIZE.x / 2.0, 0.0)
			cabin.solid = true
			platform.add_child(cabin)
			return cabin
	return null


## Fires every shot from `feet` and returns one result per shot:
## {angle, frames, dest, x, bounced}.
func _fire_all(world: Node2D, level: Level, feet: Vector2) -> Array[Dictionary]:
	var shots: Array[Vector2i] = []
	var full_frames := _full_frames()
	for angle in range(ceili(_tuning.min_aim_angle_deg), floori(_tuning.max_aim_angle_deg) + 1):
		for frames in range(1, full_frames + 1):
			shots.append(Vector2i(angle, frames))
	var results: Array[Dictionary] = []
	for start in range(0, shots.size(), BATCH):
		results.append_array(await _fire_batch(world, level, feet, shots.slice(start, start + BATCH)))
	return results


func _fire_batch(world: Node2D, level: Level, feet: Vector2, shots: Array[Vector2i]) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var workers: Array[Player] = []
	for shot in shots:
		var result := {"angle": shot.x, "frames": shot.y, "dest": "stuck", "x": 0.0, "bounced": false}
		results.append(result)
		# The real worker scene, so the collision box always matches the
		# game. Presentation (effects, sounds, the aim arrow and the charge
		# meter) is left out: it never changes a flight.
		var worker := PLAYER_SCENE.instantiate() as Player
		for presentation: String in ["Fx", "Sfx", "AimArrow", "ChargeMeter"]:
			worker.get_node(presentation).free()
		# Workers fly through each other; they only meet the platforms.
		worker.collision_layer = 0
		world.add_child(worker)
		worker.configure(level.thrust_multiplier, ClimbCamera.view_for(feet.y, _lowest_top, _highest_top))
		worker.reset(feet)
		worker.bounced.connect(func(_platform: Node, _speed: float) -> void: result.bounced = true)
		worker.landed.connect(func(ground: Node) -> void:
			result.dest = _platform_name(ground)
			result.x = worker.global_position.x)
		worker.failed.connect(func(kind: StringName) -> void: result.dest = "fail: %s" % kind)
		worker.launch_now(shot.y / FPS, shot.x)
		workers.append(worker)
	for frame in MAX_FLIGHT_FRAMES:
		await get_tree().physics_frame
		# Done workers leave at once, so the physics only steps live flights.
		var flying: Array[Player] = []
		for worker in workers:
			if worker.state == Player.State.FLYING or worker.state == Player.State.SKIDDING:
				flying.append(worker)
			else:
				worker.free()
		workers = flying
		if workers.is_empty():
			break
	for worker in workers:
		worker.free()
	return results


## Hold frames that reach a full charge. A longer hold sputters back down
## through the same powers.
func _full_frames() -> int:
	return ceili(_tuning.charge_time * FPS)


## Results grouped by destination: {dest: Array of results}.
func _group(results: Array[Dictionary]) -> Dictionary:
	var by_dest := {}
	for result in results:
		if not by_dest.has(result.dest):
			by_dest[result.dest] = []
		by_dest[result.dest].append(result)
	return by_dest


## Prints what each destination took. Returns each platform's widest hold
## window in frames (1 when only a full charge reaches it).
func _print_destinations(by_dest: Dictionary) -> Dictionary:
	var windows := {}
	var fails: Array[String] = []
	var names := by_dest.keys()
	names.sort()
	for dest: String in names:
		var hits: Array = by_dest[dest]
		if dest.begins_with("fail") or dest == "stuck":
			fails.append("%s %d" % [dest.trim_prefix("fail: "), hits.size()])
			continue
		var bounced := hits.filter(func(hit: Dictionary) -> bool: return hit.bounced).size()
		print("  %-26s %5d shots (%d after a bounce)  angles %s" % [dest, hits.size(), bounced, _angle_ranges(hits)])
		windows[dest] = 1
		var measured := hits.filter(func(hit: Dictionary) -> bool: return hit.frames < _full_frames())
		if not measured.is_empty():
			var window := _widest_hold_window(measured)
			windows[dest] = maxi(window.size, 1)
			print("  %-26s below full: widest hold window %d frames (%d ms) at %d deg, holds %d-%d frames" % [
					"", window.size, roundi(window.size / FPS * 1000.0), window.angle, window.from, window.to])
		var full := hits.filter(func(hit: Dictionary) -> bool: return hit.frames == _full_frames())
		if not full.is_empty():
			print("  %-26s full charge (one frame at the peak): angles %s" % ["", _angle_ranges(full)])
	print("  fails and other: %s" % ", ".join(fails))
	return windows


## The longest run of consecutive hold frames at one angle that all reach the
## same destination: how forgiving the easiest version of the shot is.
func _widest_hold_window(hits: Array) -> Dictionary:
	var frames_by_angle := {}
	for hit: Dictionary in hits:
		if not frames_by_angle.has(hit.angle):
			frames_by_angle[hit.angle] = []
		frames_by_angle[hit.angle].append(hit.frames)
	var best := {"size": 0, "angle": 0, "from": 0, "to": 0}
	for angle: int in frames_by_angle:
		var frames: Array = frames_by_angle[angle]
		frames.sort()
		var run_start: int = frames[0]
		for i in frames.size():
			if i > 0 and frames[i] != frames[i - 1] + 1:
				run_start = frames[i]
			var size: int = frames[i] - run_start + 1
			if size > best.size:
				best = {"size": size, "angle": angle, "from": run_start, "to": frames[i]}
	return best


## Angles that reach a destination, as compact ranges ("100..120, 135").
func _angle_ranges(hits: Array) -> String:
	var seen := {}
	for hit: Dictionary in hits:
		seen[hit.angle] = true
	var angles := seen.keys()
	angles.sort()
	var parts: Array[String] = []
	var first: int = angles[0]
	for i in angles.size():
		var last: bool = i == angles.size() - 1
		if last or angles[i + 1] != angles[i] + 1:
			parts.append(str(first) if first == angles[i] else "%d..%d" % [first, angles[i]])
			if not last:
				first = angles[i + 1]
	return ", ".join(parts)


## Leftmost, middle and rightmost landing x on a platform (feet, whole pixels).
func _landing_spots(hits: Array) -> Array[float]:
	var xs: Array[float] = []
	for hit: Dictionary in hits:
		xs.append(hit.x)
	xs.sort()
	var spots: Array[float] = []
	for x in [xs[0], xs[floori(xs.size() / 2.0)], xs[-1]]:
		if not spots.has(x):
			spots.append(x)
	return spots


## Whether `rect` (global) overlaps any platform of the given levels.
func _overlaps_platform(levels: Array, rect: Rect2) -> bool:
	for level: Level in levels:
		for child in level.get_children():
			if child is Platform and _top_rect(child).intersects(rect):
				return true
	return false


## A platform's rectangle in global coordinates.
func _top_rect(platform: Platform) -> Rect2:
	return Rect2(platform.global_position, platform.size)


func _top_of(level: Level, dest: String) -> float:
	return (level.get_node(dest.get_slice("/", 1)) as Node2D).global_position.y


## Records the step `from` -> `dest` with its widest hold window, keeping the
## widest of the spots on one platform.
func _add_edge(edges: Dictionary, from: String, dest: String, window: int) -> void:
	var edge := "%s -> %s" % [from, dest]
	edges[edge] = maxi(edges.get(edge, 0), window)


## Prints every step found, then the screen's verdict: its easiest route to
## the exit (the one whose narrowest step is widest), a warning when that
## step is narrower than ROUTE_MIN_WINDOW or when no route leaves the screen,
## and the screen's platforms nothing ever landed on. Landing on the next
## screen's platforms also leaves it (its checkpoint still counts).
func _print_routes(edges: Dictionary, level: Level, next: Level, exit_name: String) -> void:
	print("\nRoutes found (from -> to, widest hold window):")
	for edge: String in edges:
		var mark := ""
		if edge.begins_with("Start") and edge.ends_with(exit_name) and _platform_count(level) > 1:
			mark = "   <- skips every platform between"
		elif next and edge.ends_with(_platform_name(next.exit_platform())):
			mark = "   <- skips the whole next screen"
		elif next and edge.get_slice(" -> ", 1).begins_with(String(next.name) + "/"):
			mark = "   <- skips this screen's exit"
		print("  %s  %d%s" % [edge, edges[edge], mark])
	# Widest-narrowest-step search from the standing spots of the start.
	var best := {}
	var via := {}
	for edge: String in edges:
		var from := edge.get_slice(" -> ", 0)
		if not from.contains("/"):
			best[from] = 1000
	var changed := true
	while changed:
		changed = false
		for edge: String in edges:
			var from := edge.get_slice(" -> ", 0)
			var dest := edge.get_slice(" -> ", 1)
			if not best.has(from):
				continue
			var width := mini(best[from], edges[edge])
			if width > best.get(dest, 0):
				best[dest] = width
				via[dest] = from
				changed = true
	var goal := ""
	for dest: String in best:
		var leaves: bool = dest == exit_name or (next != null and dest.begins_with(String(next.name) + "/"))
		if leaves and best[dest] < 1000 and (goal.is_empty() or best[dest] > best[goal]):
			goal = dest
	print("\nVerdict:")
	if goal.is_empty():
		print("  !! EXIT NOT REACHED: no route found leaves this screen")
	else:
		var route: Array[String] = [goal]
		while via.has(route[0]) and not route.has(via[route[0]]):
			route.push_front(via[route[0]])
		var narrowest := ""
		for i in range(1, route.size()):
			var edge := "%s -> %s" % [route[i - 1], route[i]]
			if narrowest.is_empty() or edges[edge] < edges[narrowest]:
				narrowest = edge
		print("  easiest route to the exit: %s" % " -> ".join(route))
		print("  its narrowest step: %s, %d frames" % [narrowest, edges[narrowest]])
		if edges[narrowest] < ROUTE_MIN_WINDOW:
			print("  !! NARROW ROUTE: the easiest way out needs a hold window under %d frames" % ROUTE_MIN_WINDOW)
	var missed: Array[String] = []
	for child in level.get_children():
		var platform := child as Platform
		if platform != null and not platform.deadly and not best.has(_platform_name(platform)):
			missed.append(String(platform.name))
	if not missed.is_empty():
		print("  !! NEVER LANDED ON: %s" % ", ".join(missed))


func _platform_count(level: Level) -> int:
	return level.get_children().filter(func(child: Node) -> bool:
		return child is Platform and not child.deadly).size()


func _platform_name(ground: Node) -> String:
	if ground == null:
		return "nothing"
	return "%s/%s" % [ground.get_parent().name, ground.name]


# --- Timed search (moving platforms) ------------------------------------------


## Searches `level` at every release moment (see the top of this file) and
## prints what it finds as the plain search does, with timing windows.
func _solve_timed(world: Node2D, level: Level, previous: Level, next: Level, cabin: Elevator) -> void:
	# Every box in play, and the platform each stands for.
	var platforms: Array[Node] = []
	var boxes: Array[ReachSim.Box] = []
	var winds: Array[ReachSim.Wind] = []
	var cycle_lcm := 1
	for node in world.find_children("*", "", true, false):
		if node is MovingPlatform:
			var mover := node as MovingPlatform
			var home: Vector2 = (mover.get_parent() as Node2D).global_position + mover.home()
			boxes.append(ReachSim.Box.mover(Rect2(home, mover.size), mover.motion()))
			platforms.append(mover)
			if mover.get_parent() == level:
				var frames := roundi(mover.cycle() * FPS)
				cycle_lcm = mini(roundi(cycle_lcm * (frames / float(_gcd(cycle_lcm, frames)))), TIMED_MAX_FRAMES)
		elif node is Platform:
			boxes.append(ReachSim.Box.new(Rect2(node.global_position, node.size), node.deadly))
			platforms.append(node)
		elif node is Fan:
			var stream := (node as Fan).stream_rect()
			winds.append(ReachSim.Wind.new(stream, (node as Fan).push()))
	if cabin != null:
		var floor_rect := Rect2(cabin.global_position + Vector2(-Elevator.SIZE.x / 2.0, 0.0),
				Vector2(Elevator.SIZE.x, Elevator.FLOOR_DEPTH))
		boxes.append(ReachSim.Box.new(floor_rect, false))
		platforms.append(cabin)
	var sim := ReachSim.new(_tuning, boxes, winds)
	var ticks: Array[int] = []
	for tick in range(0, cycle_lcm, TIMED_STEP_FRAMES):
		ticks.append(tick)
	print("Moving platforms: %d release moments over %.1f s" % [ticks.size(), cycle_lcm / FPS])
	var exit_name := _platform_name(level.exit_platform())
	# Spots: {name, box (-1 for none), x (global, or from a moving box's left edge), y}.
	var spots: Array[Dictionary] = [{"name": "Start", "box": -1,
			"x": level.start.global_position.x, "y": level.start.global_position.y,
			"own": _box_under(boxes, level.start.global_position)}]
	if previous:
		var top := _top_rect(previous.exit_platform())
		var reach := Player.SIZE.x / 2.0 - 1.0
		for x in [top.position.x - reach, top.end.x + reach]:
			var body := Rect2(Vector2(x - Player.SIZE.x / 2.0, top.position.y - Player.SIZE.y), Player.SIZE)
			if _overlaps_platform([previous, level], body):
				continue
			spots.append({"name": "Start platform @x%d" % x, "box": -1, "x": x, "y": top.position.y,
					"own": _box_under(boxes, Vector2(top.get_center().x, top.position.y))})
	var expanded := {}
	var edges := {}
	while not spots.is_empty():
		var spot: Dictionary = spots.pop_front()
		var fired := _fire_timed(sim, level, spot, ticks)
		var by_dest := {}
		for result: Dictionary in fired.landings:
			var dest := _platform_name(platforms[result.box])
			if not by_dest.has(dest):
				by_dest[dest] = []
			by_dest[dest].append(result)
		var where := "x %d" % (spot.x - level.position.x) if spot.box < 0 else "%d px from its left end" % spot.x
		print("\nFrom %s, feet at %s, y %d:" % [spot.name, where, spot.y - level.position.y])
		var windows := _print_timed(by_dest, fired.fails, ticks)
		for dest: String in by_dest:
			_add_edge(edges, spot.name.get_slice(" @", 0), dest, windows[dest])
			if dest == exit_name or not dest.begins_with(String(level.name) + "/") or expanded.has(dest):
				continue
			expanded[dest] = true
			var hits: Array = by_dest[dest]
			var box: int = hits[0].box
			var moving := boxes[box].moving
			var xs: Array[float] = []
			for hit: Dictionary in hits:
				xs.append(hit.local_x if moving else hit.x)
			xs.sort()
			var picked: Array[float] = []
			for x in [xs[0], xs[floori(xs.size() / 2.0)], xs[-1]]:
				if not picked.has(x):
					picked.append(x)
			for x in picked:
				var label := "%s @%d" % [dest, x if moving else x - level.position.x]
				spots.append({"name": label, "box": box if moving else -1, "x": x,
						"y": boxes[box].rect.position.y, "own": box})
	_print_routes(edges, level, next, exit_name)


## Every upward shot from `spot` at every release moment in `ticks`, flown on
## worker threads. Returns {landings, fails}: each landing ReachSim.fly's
## result plus angle, frames and launch (the release moment's tick); fails
## counted by kind.
func _fire_timed(sim: ReachSim, level: Level, spot: Dictionary, ticks: Array[int]) -> Dictionary:
	var angles: Array[int] = []
	for angle in range(maxi(1, ceili(_tuning.min_aim_angle_deg)), mini(179, floori(_tuning.max_aim_angle_deg)) + 1):
		angles.append(angle)
	var full := _full_frames()
	var multiplier := level.thrust_multiplier
	var lowest := _lowest_top
	var highest := _highest_top
	# Per moment: [landings, fails], each filled by its own thread.
	var per_tick: Array = []
	per_tick.resize(ticks.size())
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var tick := ticks[i]
		var feet := Vector2(spot.x, spot.y)
		if spot.box >= 0:
			feet.x = sim.boxes[spot.box].rect_at(tick).position.x + spot.x
		var bounds := ClimbCamera.view_for(feet.y, lowest, highest)
		var landings: Array[Dictionary] = []
		var fails := {}
		for angle in angles:
			for frames in range(1, full + 1):
				var result := sim.fly(feet, angle, frames, multiplier, bounds, false, tick)
				if result.kind != "land" or result.box == spot.own:
					var kind: String = result.kind if result.kind != "land" else "same platform"
					fails[kind] = fails.get(kind, 0) + 1
					continue
				result.erase("path")
				result.angle = angle
				result.frames = frames
				result.launch = tick
				landings.append(result)
		per_tick[i] = [landings, fails], ticks.size(), -1, true, "Level solver")
	WorkerThreadPool.wait_for_group_task_completion(task)
	var all_landings: Array[Dictionary] = []
	var all_fails := {}
	for pair: Array in per_tick:
		all_landings.append_array(pair[0])
		for kind: String in pair[1]:
			all_fails[kind] = all_fails.get(kind, 0) + pair[1][kind]
	return {"landings": all_landings, "fails": all_fails}


## Prints each destination with its timing: the release moments that reach
## it at all, the longest stretch of them in a row (the timing window) and
## the widest hold window at any one moment.
## Like _print_destinations, for the timed search: returns each platform's
## widest hold window at its best release moment.
func _print_timed(by_dest: Dictionary, fail_counts: Dictionary, ticks: Array[int]) -> Dictionary:
	var windows := {}
	var fails: Array[String] = []
	for kind: String in fail_counts:
		if kind != "skid":
			fails.append("%s %d" % [kind, fail_counts[kind]])
	var names := by_dest.keys()
	names.sort()
	var step_ms := roundi(TIMED_STEP_FRAMES / FPS * 1000.0)
	for dest: String in names:
		var hits: Array = by_dest[dest]
		var by_tick := {}
		for hit: Dictionary in hits:
			if not by_tick.has(hit.launch):
				by_tick[hit.launch] = []
			by_tick[hit.launch].append(hit)
		# The widest hold window at each moment, and the best of them.
		var best := {"size": 0, "angle": 0, "from": 0, "to": 0}
		var best_tick := 0
		var good := {}
		for tick: int in by_tick:
			var measured: Array = by_tick[tick].filter(func(hit: Dictionary) -> bool:
				return hit.frames < _full_frames())
			if measured.is_empty():
				continue
			var window := _widest_hold_window(measured)
			if window.size >= 4:
				good[tick] = true
			if window.size > best.size:
				best = window
				best_tick = tick
		var run := _longest_run(by_tick.keys(), ticks)
		var good_run := _longest_run(good.keys(), ticks)
		print("  %-26s %6d shots, at %d of %d release moments; timing window %d ms (%d ms with a hold window of 4+ frames)" % [
				dest, hits.size(), by_tick.size(), ticks.size(), run * step_ms, good_run * step_ms])
		windows[dest] = maxi(best.size, 1)
		if best.size > 0:
			print("  %-26s widest hold window %d frames (%d ms) at %d deg, holds %d-%d, released at %.1f s" % [
					"", best.size, roundi(best.size / FPS * 1000.0), best.angle, best.from, best.to, best_tick / FPS])
	print("  fails and other: %s" % ", ".join(fails))
	return windows


## The most release moments in a row (of `ticks`, which wrap around) that
## are in `hit`.
func _longest_run(hit: Array, ticks: Array[int]) -> int:
	if hit.size() >= ticks.size():
		return ticks.size()
	var best := 0
	var run := 0
	# Twice round, so a run across the wrap counts whole.
	for i in ticks.size() * 2:
		if hit.has(ticks[i % ticks.size()]):
			run += 1
			best = maxi(best, run)
		else:
			run = 0
	return mini(best, ticks.size())


## The box whose top `feet` stand on, -1 for none.
static func _box_under(boxes: Array[ReachSim.Box], feet: Vector2) -> int:
	for i in boxes.size():
		var rect := boxes[i].rect
		if is_equal_approx(rect.position.y, feet.y) and rect.position.x <= feet.x and feet.x <= rect.end.x:
			return i
	return -1


static func _gcd(a: int, b: int) -> int:
	while b != 0:
		var t := b
		b = a % b
		a = t
	return a

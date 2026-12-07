extends SceneTree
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
##   godot --headless --path game --fixed-fps 60 -s res://tools/level_solver/level_solver.gd -- 1 2.3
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
## The next screen of the climb is in place above, as in the game: a landing
## on one of its platforms skips this screen's checkpoint, and one on its exit
## skips that whole screen (both marked in the routes). A layout should keep
## those rare.

## Shots simulated at once (each one its own worker; workers never collide).
const BATCH := 6000
const PLAYER_SCENE := preload("res://player/player.tscn")
const ELEVATOR_SCENE := preload("res://elevator/elevator.tscn")
## A flight still going after this long is reported as stuck.
const MAX_FLIGHT_FRAMES := 900
## Physics frames per second the hold windows are counted in.
const FPS := 60.0

var _tuning := Tuning.current()
## Top of the view at the bottom and at the top of the climb, in the solver's
## frame (INF and -INF where that end of the climb is not built here).
var _lowest_top := INF
var _highest_top := -INF


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main_scene := load("res://main.tscn") as PackedScene
	var main := main_scene.instantiate()
	var sections: Array[Section] = main.sections
	main.free()
	# [section index, level index] pairs, in order.
	var chosen: Array[Vector2i] = []
	for arg in OS.get_cmdline_user_args():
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
	if OS.get_cmdline_user_args().is_empty():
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
	quit()


## Builds level `index` on top of the one before it and searches its routes.
## `arrival`: the section is entered by elevator, whose cabin stays beside
## the first level's start platform as a floor (as main.gd leaves it).
func _solve_level(levels: Array[PackedScene], index: int, arrival: bool) -> void:
	var world := Node2D.new()
	root.add_child(world)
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
	await physics_frame
	print("\n=== Level %d: %s, thrust x%.1f ===" % [index + 1, level.name, level.thrust_multiplier])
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
	var edges: Array[String] = []
	while not spots.is_empty():
		var spot: Dictionary = spots.pop_front()
		var results := await _fire_all(world, level, spot.feet)
		var by_dest := _group(results)
		print("\nFrom %s, feet at (%d, %d):" % [spot.name, spot.feet.x - level.position.x, spot.feet.y - level.position.y])
		_print_destinations(by_dest)
		for dest: String in by_dest:
			if dest.begins_with("fail") or dest == "stuck":
				continue
			edges.append("%s -> %s" % [spot.name.get_slice(" @", 0), dest])
			# Only the level's own platforms lead on; the exit ends the level.
			if dest == exit_name or not dest.begins_with(String(level.name) + "/") or expanded.has(dest):
				continue
			expanded[dest] = true
			for x in _landing_spots(by_dest[dest]):
				spots.append({"name": "%s @x%d" % [dest, x - level.position.x], "feet": Vector2(x, _top_of(level, dest))})
	print("\nRoutes found (from -> to):")
	var unique := {}
	for edge in edges:
		unique[edge] = true
	for edge: String in unique:
		var mark := ""
		if edge.begins_with("Start") and edge.ends_with(exit_name) and _platform_count(level) > 1:
			mark = "   <- skips every platform between"
		elif next and edge.ends_with(_platform_name(next.exit_platform())):
			mark = "   <- skips the whole next screen"
		elif next and edge.get_slice(" -> ", 1).begins_with(String(next.name) + "/"):
			mark = "   <- skips this screen's checkpoint"
		print("  %s%s" % [edge, mark])
	world.queue_free()
	await physics_frame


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
		await physics_frame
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


func _print_destinations(by_dest: Dictionary) -> void:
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
		var measured := hits.filter(func(hit: Dictionary) -> bool: return hit.frames < _full_frames())
		if not measured.is_empty():
			var window := _widest_hold_window(measured)
			print("  %-26s below full: widest hold window %d frames (%d ms) at %d deg, holds %d-%d frames" % [
					"", window.size, roundi(window.size / FPS * 1000.0), window.angle, window.from, window.to])
		var full := hits.filter(func(hit: Dictionary) -> bool: return hit.frames == _full_frames())
		if not full.is_empty():
			print("  %-26s full charge (one frame at the peak): angles %s" % ["", _angle_ranges(full)])
	print("  fails and other: %s" % ", ".join(fails))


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


func _platform_count(level: Level) -> int:
	return level.get_children().filter(func(child: Node) -> bool:
		return child is Platform and not child.deadly).size()


func _platform_name(ground: Node) -> String:
	if ground == null:
		return "nothing"
	return "%s/%s" % [ground.get_parent().name, ground.name]

extends GdUnitTestSuite
## The reach overlay's flight preview (addons/level_reach/reach_sim.gd) must
## land where the real worker lands: the same spread of shots is flown by real
## workers in main.tscn and by the preview, from the first two screens' starts
## of the first section, of the first with fans and of the first with moving
## platforms (the level solver flies those with the preview).
## The preview skips the physics engine's contact margins, so a shot grazing a
## platform's edge may end differently: at most 1 in 100 may.

const MAIN_SCENE := preload("res://main.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const ReachSim := preload("res://addons/level_reach/reach_sim.gd")

var _main: Node


func before_test() -> void:
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)
	# The game's own worker stands on the start: out of the test workers' way.
	(_main.get_node("Player") as Player).collision_layer = 0


func test_the_preview_lands_where_the_real_worker_lands() -> void:
	await _compare_section()


func test_the_preview_is_pushed_by_fans_as_the_real_worker_is() -> void:
	var sections: Array[Section] = _main.sections
	for index in sections.size():
		var has_fans := false
		for level in sections[index].levels:
			var probe := level.instantiate()
			has_fans = has_fans or probe.find_children("*", "Fan", false, false).size() > 0
			probe.free()
		if has_fans:
			_main.enter_section(index)
			await _compare_section()
			return
	fail("No section has fans")


func test_the_preview_meets_moving_platforms_where_the_real_worker_does() -> void:
	var sections: Array[Section] = _main.sections
	for index in sections.size():
		var has_movers := false
		for level in sections[index].levels:
			var probe := level.instantiate()
			has_movers = has_movers or probe.find_children("*", "MovingPlatform", false, false).size() > 0
			probe.free()
		if has_movers:
			_main.enter_section(index)
			# Released while the platforms are on their way, not resting.
			await _compare_section(130)
			return
	fail("No section has moving platforms")


## Flies the shots of the section being climbed both ways and fails on too
## many differences. Moving platforms are where they are `launch_tick`
## physics frames after they were built at the release.
func _compare_section(launch_tick := 0) -> void:
	var screens: Array[Level] = []
	for child in _main.get_children():
		if child is Level and not child.is_queued_for_deletion():
			screens.append(child)
	var platforms: Array[Platform] = []
	var boxes: Array[ReachSim.Box] = []
	var winds: Array[ReachSim.Wind] = []
	for level in screens:
		for child in level.get_children():
			if child is MovingPlatform:
				var mover := child as MovingPlatform
				platforms.append(mover)
				boxes.append(ReachSim.Box.mover(Rect2(level.global_position + mover.home(), mover.size),
						mover.motion()))
			elif child is Platform:
				platforms.append(child)
				boxes.append(ReachSim.Box.new(Rect2(child.global_position, child.size), child.deadly))
			elif child is Fan:
				winds.append(ReachSim.Wind.new((child as Fan).stream_rect(), (child as Fan).push()))
			elif child is Reactor:
				for box: Dictionary in (child as Reactor).preview_boxes():
					platforms.append(null)
					var rect: Rect2 = box.rect
					rect.position += level.global_position
					boxes.append(ReachSim.Box.new(rect, false, box.fail, box.shed))
	var sim := ReachSim.new(Tuning.current(), boxes, winds)
	var shots: Array[Vector3] = []
	for screen in 2:
		for angle in range(20, 161, 6):
			for frames in range(8, sim.full_frames() + 1, 4):
				shots.append(Vector3(screen, angle, frames))
	await get_tree().physics_frame
	var real := await _fly_real(screens, shots, launch_tick)
	var mismatches: Array[String] = []
	for i in shots.size():
		var shot := shots[i]
		var level := screens[int(shot.x)]
		var preview := sim.fly(level.start.global_position, shot.y, int(shot.z),
				level.thrust_multiplier, _view(screens, level), false, launch_tick)
		var landed_on := "nothing"
		if preview.kind == "land":
			landed_on = "%s/%s" % [platforms[preview.box].get_parent().name, platforms[preview.box].name]
		elif preview.kind in ["fall", "wall", "reactor"]:
			landed_on = preview.kind
		if landed_on != real[i]:
			mismatches.append("screen %d, %d deg, %d frames: preview %s, game %s" % [
					shot.x + 1, shot.y, shot.z, landed_on, real[i]])
	assert_int(mismatches.size()).override_failure_message(
			"%d of %d shots differ:\n%s" % [mismatches.size(), shots.size(), "\n".join(mismatches)]) \
			.is_less_equal(floori(shots.size() / 100.0))


## Flies every shot with a real worker at once (they never collide with each
## other) and returns where each ended: "Level/Platform", "fall" or "wall".
func _fly_real(screens: Array[Level], shots: Array[Vector3], launch_tick: int) -> Array[String]:
	var results: Array[String] = []
	var workers: Array[Player] = []
	for mover in _main.find_children("*", "MovingPlatform", true, false):
		(mover as MovingPlatform).set_time(launch_tick / 60.0)
	for i in shots.size():
		results.append("stuck")
		var shot := shots[i]
		var level := screens[int(shot.x)]
		var worker := PLAYER_SCENE.instantiate() as Player
		for presentation: String in ["Fx", "Sfx", "AimArrow", "ChargeMeter"]:
			worker.get_node(presentation).free()
		worker.collision_layer = 0
		_main.add_child(worker)
		worker.configure(level.thrust_multiplier, _view(screens, level))
		worker.reset(level.start.global_position)
		var index := i
		worker.landed.connect(func(ground: Node) -> void:
			results[index] = "%s/%s" % [ground.get_parent().name, ground.name])
		worker.failed.connect(func(kind: StringName) -> void:
			results[index] = String(kind) if kind in [&"fall", &"reactor"] else "wall")
		worker.launch_now(shot.z / 60.0, shot.y)
		workers.append(worker)
	for frame in 900:
		await get_tree().physics_frame
		if workers.all(func(w: Player) -> bool: return w.state != Player.State.FLYING):
			break
	for worker in workers:
		worker.queue_free()
	return results


## The view a jump from `level`'s Start leaves from, as in the game.
func _view(screens: Array[Level], level: Level) -> Rect2:
	return ClimbCamera.view_for(level.start.global_position.y, screens[0].position.y, screens[-1].position.y)

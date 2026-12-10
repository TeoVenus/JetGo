extends GdUnitTestSuite
## The reactor on Reactor Core screen 1 (docs/GDD.md, Fail; docs/LEVELS.md):
## falling into its pool is the reactor fail, its vessel is never stood on
## (a flight that hits it slides off and falls), and its presentation (the
## plunge, the hum) follows. Run on the real game: main.tscn, level 1, shots
## fired with the real Player flight code.

const MAIN_SCENE := preload("res://main.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
## The most physics frames a flight may spend on the vessel's rim, from its
## first touch to its last.
const RIM_FRAMES := 24

var _main: Node
var _player: Player
var _tuning := Tuning.current()


func before_test() -> void:
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)
	_player = _main.get_node("Player")


func test_shots_from_the_start_fall_into_the_pool_and_never_stand_on_the_vessel() -> void:
	var outcomes := await _fly_from_start()
	var counts := {}
	for outcome: String in outcomes.values():
		counts[outcome] = counts.get(outcome, 0) + 1
	assert_int(counts.get("reactor", 0)).override_failure_message(
			"No shot from the start falls into the pool: %s" % counts).is_greater(0)
	assert_int(counts.get("vessel", 0)).override_failure_message(
			"Shots stood on the reactor's vessel: %s" % counts).is_equal(0)
	assert_int(counts.get("stuck", 0)).override_failure_message(
			"Shots never ended: %s" % counts).is_equal(0)


func test_a_flight_that_hits_the_vessel_bounces_off_it() -> void:
	# Every shot that touched the vessel goes on: it falls, drops into the
	# pool or bounces back onto a platform, never standing on the vessel.
	var outcomes := await _fly_from_start(true)
	var bounced := 0
	for shot: Vector2i in outcomes:
		var outcome: String = outcomes[shot]
		if outcome.begins_with("hit "):
			bounced += 1
			assert_bool(outcome in ["hit fall", "hit reactor", "hit landed"]).override_failure_message(
					"%d deg, %d frames: %s" % [shot.x, shot.y, outcome]).is_true()
	assert_int(bounced).override_failure_message("No shot hit the vessel").is_greater(0)


func test_a_flight_that_lands_on_the_rim_slides_off_fast() -> void:
	# The rim sheds him like a platform's side: he is off it and falling
	# within a moment, not creeping down its slope.
	var contacts := {}
	await _fly_from_start(false, contacts)
	assert_int(contacts.size()).override_failure_message("No shot touched the rim").is_greater(0)
	var longest := 0
	var worst := Vector2i.ZERO
	for shot: Vector2i in contacts:
		var span: Vector2i = contacts[shot]
		if span.y - span.x > longest:
			longest = span.y - span.x
			worst = shot
	assert_int(longest).override_failure_message(
			"%d deg, %d frames stays on the rim %d frames" % [worst.x, worst.y, longest]) \
			.is_less_equal(RIM_FRAMES)


func test_the_plunge_plays_and_clears_on_the_restart() -> void:
	var shot := _first_shot(await _fly_from_start(), "reactor")
	var reactor := _reactor()
	var kinds: Array[StringName] = []
	_player.failed.connect(func(kind: StringName) -> void: kinds.append(kind))
	await _settle()
	_player.launch_now(shot.y / 60.0, shot.x)
	await _until(func() -> bool: return not kinds.is_empty())
	assert_array(kinds).is_equal([&"reactor"])
	assert_int(reactor._plunge).is_not_equal(Reactor.Plunge.NONE)
	# Into the water with a splash, the pool flaring.
	await _until(func() -> bool: return reactor._plunge == Reactor.Plunge.SINKING)
	assert_bool(reactor._flared()).is_true()
	assert_bool((reactor.get_node("PlungeSound") as AudioStreamPlayer).playing).is_true()
	# The restart calms the pool.
	await _until(func() -> bool: return _player.state != Player.State.DEAD)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(reactor._plunge).is_equal(Reactor.Plunge.NONE)


func test_the_hum_is_loudest_by_the_pool_and_dies_out_far_from_it() -> void:
	var loud := Tuning.current().reactor_hum_volume
	assert_float(Reactor.hum_volume_db(0.0, loud)).is_equal_approx(loud, 0.01)
	assert_float(Reactor.hum_volume_db(Reactor.HUM_FAR, loud)).is_equal(Reactor.HUM_SILENT_DB)
	var previous := Reactor.hum_volume_db(0.0, loud)
	for distance in range(10, int(Reactor.HUM_FAR), 10):
		var volume := Reactor.hum_volume_db(distance, loud)
		assert_float(volume).is_less_equal(previous)
		previous = volume


func test_the_pool_ripples_only_inside_its_opening() -> void:
	var reactor := _reactor()
	var first := reactor._frames[0].get_image()
	var source := Reactor.TEXTURE.get_image()
	var changed := 0
	for frame in Reactor.RIPPLE_FRAMES:
		var image := reactor._frames[frame].get_image()
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y) == source.get_pixel(x, y):
					continue
				changed += 1
				var offset := (Vector2(x, y) - Reactor.POOL_CENTER) / Reactor.POOL_RADII
				assert_float(offset.length_squared()).override_failure_message(
						"frame %d changes (%d, %d), outside the pool" % [frame, x, y]).is_less_equal(1.0)
	assert_int(changed).is_greater(0)
	# The rings move: two frames differ.
	assert_bool(first.get_data() == reactor._frames[1].get_image().get_data()).is_false()


# --- Helpers -----------------------------------------------------------------


func _reactor() -> Reactor:
	return _main.find_children("*", "Reactor", true, false)[0] as Reactor


## Flies shots up and to the left from level 1's start, every 2 degrees and
## every 3 frames of hold up to a full charge, each with its own worker, and
## returns how each ended, by Vector2i(angle, frames): "reactor", "fall",
## "wall", "vessel" (stood on it), "landed" (on anything else) or "stuck".
## With `mark_hits`, an ending after touching the vessel gets "hit " in front.
## `contacts` gets, for each shot that touched the vessel in flight,
## Vector2i(the physics frame of its first touch, of its last).
func _fly_from_start(mark_hits := false, contacts := {}) -> Dictionary:
	var level := get_tree().get_first_node_in_group(Level.GROUP) as Level
	var start := level.start.global_position
	var view := ClimbCamera.view_for(start.y, level.position.y, level.position.y)
	var full_frames := ceili(_tuning.charge_time * 60.0)
	var player_layer := _player.collision_layer
	_player.collision_layer = 0
	var outcomes := {}
	var hits := {}
	var workers: Array[Player] = []
	var shots := {}
	for angle in range(92, 181, 2):
		for frames in range(3, full_frames + 1, 3):
			var shot := Vector2i(angle, frames)
			outcomes[shot] = "stuck"
			var worker := PLAYER_SCENE.instantiate() as Player
			for presentation: String in ["Fx", "Sfx", "AimArrow", "ChargeMeter"]:
				worker.get_node(presentation).free()
			worker.collision_layer = 0
			worker.remove_from_group(Player.GROUP)
			_main.add_child(worker)
			worker.configure(level.thrust_multiplier, view)
			worker.reset(start)
			worker.landed.connect(func(ground: Node) -> void:
				var on_vessel := ground != null and ground.is_in_group(Player.NO_LANDING_GROUP)
				outcomes[shot] = "vessel" if on_vessel else "landed")
			worker.failed.connect(func(kind: StringName) -> void:
				outcomes[shot] = String(kind))
			worker.bounced.connect(func(body: Node, _speed: float) -> void:
				if body.is_in_group(Player.NO_LANDING_GROUP):
					hits[shot] = true)
			worker.launch_now(frames / 60.0, angle)
			workers.append(worker)
			shots[worker] = shot
	for frame in 900:
		await get_tree().physics_frame
		for worker in workers:
			if worker.state != Player.State.FLYING:
				continue
			var below := worker.move_and_collide(Vector2.DOWN * 2.0, true)
			if below != null and below.get_collider().is_in_group(Player.NO_LANDING_GROUP):
				var shot: Vector2i = shots[worker]
				var first: int = (contacts[shot] as Vector2i).x if contacts.has(shot) else frame
				contacts[shot] = Vector2i(first, frame)
		if workers.all(func(w: Player) -> bool: return w.state == Player.State.DEAD \
				or w.state == Player.State.IDLE):
			break
	for worker in workers:
		worker.queue_free()
	_player.collision_layer = player_layer
	if mark_hits:
		for shot: Vector2i in hits:
			outcomes[shot] = "hit " + outcomes[shot]
	return outcomes


func _first_shot(outcomes: Dictionary, outcome: String) -> Vector2i:
	for shot: Vector2i in outcomes:
		if outcomes[shot] == outcome:
			return shot
	fail("No shot ends in %s" % outcome)
	return Vector2i.ZERO


## Waits until the worker may charge (landed and settled).
func _settle() -> void:
	await _until(func() -> bool: return _player._ready_to_charge())


func _until(done: Callable, frames := 600) -> void:
	for frame in frames:
		if done.call():
			return
		await get_tree().physics_frame
	fail("Still waiting after %d physics frames" % frames)

extends GdUnitTestSuite
## Crumbling platforms (docs/GDD.md, Crumbling platforms), run on the real
## game: one is added to the first screen of main.tscn. Time runs in physics
## frames, so every result is exact.

## High on the right with nothing under it within the fall line: a break
## there is a fall.
const HIGH := Rect2(528, 112, 64, 24)
## Just over level 1's Step1 (x 480-592, top 252): a break there drops the
## worker onto Step1, where he stands inside the broken platform's place.
const OVER_STEP := Rect2(480, 200, 112, 24)

const MAIN_SCENE := preload("res://main.tscn")
const CRUMBLING_SCENE := preload("res://crumbling_platform/crumbling_platform.tscn")

var _main: Node
var _player: Player
var _tuning := Tuning.current()
var _events: Array[Array] = []


func before_test() -> void:
	_events.clear()
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)
	_player = _main.get_node("Player")
	_player.launched.connect(func(speed: float) -> void: _events.append([&"launched", speed]))
	_player.landed.connect(func(ground: Node) -> void: _events.append([&"landed", ground]))
	_player.failed.connect(func(kind: StringName) -> void: _events.append([&"failed", kind]))


func after_test() -> void:
	_jet(false)


func test_every_jump_fits_in_its_time() -> void:
	# A full charge, the release debounce and the settle after the landing,
	# with a quarter second to spare for the plan.
	var needed := _tuning.charge_time + _tuning.debounce_time + _tuning.land_settle_time + 0.25
	assert_float(_tuning.crumble_time).is_greater_equal(needed)


func test_grit_trickles_off_it_while_it_cracks_and_keeps_falling_when_it_breaks() -> void:
	var crumbling := _add(HIGH)
	await _ticks(2)
	assert_object(crumbling.grit()).is_null()
	crumbling.step_on()
	await _ticks(CrumblingPlatform.GRIT_PERIOD_START + 1)
	assert_object(crumbling.grit()).is_not_null()
	assert_int(crumbling.grit().count()).is_greater(0)
	await _until(func() -> bool: return not crumbling.solid())
	await _ticks(1)
	# The platform is gone; the grit it shook off still falls in view.
	assert_bool(crumbling.visible).is_false()
	assert_int(crumbling.grit().count()).is_greater(0)
	assert_bool(crumbling.grit().is_visible_in_tree()).is_true()


func test_a_landing_starts_it_and_it_breaks_after_its_time_and_he_falls() -> void:
	var crumbling := _add(HIGH)
	assert_that(crumbling.phase).is_equal(CrumblingPlatform.Phase.WHOLE)
	await _drop_onto(crumbling)
	assert_that(_last(&"landed")).is_same(crumbling)
	assert_that(crumbling.phase).is_equal(CrumblingPlatform.Phase.CRACKING)
	# It holds for its whole time, then breaks.
	await _ticks(_frames(_tuning.crumble_time) - 2)
	assert_bool(crumbling.solid()).is_true()
	assert_that(_player.state).is_equal(Player.State.IDLE)
	await _until(func() -> bool: return not crumbling.solid())
	assert_bool(crumbling.visible).is_false()
	# He drops with it and falls out of the view: a fall.
	await _until(func() -> bool: return _player.state == Player.State.FLYING)
	await _until(func() -> bool: return _count(&"failed") > 0)
	assert_that(_last(&"failed")).is_equal(&"fall")


func test_a_charge_on_it_is_lost_when_it_breaks() -> void:
	var crumbling := _add(HIGH)
	await _drop_onto(crumbling)
	await _settle()
	_jet(true)
	await _ticks(2)
	assert_that(_player.state).is_equal(Player.State.CHARGING)
	await _until(func() -> bool: return _player.state == Player.State.FLYING)
	assert_bool(crumbling.solid()).is_false()
	assert_float(_player.charge_seconds).is_equal(0.0)
	_jet(false)
	await _ticks(_frames(_tuning.debounce_time) + 2)
	# Released after the drop: no launch.
	assert_int(_count(&"launched")).is_equal(0)


func test_a_landing_on_one_already_cracking_never_restarts_its_time() -> void:
	var crumbling := _add(HIGH)
	await _drop_onto(crumbling)
	await _ticks(30)
	var ratio := crumbling.crack_ratio()
	crumbling.step_on()
	assert_float(crumbling.crack_ratio()).is_equal(ratio)


func test_it_comes_back_after_its_return_time_but_never_onto_the_worker() -> void:
	var crumbling := _add(OVER_STEP)
	await _drop_onto(crumbling)
	await _until(func() -> bool: return not crumbling.solid())
	# He drops onto Step1, standing where the platform was.
	await _until(func() -> bool: return _count(&"landed") > 1)
	assert_that(_last(&"landed")).is_same(_level().get_node("Step1"))
	await _ticks(_frames(_tuning.crumble_return_time) + 5)
	assert_bool(crumbling.solid()).is_false()
	# Out of its way, it is back.
	_player.reset(_level().start.global_position)
	await _ticks(2)
	assert_bool(crumbling.solid()).is_true()
	assert_bool(crumbling.visible).is_true()
	assert_that(crumbling.phase).is_equal(CrumblingPlatform.Phase.WHOLE)


func test_a_fail_brings_it_back_at_once() -> void:
	var crumbling := _add(HIGH)
	await _drop_onto(crumbling)
	await _until(func() -> bool: return _count(&"failed") > 0)
	await _until(func() -> bool: return _player.state == Player.State.IDLE)
	# Long before its return time.
	assert_bool(crumbling.solid()).is_true()
	assert_bool(crumbling.visible).is_true()
	# And solid again: it holds the worker.
	await _drop_onto(crumbling)
	assert_that(_last(&"landed")).is_same(crumbling)


func _add(rect: Rect2) -> CrumblingPlatform:
	var crumbling := CRUMBLING_SCENE.instantiate() as CrumblingPlatform
	crumbling.position = rect.position
	crumbling.size = rect.size
	_level().add_child(crumbling)
	return crumbling


func _drop_onto(platform: Platform) -> void:
	await _settle()
	var top := platform.global_position + Vector2(platform.size.x / 2, 0)
	_player.reset(top - Vector2(0, 8))
	_player.state = Player.State.FLYING
	await _until(func() -> bool: return _player.state != Player.State.FLYING)


func _level() -> Level:
	return get_tree().get_first_node_in_group(Level.GROUP)


func _jet(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"jet"
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _settle() -> void:
	await _ticks(_frames(_tuning.land_settle_time) + 2)


func _until(done: Callable) -> void:
	for i in 600:
		if done.call():
			return
		await get_tree().physics_frame
	fail("Still waiting after 600 physics frames")


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)


func _count(signal_name: StringName) -> int:
	return _events.filter(func(e: Array) -> bool: return e[0] == signal_name).size()


func _last(signal_name: StringName) -> Variant:
	for i in range(_events.size() - 1, -1, -1):
		if _events[i][0] == signal_name:
			return _events[i][1]
	return null

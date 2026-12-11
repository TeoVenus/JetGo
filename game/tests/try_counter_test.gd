extends GdUnitTestSuite
## The try counter (docs/ART.md, UI): four number wheels in the HUD's top-right
## corner. Going up by one (a fail) rolls the wheels that change, with one
## ratchet click, and they come to rest on the new number; any other change
## shows the number at once, silently. Time runs in physics frames, so every
## result is exact.

const COUNTER_SCRIPT := preload("res://ui/try_counter/try_counter.gd")
const MAIN_SCENE := preload("res://main.tscn")

var _tuning := Tuning.current()


func _counter() -> TryCounter:
	var counter: TryCounter = auto_free(COUNTER_SCRIPT.new())
	add_child(counter)
	return counter


func test_a_try_more_rolls_the_ones_wheel_with_one_click_and_it_settles() -> void:
	var counter := _counter()
	assert_str(counter.digits()).is_equal("0001")
	counter.value = 2
	assert_bool(counter.is_rolling()).is_true()
	assert_bool(counter.sound().playing).is_true()
	assert_float(counter.sound().volume_db).is_equal(_tuning.try_counter_volume)
	await _ticks(floori(_frames(_tuning.try_counter_roll_time) / 2.0))
	assert_float(_wheel(counter, 3).turn).is_greater(0.0)
	assert_float(_wheel(counter, 2).turn).is_equal(0.0)
	await _ticks(floori(_frames(_tuning.try_counter_roll_time) / 2.0) + 3)
	counter.sound().stop()
	assert_bool(counter.is_rolling()).is_false()
	assert_str(counter.digits()).is_equal("0002")
	for index in TryCounter.WHEELS:
		assert_float(_wheel(counter, index).turn).is_equal(0.0)
	assert_int(_wheel(counter, 3).digit).is_equal(2)


func test_a_carry_rolls_every_wheel_that_changes_together() -> void:
	var counter := _counter()
	counter.value = 99
	assert_bool(counter.is_rolling()).is_false()
	counter.value = 100
	await _ticks(floori(_frames(_tuning.try_counter_roll_time) / 2.0))
	counter.sound().stop()
	assert_float(_wheel(counter, 0).turn).is_equal(0.0)
	for index in [1, 2, 3]:
		assert_float(_wheel(counter, index).turn).is_greater(0.0)
	await _ticks(_frames(_tuning.try_counter_roll_time) + 3)
	assert_str(counter.digits()).is_equal("0100")
	assert_int(_wheel(counter, 1).digit).is_equal(1)


func test_any_other_change_shows_the_number_at_once_silently() -> void:
	var counter := _counter()
	counter.value = 37
	assert_bool(counter.is_rolling()).is_false()
	assert_bool(counter.sound().playing).is_false()
	assert_str(counter.digits()).is_equal("0037")
	counter.value = 1
	assert_bool(counter.is_rolling()).is_false()
	assert_str(counter.digits()).is_equal("0001")
	counter.value = 12345
	assert_str(counter.digits()).is_equal("9999")


func test_a_fail_in_the_game_rolls_the_counter_as_it_happens() -> void:
	var main: Node = auto_free(MAIN_SCENE.instantiate())
	main.menus = false
	add_child(main)
	var player: Player = main.get_node("Player")
	var counter: TryCounter = main.get_node("HUD/Tries")
	var rolled_on_fail := [false]
	player.failed.connect(func(_kind: StringName) -> void:
		rolled_on_fail[0] = counter.is_rolling(), CONNECT_DEFERRED)
	await _ticks(_frames(_tuning.land_settle_time) + 5)
	# A full-power burst straight down: a slam.
	player.launch_now(_tuning.charge_time, -90.0)
	await _until(func() -> bool: return player.state == Player.State.DEAD)
	await _ticks(1)
	assert_bool(rolled_on_fail[0]).is_true()
	assert_str(counter.digits()).is_equal("0002")
	counter.sound().stop()


func _wheel(counter: TryCounter, index: int) -> TryCounter.Wheel:
	return counter.get_node("Wheel%d" % index)


## Waits until `done` is true, failing after a minute of game time.
func _until(done: Callable) -> void:
	for i in Engine.physics_ticks_per_second * 60:
		if done.call():
			return
		await get_tree().physics_frame
	fail("timed out")


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)

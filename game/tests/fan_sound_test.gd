extends GdUnitTestSuite
## The fans' air (docs/AUDIO.md, Fan) on the real game: silent until the
## first input (AudioGate), then every fan's loop plays, louder the closer
## the worker is to its stream, a strong fan a little louder than a weak one.

const MAIN_SCENE := preload("res://main.tscn")
## Cooling and Ventilation, the first section with fans.
const COOLING := 1

var _main: Node


func before_test() -> void:
	AudioGate.is_open = false
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)


func after_test() -> void:
	AudioGate.is_open = false


func test_the_air_is_loudest_by_its_stream_and_dies_out_far_from_it() -> void:
	var loud := -20.0
	assert_float(MachinerySound.volume_db(0.0, loud)).is_equal_approx(loud, 0.01)
	assert_float(MachinerySound.volume_db(MachinerySound.NEAR, loud)).is_equal_approx(loud, 0.01)
	assert_float(MachinerySound.volume_db(MachinerySound.FAR, loud)).is_equal(MachinerySound.SILENT_DB)
	var previous := MachinerySound.volume_db(0.0, loud)
	for distance in range(10, int(MachinerySound.FAR), 10):
		var volume := MachinerySound.volume_db(distance, loud)
		assert_float(volume).is_less_equal(previous)
		previous = volume


func test_the_distance_is_to_the_nearest_point_of_the_stream() -> void:
	var fan: Fan = auto_free(Fan.new())
	fan.position = Vector2(100, 50)
	fan.size = Vector2(64, 160)
	assert_float(fan.distance_to_stream(Vector2(120, 100))).is_equal(0.0)
	assert_float(fan.distance_to_stream(Vector2(184, 100))).is_equal(20.0)
	assert_float(fan.distance_to_stream(Vector2(164, 0))).is_equal(50.0)


func test_fans_stay_silent_until_the_first_input_then_all_play() -> void:
	_main.enter_section(COOLING)
	await get_tree().process_frame
	var fans := _fans()
	assert_int(fans.size()).is_greater(1)
	for fan in fans:
		assert_bool(fan.sound().playing).is_false()
	_jet(true)
	_jet(false)
	await get_tree().process_frame
	assert_bool(AudioGate.is_open).is_true()
	for fan in fans:
		var heard := fan.sound().playing or fan.sound().stream_paused
		assert_bool(heard).is_true()
		var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
		var expected := MachinerySound.volume_db(fan.distance_to_stream(player.global_position), fan.loud_db())
		assert_float(fan.sound().volume_db).is_equal_approx(expected, 0.01)


func test_a_fan_that_comes_into_play_after_the_first_input_starts_at_once() -> void:
	_jet(true)
	_jet(false)
	await get_tree().process_frame
	_main.enter_section(COOLING)
	await get_tree().process_frame
	var fans := _fans()
	assert_int(fans.size()).is_greater(1)
	for fan in fans:
		assert_bool(fan.sound().playing or fan.sound().stream_paused).is_true()


# On the web, every write of stream_paused restarts the loop as a new browser
# audio node, and the nodes pile up (gigabytes within minutes): a fan pauses
# or resumes its air only when that changes, never every frame.
func test_a_fan_writes_its_pause_only_when_it_changes() -> void:
	_main.enter_section(COOLING)
	_jet(true)
	_jet(false)
	for i in 60:
		await get_tree().process_frame
	var fans := _fans()
	assert_int(fans.size()).is_greater(1)
	for fan in fans:
		assert_int(fan.pause_writes()).is_less_equal(1)


# On the web, a looping sound started partway restarts every loop from that
# point (Godot's web samples), so a fan would only play its loop's tail: the
# air starts at the beginning of its loop.
func test_a_fan_starts_its_air_at_the_beginning_of_its_loop() -> void:
	_main.enter_section(COOLING)
	await get_tree().process_frame
	_jet(true)
	_jet(false)
	await get_tree().process_frame
	var fans := _fans()
	assert_int(fans.size()).is_greater(1)
	for fan in fans:
		assert_float(fan.sound().get_playback_position()).is_less(0.1)


func test_small_fans_breathe_and_strong_fans_and_wall_vents_rumble() -> void:
	_main.enter_section(COOLING)
	await get_tree().process_frame
	var tuning := Tuning.current()
	var kinds := {}
	for fan in _fans():
		var rumbles := fan.strong or fan.wall_vent
		var expected := Fan.SOUND_STRONG if rumbles else Fan.SOUND_WEAK
		assert_object(fan.sound().stream).is_same(expected)
		var level := tuning.fan_weak_volume
		if fan.wall_vent:
			level = tuning.fan_wall_vent_volume
		elif fan.strong:
			level = tuning.fan_strong_volume
		assert_float(fan.loud_db()).is_equal(level)
		kinds["wall_vent" if fan.wall_vent else ("strong" if fan.strong else "weak")] = true
	assert_int(kinds.size()).is_equal(3)


func test_a_level_changed_on_the_sound_board_is_heard_at_once() -> void:
	var tuning := Tuning.current()
	var saved := tuning.fan_weak_volume
	_main.enter_section(COOLING)
	_jet(true)
	_jet(false)
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	var fan: Fan = null
	for candidate in _fans():
		if candidate.strong or candidate.wall_vent:
			continue
		if fan == null or candidate.distance_to_stream(player.global_position) \
				< fan.distance_to_stream(player.global_position):
			fan = candidate
	tuning.fan_weak_volume = saved - 6.0
	await get_tree().process_frame
	var heard := fan.sound().volume_db
	var expected := MachinerySound.volume_db(fan.distance_to_stream(player.global_position), saved - 6.0)
	tuning.fan_weak_volume = saved
	assert_float(expected).is_greater(MachinerySound.SILENT_DB)
	assert_float(heard).is_equal_approx(expected, 0.01)


func _fans() -> Array[Fan]:
	var fans: Array[Fan] = []
	for node in _main.find_children("*", "Node2D", true, false):
		if node is Fan:
			fans.append(node as Fan)
	return fans


func _jet(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"jet"
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

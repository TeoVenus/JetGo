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
	add_child(_main)


func after_test() -> void:
	AudioGate.is_open = false


func test_the_air_is_loudest_by_its_stream_and_dies_out_far_from_it() -> void:
	assert_float(Fan.sound_volume_db(0.0, false)).is_equal_approx(Fan.SOUND_LOUD_DB, 0.01)
	assert_float(Fan.sound_volume_db(Fan.SOUND_NEAR, false)).is_equal_approx(Fan.SOUND_LOUD_DB, 0.01)
	assert_float(Fan.sound_volume_db(Fan.SOUND_FAR, true)).is_equal(Fan.SOUND_SILENT_DB)
	var previous := Fan.sound_volume_db(0.0, false)
	for distance in range(10, int(Fan.SOUND_FAR), 10):
		var volume := Fan.sound_volume_db(distance, false)
		assert_float(volume).is_less_equal(previous)
		assert_float(Fan.sound_volume_db(distance, true)).is_greater_equal(volume)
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
		var expected := Fan.sound_volume_db(fan.distance_to_stream(player.global_position), fan.strong)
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


func test_strong_and_weak_fans_have_their_own_air() -> void:
	_main.enter_section(COOLING)
	await get_tree().process_frame
	var strong_seen := false
	var weak_seen := false
	for fan in _fans():
		var expected := Fan.SOUND_STRONG if fan.strong else Fan.SOUND_WEAK
		assert_object(fan.sound().stream).is_same(expected)
		strong_seen = strong_seen or fan.strong
		weak_seen = weak_seen or not fan.strong
	assert_bool(strong_seen and weak_seen).is_true()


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

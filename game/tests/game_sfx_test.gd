extends GdUnitTestSuite
## The climb's moment sounds (docs/AUDIO.md) on the real game: the checkpoint
## clack, the level complete whistle, the section sting, the elevator's doors, motor and arrival, and the worker's teeter
## and slam. Each plays at its moment and only there; the ones that come
## without an input of their own wait for the first input (AudioGate).

const MAIN_SCENE := preload("res://main.tscn")

var _main: Node
var _player: Player
var _sfx: GameSfx
var _player_sfx: PlayerSfx
var _tuning := Tuning.current()
## How often each of the rules node's moments came: signal name to count.
var _moments := {}


func before_test() -> void:
	AudioGate.is_open = false
	_moments.clear()
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)
	_player = _main.get_node("Player")
	_sfx = _main.get_node("Sfx")
	_player_sfx = _player.get_node("Sfx")
	for moment: StringName in [&"checkpoint_reached", &"section_completed"]:
		_moments[moment] = 0
		_main.connect(moment, func() -> void: _moments[moment] += 1)


func after_test() -> void:
	AudioGate.is_open = false
	_jet(false)


func test_landing_on_a_checkpoint_clacks_once_and_plays_no_jingle() -> void:
	AudioGate.is_open = true
	var screens := _levels_in_play()
	assert_bool(screens[0].checkpoint).is_true()
	await _drop_onto(screens[0].exit_platform())
	assert_int(_moments[&"checkpoint_reached"]).is_equal(1)
	assert_bool(_sfx.checkpoint_player().playing).is_true()
	assert_float(_sfx.checkpoint_player().volume_db).is_equal(_tuning.checkpoint_volume)
	assert_bool(_sfx.level_complete_player().playing).is_false()
	# Landing on it again is no new checkpoint.
	await _ticks(_frames(_sfx.checkpoint_player().stream.get_length()) + 2)
	await _drop_onto(screens[0].exit_platform())
	assert_int(_moments[&"checkpoint_reached"]).is_equal(1)
	assert_bool(_sfx.checkpoint_player().playing).is_false()


func test_the_top_of_a_section_plays_the_jingle_then_the_elevator_rides_to_the_sting() -> void:
	AudioGate.is_open = true
	var top := _levels_in_play()[-1].exit_platform()
	var exit := top.find_children("*", "Elevator", false, false)[0] as Elevator
	await _drop_onto(top)
	assert_int(_moments[&"section_completed"]).is_equal(1)
	assert_int(_moments[&"checkpoint_reached"]).is_equal(0)
	assert_bool(_sfx.level_complete_player().playing).is_true()
	assert_bool(_sfx.checkpoint_player().playing).is_false()
	# The doors shut with their rattle, then the motor drones as it rises.
	await _until(func() -> bool: return exit.doors_player().playing)
	assert_bool(exit.motor_player().playing).is_false()
	await _until(func() -> bool: return exit.motor_player().playing)
	assert_float(exit.doors_open).is_equal(0.0)
	# The next section: its sting, a step higher, and the arrival's motor,
	# thunk and doors.
	await _until(func() -> bool: return _main.current_section() == _main.sections[1])
	assert_bool(_sfx.section_title_player().playing).is_true()
	assert_float(_sfx.section_title_player().pitch_scale) \
			.is_equal_approx(pow(2.0, GameSfx.SECTION_TITLE_STEP_SEMITONES / 12.0), 0.0001)
	var arrival := _levels_in_play()[0].find_children("*", "Elevator", true, false)[0] as Elevator
	await _until(func() -> bool: return arrival.motor_player().playing)
	await _until(func() -> bool: return arrival.arrive_player().playing)
	assert_float(arrival.doors_open).is_equal(0.0)
	await _until(func() -> bool: return arrival.doors_player().playing)
	# The motor dies away once the cabin has stopped.
	await _ticks(_frames(Elevator.MOTOR_FADE_OUT) + 2)
	assert_bool(arrival.motor_player().playing).is_false()


func test_the_elevator_and_the_sting_stay_silent_before_the_first_input() -> void:
	var top := _levels_in_play()[-1].exit_platform()
	var exit := top.find_children("*", "Elevator", false, false)[0] as Elevator
	await _drop_onto(top)
	# Until the exit cabin is freed with its section.
	while is_instance_valid(exit) and not exit.is_queued_for_deletion():
		assert_bool(exit.doors_player().playing or exit.motor_player().playing).is_false()
		await get_tree().physics_frame
	await _until(func() -> bool: return _main.current_section() == _main.sections[1])
	assert_bool(_sfx.section_title_player().playing).is_false()


func test_the_game_starts_with_no_sting_before_any_input() -> void:
	assert_bool(_sfx.section_title_player().playing).is_false()


func test_a_near_miss_plays_the_teeter_and_a_charge_cuts_it_short() -> void:
	var teeter: AudioStreamPlayer = _player.get_node("Sfx/Teeter")
	var ground := _start_floor()
	_player.reset(Vector2(ground.global_position.x + ground.size.x, ground.global_position.y))
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.2, 90.0)  # a hop straight up
	await _until(func() -> bool: return teeter.playing)
	assert_float(teeter.volume_db).is_equal(_tuning.teeter_volume)
	await _settle()
	_jet(true)
	await _ticks(2)
	assert_bool(teeter.playing).is_false()


func test_a_landing_away_from_the_edges_plays_no_teeter() -> void:
	var teeter: AudioStreamPlayer = _player.get_node("Sfx/Teeter")
	var ground := _start_floor()
	var edge := ground.global_position.x + ground.size.x
	_player.reset(Vector2(edge - _tuning.teeter_edge_distance - 1.0, ground.global_position.y))
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.2, 90.0)
	for i in _frames(1.5):
		assert_bool(teeter.playing).is_false()
		await get_tree().physics_frame


func test_a_slam_plays_its_thud_and_skid() -> void:
	var slam: AudioStreamPlayer = _player.get_node("Sfx/Slam")
	await _settle()
	_player.launch_now(_tuning.charge_time, -90.0)
	await _ticks(1)
	assert_bool(slam.playing).is_true()
	assert_float(slam.volume_db).is_equal(_tuning.slam_volume)


func _levels_in_play() -> Array[Level]:
	var levels: Array[Level] = []
	for child in _main.get_children():
		if child is Level and not child.is_queued_for_deletion():
			levels.append(child)
	levels.sort_custom(func(a: Level, b: Level) -> bool: return a.position.y > b.position.y)
	return levels


## The platform under the first screen's Start marker.
func _start_floor() -> Platform:
	var level := _levels_in_play()[0]
	var start := level.start.global_position
	for child in level.get_children():
		var platform := child as Platform
		if platform != null and is_equal_approx(platform.global_position.y, start.y) \
				and platform.global_position.x <= start.x \
				and start.x <= platform.global_position.x + platform.size.x:
			return platform
	return null


## Drops the worker from just above the middle of `platform` onto it.
func _drop_onto(platform: Platform) -> void:
	await _settle()
	var top := platform.global_position + Vector2(platform.size.x / 2, 0)
	_player.reset(top - Vector2(0, 8))
	_player.state = Player.State.FLYING
	await _until(func() -> bool: return _player.state != Player.State.FLYING)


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
	for i in 900:
		if done.call():
			return
		await get_tree().physics_frame
	fail("Still waiting after 900 physics frames")


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)

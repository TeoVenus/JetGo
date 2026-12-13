extends GdUnitTestSuite
## A crumbling platform's break (docs/AUDIO.md, Crumbling platform), run on
## the real game: one is added to the first screen of main.tscn. Silent until
## the first input, quiet while it cracks, then one break sound the moment it
## breaks (also with the worker elsewhere), never the same variant twice in a
## row.

## High on the right, away from the worker.
const HIGH := Rect2(528, 112, 64, 24)

const MAIN_SCENE := preload("res://main.tscn")
const CRUMBLING_SCENE := preload("res://crumbling_platform/crumbling_platform.tscn")

var _main: Node


func before_test() -> void:
	AudioGate.is_open = false
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)


func after_test() -> void:
	AudioGate.is_open = false


func test_it_stays_silent_until_the_first_input() -> void:
	var sound := await _add_crumbling()
	var crumbling := sound.get_parent() as CrumblingPlatform
	crumbling.step_on()
	await _until_broken(crumbling)
	assert_bool(sound.break_player().playing).is_false()


func test_it_is_quiet_while_it_cracks_and_sounds_once_as_it_breaks() -> void:
	var sound := await _add_crumbling()
	var crumbling := sound.get_parent() as CrumblingPlatform
	# As after the first input (AudioGate's own test: tests/fan_sound_test.gd).
	AudioGate.is_open = true
	var breaks := [0]
	crumbling.broke.connect(func() -> void: breaks[0] += 1)
	crumbling.step_on()
	await get_tree().physics_frame
	assert_bool(sound.break_player().playing).is_false()
	await _until_broken(crumbling)
	assert_int(breaks[0]).is_equal(1)
	assert_bool(sound.break_player().playing).is_true()
	assert_float(sound.break_player().volume_db).is_equal(Tuning.current().crumble_break_volume)
	# Coming back whole makes no sound.
	sound.break_player().stop()
	crumbling.restore()
	await get_tree().physics_frame
	assert_bool(sound.break_player().playing).is_false()


func test_it_never_breaks_with_the_same_variant_twice_in_a_row() -> void:
	var sound := await _add_crumbling()
	var crumbling := sound.get_parent() as CrumblingPlatform
	AudioGate.is_open = true
	# The picks are random (presentation only): seeded, so the test is exact.
	seed(7)
	var heard: Array[AudioStream] = []
	for i in 9:
		crumbling.restore()
		crumbling.step_on()
		await _until_broken(crumbling)
		heard.append(sound.break_player().stream)
	for i in range(1, heard.size()):
		assert_object(heard[i]).is_not_same(heard[i - 1])
	for variant in CrumbleSound.BREAKS:
		assert_bool(heard.has(variant)).is_true()


## A crumbling platform added to the first screen; returns its sound.
func _add_crumbling() -> CrumbleSound:
	var crumbling: CrumblingPlatform = CRUMBLING_SCENE.instantiate()
	crumbling.position = HIGH.position
	crumbling.size = HIGH.size
	(get_tree().get_first_node_in_group(Level.GROUP) as Level).add_child(crumbling)
	await get_tree().physics_frame
	var sound := crumbling.get_node_or_null(^"Sound") as CrumbleSound
	assert_object(sound).is_not_null()
	return sound


func _until_broken(crumbling: CrumblingPlatform) -> void:
	var frames := roundi(Tuning.current().crumble_time * Engine.physics_ticks_per_second) + 2
	for i in frames:
		if not crumbling.solid():
			return
		await get_tree().physics_frame
	assert_bool(crumbling.solid()).is_false()

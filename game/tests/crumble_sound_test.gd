extends GdUnitTestSuite
## A crumbling platform's crack (docs/AUDIO.md, Crumbling platform), run on
## the real game: one is added to the first screen of main.tscn. Silent until
## the first input, then one crack each time a landing starts its countdown,
## never the same variant twice in a row.

## High on the right, out of the worker's way.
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
	(sound.get_parent() as CrumblingPlatform).step_on()
	await get_tree().physics_frame
	assert_bool(sound.crack_player().playing).is_false()


func test_it_cracks_once_when_a_landing_starts_its_countdown() -> void:
	var sound := await _add_crumbling()
	var crumbling := sound.get_parent() as CrumblingPlatform
	# As after the first input (AudioGate's own test: tests/fan_sound_test.gd).
	AudioGate.is_open = true
	crumbling.step_on()
	assert_bool(sound.crack_player().playing).is_true()
	assert_float(sound.crack_player().volume_db).is_equal(Tuning.current().crumble_crack_volume)
	var crack := sound.crack_player().stream
	# A second landing while it cracks changes nothing: no second crack.
	sound.crack_player().stop()
	crumbling.step_on()
	assert_bool(sound.crack_player().playing).is_false()
	assert_object(sound.crack_player().stream).is_same(crack)


func test_it_never_cracks_with_the_same_variant_twice_in_a_row() -> void:
	var sound := await _add_crumbling()
	var crumbling := sound.get_parent() as CrumblingPlatform
	AudioGate.is_open = true
	# The picks are random (presentation only): seeded, so the test is exact.
	seed(7)
	var heard: Array[AudioStream] = []
	for i in 12:
		crumbling.restore()
		crumbling.step_on()
		heard.append(sound.crack_player().stream)
	for i in range(1, heard.size()):
		assert_object(heard[i]).is_not_same(heard[i - 1])
	for variant in CrumbleSound.CRACKS:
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

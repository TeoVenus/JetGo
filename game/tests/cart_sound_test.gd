extends GdUnitTestSuite
## A rail cart's sounds (docs/AUDIO.md, Rail cart) on the real game: silent
## until the first input, then a rumble while the cart slides that fades out
## when it stops, and one clunk each time it reaches an end of its rail.

const MAIN_SCENE := preload("res://main.tscn")
## The Control Room, the first section with rail carts.
const CONTROL_ROOM := 2

var _main: Node
var _clunks := 0


func before_test() -> void:
	AudioGate.is_open = false
	_clunks = 0
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)


func after_test() -> void:
	AudioGate.is_open = false


func test_a_cart_waits_slides_out_waits_and_slides_back() -> void:
	var cart: MovingPlatform = auto_free(MovingPlatform.new())
	cart.travel = 128.0
	cart.speed = 40.0
	cart.pause = 1.0
	# 3.2 s each way, 1 s at each end.
	assert_int(cart.leg_at(0.5)).is_equal(MovingPlatform.Leg.HOME)
	assert_int(cart.leg_at(1.5)).is_equal(MovingPlatform.Leg.OUT)
	assert_int(cart.leg_at(4.5)).is_equal(MovingPlatform.Leg.FAR)
	assert_int(cart.leg_at(6.0)).is_equal(MovingPlatform.Leg.BACK)
	assert_int(cart.leg_at(8.5)).is_equal(MovingPlatform.Leg.HOME)
	cart.delay = 1.0
	assert_int(cart.leg_at(0.5)).is_equal(MovingPlatform.Leg.OUT)
	cart.pause = 0.0
	cart.delay = 0.0
	assert_int(cart.leg_at(0.0)).is_equal(MovingPlatform.Leg.OUT)
	assert_int(cart.leg_at(3.3)).is_equal(MovingPlatform.Leg.BACK)


func test_carts_stay_silent_until_the_first_input() -> void:
	var sound := await _nearest_cart_sound()
	var cart := sound.get_parent() as MovingPlatform
	cart.set_time(cart.pause + absf(cart.travel) / cart.speed - 0.2)
	await _physics_frames(30)
	assert_int(_clunks).is_equal(0)
	assert_bool(sound.rumble_player().playing).is_false()
	assert_bool(sound.clunk_player().playing).is_false()


func test_a_cart_rumbles_while_it_slides_and_clunks_once_at_the_end() -> void:
	var sound := await _nearest_cart_sound()
	var cart := sound.get_parent() as MovingPlatform
	# As after the first input (AudioGate's own test: tests/fan_sound_test.gd).
	AudioGate.is_open = true
	# A little before it reaches the far end.
	cart.set_time(cart.pause + absf(cart.travel) / cart.speed - 0.3)
	await _physics_frames(12)
	_clunks = 0
	assert_int(cart.leg()).is_equal(MovingPlatform.Leg.OUT)
	assert_bool(sound.rumble_player().playing).is_true()
	var level := MachinerySound.volume_db(sound.worker_distance(), Tuning.current().cart_roll_volume)
	assert_float(level).is_greater(MachinerySound.SILENT_DB)
	assert_float(sound.rumble_player().volume_db).is_equal_approx(level, 0.01)
	await _physics_frames(12)
	assert_int(cart.leg()).is_equal(MovingPlatform.Leg.FAR)
	assert_int(_clunks).is_equal(1)
	assert_bool(sound.clunk_player().playing).is_true()
	var frames := ceili(CartSound.FADE_OUT * Engine.physics_ticks_per_second) + 2
	await _physics_frames(frames)
	assert_bool(sound.rumble_player().playing).is_false()
	assert_int(_clunks).is_equal(1)


func test_a_cart_never_clunks_with_the_same_variant_twice_in_a_row() -> void:
	var sound := await _nearest_cart_sound()
	var cart := sound.get_parent() as MovingPlatform
	AudioGate.is_open = true
	# The picks are random (presentation only): seeded, so the test is exact.
	seed(7)
	var heard: Array[AudioStream] = []
	for i in 12:
		# Back on the way out, a little before the far end: one clunk there.
		cart.set_time(cart.pause + absf(cart.travel) / cart.speed - 0.1)
		await _physics_frames(10)
		assert_int(_clunks).is_equal(i + 1)
		heard.append(sound.clunk_player().stream)
	for i in range(1, heard.size()):
		assert_object(heard[i]).is_not_same(heard[i - 1])
	for variant in CartSound.STOPS:
		assert_bool(heard.has(variant)).is_true()


# On the web, a looping sound started partway restarts every loop from that
# point (Godot's web samples): the cart would buzz with its loop's tail. The
# rumble starts at the beginning of its loop.
func test_the_rumble_starts_at_the_beginning_of_its_loop() -> void:
	var sound := await _nearest_cart_sound()
	var cart := sound.get_parent() as MovingPlatform
	AudioGate.is_open = true
	# Just before it sets off from home.
	cart.set_time(cart.pause - 0.05)
	for i in 30:
		await get_tree().physics_frame
		if sound.rumble_player().playing:
			break
	assert_bool(sound.rumble_player().playing).is_true()
	assert_float(sound.rumble_player().get_playback_position()).is_less(0.1)


# Every cart of the section runs at once: one too far to be heard does not
# start its clunk (on the web each one is a new browser audio node), but
# still reports it.
func test_a_cart_too_far_to_be_heard_clunks_without_a_sound() -> void:
	var sound := await _cart_sound(false)
	var cart := sound.get_parent() as MovingPlatform
	assert_float(MachinerySound.volume_db(sound.worker_distance(),
			Tuning.current().cart_stop_volume)).is_equal(MachinerySound.SILENT_DB)
	AudioGate.is_open = true
	cart.set_time(cart.pause + absf(cart.travel) / cart.speed - 0.1)
	await _physics_frames(12)
	assert_int(_clunks).is_equal(1)
	assert_bool(sound.clunk_player().playing).is_false()


## The cart sound of the Control Room's cart nearest the worker, its clunks
## counted.
func _nearest_cart_sound() -> CartSound:
	return await _cart_sound(true)


## The cart sound of the Control Room's cart nearest the worker (or
## farthest), its clunks counted.
func _cart_sound(nearest: bool) -> CartSound:
	_main.enter_section(CONTROL_ROOM)
	await get_tree().process_frame
	var picked: CartSound = null
	for node in _main.find_children("*", "Node", true, false):
		var sound := node as CartSound
		if sound != null and (picked == null
				or (sound.worker_distance() < picked.worker_distance()) == nearest):
			picked = sound
	assert_object(picked).is_not_null()
	picked.clunked.connect(func() -> void: _clunks += 1)
	return picked


func _physics_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

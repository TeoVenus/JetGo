extends GdUnitTestSuite
## Moving platforms (docs/GDD.md, Moving platforms), run on the real game:
## one is added to the first screen of main.tscn, high on its right where
## nothing else stands. Time runs in physics frames, so every result is exact.

## Where the test platform starts: clear of the first screens' platforms,
## with room to slide right.
const HOME := Vector2(480, 112)

const MAIN_SCENE := preload("res://main.tscn")
const MOVER_SCENE := preload("res://moving_platform/moving_platform.tscn")

var _main: Node
var _player: Player


func before_test() -> void:
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)
	_player = _main.get_node("Player")


func test_it_waits_at_home_slides_waits_at_the_far_end_and_slides_back() -> void:
	var motion := Vector4(96.0, 48.0, 1.0, 0.0)
	# Home for the pause, then 2 s out, a pause at the far end, 2 s back.
	assert_float(MovingPlatform.offset_for(0.0, motion)).is_equal(0.0)
	assert_float(MovingPlatform.offset_for(0.99, motion)).is_equal(0.0)
	assert_float(MovingPlatform.offset_for(2.0, motion)).is_equal(48.0)
	assert_float(MovingPlatform.offset_for(3.0, motion)).is_equal(96.0)
	assert_float(MovingPlatform.offset_for(3.99, motion)).is_equal(96.0)
	assert_float(MovingPlatform.offset_for(5.0, motion)).is_equal(48.0)
	assert_float(MovingPlatform.offset_for(6.0, motion)).is_equal(0.0)
	# And again, forever.
	assert_float(MovingPlatform.offset_for(8.0, motion)).is_equal(48.0)
	# Leftward travel mirrors it; a delay starts it further into its cycle.
	assert_float(MovingPlatform.offset_for(2.0, Vector4(-96.0, 48.0, 1.0, 0.0))).is_equal(-48.0)
	assert_float(MovingPlatform.offset_for(0.0, Vector4(96.0, 48.0, 1.0, 2.0))).is_equal(48.0)


func test_it_moves_on_whole_pixels_frame_by_frame() -> void:
	var mover := _add_mover(HOME, 48.0, 40.0, 0.0)
	var home := mover.position
	for frame in 60:
		await get_tree().physics_frame
		assert_float(mover.position.x).is_equal(roundf(mover.position.x))
		assert_float(mover.position.y).is_equal(home.y)
		assert_float(mover.position.x - home.x).is_equal(mover.offset_at(mover.time()))
	# 40 px/s for 1 s.
	assert_float(mover.position.x - home.x).is_equal_approx(40.0, 1.0)


func test_a_worker_standing_on_it_rides_along() -> void:
	var mover := _add_mover(HOME, 48.0, 40.0, 0.0)
	await get_tree().physics_frame
	var start_x := mover.global_position.x
	_player.reset(mover.global_position + Vector2(32, 0))
	var offset := _player.global_position.x - mover.global_position.x
	for frame in 60:
		await get_tree().physics_frame
		assert_float(_player.global_position.x - mover.global_position.x).is_equal(offset)
	assert_float(mover.global_position.x - start_x).is_greater(30.0)
	assert_that(_player.state).is_equal(Player.State.IDLE)


func test_a_flight_lands_on_it_where_it_is_and_rides_on() -> void:
	var mover := _add_mover(HOME, 48.0, 40.0, 0.0)
	await get_tree().physics_frame
	var landed: Array[Node] = []
	_player.landed.connect(func(ground: Node) -> void: landed.append(ground))
	# Dropped onto it while it moves.
	_player.reset(mover.global_position + Vector2(32, -8))
	_player.state = Player.State.FLYING
	for frame in 60:
		await get_tree().physics_frame
		if not landed.is_empty():
			break
	assert_array(landed).contains_exactly([mover])
	var offset := _player.global_position.x - mover.global_position.x
	for frame in 30:
		await get_tree().physics_frame
	assert_float(_player.global_position.x - mover.global_position.x).is_equal(offset)


func test_a_jump_from_it_flies_as_from_a_still_platform() -> void:
	var mover := _add_mover(HOME, 48.0, 40.0, 0.0)
	await get_tree().physics_frame
	# The same jump from it while it moves, then while it is held still.
	var paths: Array[PackedVector2Array] = []
	for moving: bool in [true, false]:
		mover.set_physics_process(moving)
		mover.moved = Vector2.ZERO
		_player.reset(mover.global_position + Vector2(32, 0))
		for frame in 10:
			await get_tree().physics_frame
		var origin := _player.global_position
		_player.launch_now(0.4, 80.0)
		var path := PackedVector2Array()
		for frame in 20:
			await get_tree().physics_frame
			path.append(_player.global_position - origin)
		paths.append(path)
		if moving:
			assert_float(mover.global_position.x).is_not_equal(HOME.x)
	assert_that(paths[0]).is_equal(paths[1])


func test_no_moving_platform_carries_the_worker_into_an_electric_wall() -> void:
	# Its whole way stays far enough from both walls that the worker's drawn
	# body, standing on either end, never touches the fence.
	var margin := Level.WALL_WIDTH + Player.HURT_BACK + Player.SIZE.x / 2.0
	var sections: Array[Section] = _main.sections
	for section in sections:
		for scene in section.levels:
			var level: Node = auto_free(scene.instantiate())
			for mover: MovingPlatform in level.find_children("*", "MovingPlatform", false, false):
				var left := mover.position.x + minf(0.0, mover.travel)
				var right := mover.position.x + maxf(0.0, mover.travel) + mover.size.x
				assert_float(left).override_failure_message("%s/%s: its way starts at x %d" % [
						scene.resource_path, mover.name, left]).is_greater_equal(margin)
				assert_float(right).override_failure_message("%s/%s: its way ends at x %d" % [
						scene.resource_path, mover.name, right]).is_less_equal(Level.SIZE.x - margin)


func test_the_moving_platforms_of_a_screen_share_one_cycle() -> void:
	# One rhythm per screen to read, and the level solver covers every
	# moment of it (only `delay` sets them apart).
	var sections: Array[Section] = _main.sections
	for section in sections:
		for scene in section.levels:
			var level: Node = auto_free(scene.instantiate())
			var cycles := {}
			for mover: MovingPlatform in level.find_children("*", "MovingPlatform", false, false):
				cycles[snappedf(mover.cycle(), 0.001)] = true
			assert_int(cycles.size()).override_failure_message("%s: cycles %s" % [
					scene.resource_path, cycles.keys()]).is_less_equal(1)


## A moving platform on the first screen, home at `at` (level frame), 64x24.
## Drawn as a rail cart exactly its size (docs/ART.md, Moving platform): the
## deck's top row is the brightest thing, end to end, so the whole top reads
## as a place to stand.
func test_it_is_drawn_as_a_cart_its_own_size_with_the_brightest_top() -> void:
	for width in [32, 48, 64, 80]:
		var mover := _add_mover(HOME, 48.0, 40.0, 0.0)
		mover.size = Vector2(width, 24)
		var picture := mover._art_texture.get_image()
		assert_vector(Vector2(picture.get_size())).is_equal(mover.size)
		for x in width:
			assert_that(picture.get_pixel(x, 0)).override_failure_message(
					"%d px cart: its top row is not the brightest at x %d" % [width, x]) 					.is_equal(CartArt.TOP)
		mover.free()


## The wheels turn as it rolls, a quarter turn every QUARTER_TURN px, and
## stand still while it waits.
func test_its_wheels_turn_as_it_rolls() -> void:
	var center := CartArt.wheel_centers(Vector2i(64, 24))[0]
	var marks: Array[Vector2i] = []
	for quarter in 4:
		var mark := CartArt.wheel_mark(center, quarter * CartArt.QUARTER_TURN)
		assert_bool(mark in marks).override_failure_message(
				"quarter turn %d shows the mark where an earlier one did" % quarter).is_false()
		marks.append(mark)
	assert_that(CartArt.wheel_mark(center, 4 * CartArt.QUARTER_TURN)).is_equal(marks[0])
	assert_that(CartArt.wheel_mark(center, CartArt.QUARTER_TURN - 1.0)).is_equal(marks[0])
	# Rolling left turns them back.
	assert_that(CartArt.wheel_mark(center, -1.0)).is_equal(marks[3])


func _add_mover(at: Vector2, travel: float, speed: float, pause: float) -> MovingPlatform:
	var mover := MOVER_SCENE.instantiate() as MovingPlatform
	mover.position = at
	mover.size = Vector2(64, 24)
	mover.travel = travel
	mover.speed = speed
	mover.pause = pause
	_level().add_child(mover)
	return mover


func _level() -> Level:
	return get_tree().get_first_node_in_group(Level.GROUP)

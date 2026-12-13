extends GdUnitTestSuite
## The player's rules from CLAUDE.md ("Game rules that shape code"), run on the
## real game: main.tscn with level 1, `jet` sent as input events the way a
## player sends them. Time runs in physics frames (a fixed 1/60 s each), so
## every result here is exact. Numbers come from the tuning, so retuning never
## breaks a test, only a changed rule does.

const MAIN_SCRIPT := preload("res://main.gd")
const MAIN_SCENE := preload("res://main.tscn")

var _main: Node
var _player: Player
var _tuning := Tuning.current()
## Everything the player reported, in order: [signal name, argument].
var _events: Array[Array] = []


func before_test() -> void:
	_events.clear()
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)
	_player = _main.get_node("Player")
	_player.charge_started.connect(func() -> void: _events.append([&"charge_started", null]))
	_player.launched.connect(func(speed: float) -> void: _events.append([&"launched", speed]))
	_player.landed.connect(func(ground: Node) -> void: _events.append([&"landed", ground]))
	_player.failed.connect(func(kind: StringName) -> void: _events.append([&"failed", kind]))


func after_test() -> void:
	# Never leave `jet` held for the next test.
	_jet(false)


# --- Pure functions ----------------------------------------------------------


func test_charge_curve_runs_from_empty_to_full_and_never_drops() -> void:
	var start := _tuning.charge_start_rate
	var top := _tuning.charge_top_rate
	assert_float(Player.charge_power(0.0, start, top)).is_equal_approx(0.0, 1e-6)
	assert_float(Player.charge_power(1.0, start, top)).is_equal_approx(1.0, 1e-6)
	var previous := 0.0
	for step in range(1, 101):
		var power := Player.charge_power(step / 100.0, start, top)
		assert_float(power).is_greater_equal(previous)
		previous = power


func test_every_tenth_of_the_hold_adds_a_similar_reach() -> void:
	# Reach grows with the square of the power. From a fifth of the hold on,
	# each tenth adds between half and twice an even share, so the meter reads
	# like a ruler and long jumps are no harder to time than short ones.
	var start := _tuning.charge_start_rate
	var top := _tuning.charge_top_rate
	for step in range(2, 10):
		var reach_before := pow(Player.charge_power(step / 10.0, start, top), 2.0)
		var reach_after := pow(Player.charge_power((step + 1) / 10.0, start, top), 2.0)
		assert_float(reach_after - reach_before).is_between(0.05, 0.2)
	# A click still barely nudges the worker.
	assert_float(pow(Player.charge_power(1.0 / 45.0, start, top), 2.0)).is_less(0.01)


func test_aim_points_at_the_cursor_in_whole_degrees() -> void:
	assert_float(Player.aim_angle_toward(Vector2(10, 0), -90, 270)).is_equal(0.0)
	assert_float(Player.aim_angle_toward(Vector2(0, -10), -90, 270)).is_equal(90.0)
	assert_float(Player.aim_angle_toward(Vector2(-10, 0), -90, 270)).is_equal(180.0)
	assert_float(Player.aim_angle_toward(Vector2(10, 10), -90, 270)).is_equal(-45.0)
	assert_float(Player.aim_angle_toward(Vector2(-10, 10), -90, 270)).is_equal(225.0)
	# 45.85 degrees rounds to a whole 46.
	assert_float(Player.aim_angle_toward(Vector2(10, -10.3), -90, 270)).is_equal(46.0)


func test_aim_clamps_to_the_nearer_end_of_the_range() -> void:
	assert_float(Player.aim_angle_toward(Vector2(10, 10), 0, 180)).is_equal(0.0)
	assert_float(Player.aim_angle_toward(Vector2(-10, 10), 0, 180)).is_equal(180.0)


# --- Launch physics ----------------------------------------------------------


func test_the_multiplier_scales_how_far_a_jump_goes() -> void:
	# Distance and height grow with the square of the launch speed, so a x2.0
	# gauge launches sqrt(2) times faster: it flies twice as far and as high.
	await _settle()
	var hold := _tuning.charge_time * 0.6
	var power := Player.charge_power(hold / _tuning.charge_time, _tuning.charge_start_rate, _tuning.charge_top_rate)
	_player.configure(2.0, Rect2(Vector2.ZERO, Level.SIZE))
	_player.launch_now(hold, 90.0)
	assert_float(_last(&"launched")).is_equal_approx(power * sqrt(2.0) * _tuning.base_thrust, 1e-3)


func test_a_full_jump_at_x1_stays_inside_the_view_it_leaves_from() -> void:
	# Straight up, the highest a jump goes: the worker's head stays on screen,
	# so a jump can never hit something the player could not see.
	var apex := pow(_tuning.base_thrust, 2.0) / (2.0 * _tuning.gravity)
	assert_float(apex + Player.SIZE.y).is_less_equal(Level.SIZE.y - _tuning.view_below_feet)


func test_the_same_shot_always_lands_on_the_same_spot() -> void:
	var spots: Array[Vector2] = []
	for i in 2:
		_player.reset(_level().start.global_position)
		await _settle()
		# Level 1: up onto the first step.
		_player.launch_now(40.0 / 60.0, 61.0)
		await _until(func() -> bool: return _player.state == Player.State.IDLE)
		spots.append(_player.global_position)
	assert_that(spots[1]).is_equal(spots[0])
	# Not a shot that went nowhere.
	assert_that(spots[0]).is_not_equal(_feet_to_body(_level().start.global_position))


func test_a_landing_stops_exactly_on_whole_pixels() -> void:
	await _settle()
	_player.launch_now(40.0 / 60.0, 61.0)
	await _until(func() -> bool: return _player.state == Player.State.IDLE)
	assert_that(_player.global_position).is_equal(_player.global_position.round())
	await _ticks(10)
	# No sliding after the touchdown.
	assert_that(_player.global_position).is_equal(_player.global_position.round())
	assert_that(_player.velocity).is_equal(Vector2.ZERO)


func test_a_landing_dips_the_platform_and_the_worker_a_pixel_then_springs_back() -> void:
	await _settle()
	_player.launch_now(40.0 / 60.0, 61.0)
	await _until(func() -> bool: return _player.state == Player.State.IDLE)
	var platform := _last(&"landed") as Platform
	assert_object(platform).is_not_null()
	var platform_at := platform.global_position
	var player_at := _player.global_position
	await _ticks(1)
	assert_float(platform.visual_dip).is_equal(PlayerFx.DIP)
	assert_float(_player.visual_dip).is_equal(PlayerFx.DIP)
	# Drawing only: neither body moves.
	assert_that(platform.global_position).is_equal(platform_at)
	assert_that(_player.global_position).is_equal(player_at)
	await _ticks(_frames(PlayerFx.DIP_TIME) + 2)
	assert_float(platform.visual_dip).is_equal(0.0)
	assert_float(_player.visual_dip).is_equal(0.0)


func test_a_flight_leaves_smoke_along_its_arc_that_hangs_then_fades() -> void:
	await _settle()
	var smoke := (_player.get_node("Fx") as PlayerFx).smoke()
	var path: Array[Vector2] = []
	_player.launch_now(40.0 / 60.0, 61.0)
	while _player.state != Player.State.IDLE:
		path.append(_player.global_position)
		await _ticks(1)
	var spots := smoke.spots()
	# Puffs all along the arc, a few pixels apart, each near where the
	# worker passed.
	assert_int(spots.size()).is_greater(5)
	for spot in spots:
		var nearest := INF
		for at in path:
			nearest = minf(nearest, spot.distance_to(at))
		assert_float(nearest).is_less(Player.SIZE.y)
	# They hang where they were left: the worker moving on never drags them.
	await _ticks(10)
	var later := smoke.spots()
	for i in later.size():
		assert_float(later[i].x).is_equal(spots[i].x)
		assert_float(spots[i].y - later[i].y).is_between(0.0, SmokeTrail.RISE)
	# Then they are gone.
	await _ticks(_frames(SmokeTrail.LIFETIME))
	assert_int(smoke.count()).is_zero()


func test_a_hard_landing_shakes_a_few_specks_of_grit_off_both_ends() -> void:
	await _settle()
	var floor_ := _start_floor()
	# Straight up and back down onto the same platform, hard.
	_player.launch_now(45.0 / 60.0, 90.0)
	await _until(func() -> bool: return _count(&"landed") > 0)
	var grit := floor_.grit()
	assert_object(grit).is_not_null()
	if grit == null:
		return
	var spots := grit.spots()
	# A few: at most GRIT_MOST off each end.
	assert_int(spots.size()).is_between(2, 2 * PlayerFx.GRIT_MOST)
	var left := floor_.global_position.x
	var right := left + floor_.size.x
	var top := floor_.global_position.y
	var ends := {}
	for spot in spots:
		# Just off an end, just under the top: never over the deck.
		assert_bool(spot.x < left or spot.x >= right).is_true()
		assert_float(spot.y).is_between(top, top + Platform.GRIT_DEPTH + 2)
		ends[spot.x < left] = true
	assert_int(ends.size()).is_equal(2)
	# Behind the platforms; it falls out of view and is gone.
	assert_int(grit.z_index).is_less(0)
	assert_bool(grit.z_as_relative).is_false()
	await _ticks(10)
	for i in grit.count():
		assert_float(grit.spots()[i].y).is_greater(spots[i].y)
	await _ticks(_frames(Grit.LIFETIME))
	assert_int(grit.count()).is_zero()


func test_a_light_landing_sheds_no_grit() -> void:
	assert_int(PlayerFx.grit_for(0.0)).is_zero()
	assert_int(PlayerFx.grit_for(PlayerFx.GRIT_FROM - 0.01)).is_zero()
	assert_int(PlayerFx.grit_for(PlayerFx.GRIT_FROM)).is_equal(1)
	assert_int(PlayerFx.grit_for(1.0)).is_equal(PlayerFx.GRIT_MOST)
	await _settle()
	var floor_ := _start_floor()
	var speeds: Array[float] = []
	_player.touched_down.connect(func(speed: float) -> void: speeds.append(speed))
	# A little hop straight up.
	_player.launch_now(12.0 / 60.0, 90.0)
	await _until(func() -> bool: return _count(&"landed") > 0)
	assert_float(speeds[0]).is_less(PlayerFx.GRIT_FROM * PlayerFx.LANDING_SQUASH_SPEED)
	assert_bool(floor_.grit() == null or floor_.grit().count() == 0).is_true()


func test_grit_never_falls_off_an_end_against_the_fence_nor_off_a_cart() -> void:
	var ledge := _stand_by_the_left_fence()
	# Flush against the fence's face.
	ledge.position.x = 16.0
	await _settle()
	_player.launch_now(45.0 / 60.0, 90.0)
	await _until(func() -> bool: return _count(&"landed") > 0)
	assert_object(ledge.grit()).is_not_null()
	for spot in ledge.grit().spots():
		assert_float(spot.x).is_greater_equal(ledge.global_position.x + ledge.size.x)
	var cart := preload("res://moving_platform/moving_platform.tscn").instantiate() as Platform
	assert_bool(cart.sheds_grit()).is_false()
	cart.free()


# --- Input: charge, debounce, settle -------------------------------------------


func test_hold_and_release_launches_once() -> void:
	await _settle()
	_jet(true)
	await _ticks(10)
	_jet(false)
	await _ticks(_frames(_tuning.debounce_time) + 2)
	assert_int(_count(&"charge_started")).is_equal(1)
	assert_int(_count(&"launched")).is_equal(1)


func test_press_before_the_settle_time_is_ignored_until_pressed_again() -> void:
	# reset() just happened in main's _ready: still inside the settle time.
	_jet(true)
	await _ticks(_frames(_tuning.land_settle_time) + 5)
	assert_int(_count(&"charge_started")).is_equal(0)
	_jet(false)
	await _ticks(1)
	_jet(true)
	await _ticks(2)
	assert_int(_count(&"charge_started")).is_equal(1)


func test_a_release_shorter_than_the_debounce_continues_the_charge() -> void:
	await _settle()
	_jet(true)
	await _ticks(10)
	_jet(false)
	await _ticks(maxi(floori(_frames(_tuning.debounce_time) / 2.0), 1))
	_jet(true)
	await _ticks(10)
	assert_int(_count(&"launched")).is_equal(0)
	assert_int(_count(&"charge_started")).is_equal(1)
	_jet(false)
	await _ticks(_frames(_tuning.debounce_time) + 2)
	assert_int(_count(&"launched")).is_equal(1)


func test_a_press_in_flight_is_ignored_even_when_held_through_the_landing() -> void:
	await _settle()
	_player.launch_now(34.0 / 60.0, 61.0)
	await _ticks(5)
	_jet(true)
	await _until(func() -> bool: return _player.state == Player.State.IDLE)
	await _ticks(_frames(_tuning.land_settle_time) + 10)
	assert_int(_count(&"charge_started")).is_equal(0)


func test_holding_past_full_and_the_grace_window_explodes() -> void:
	await _settle()
	_jet(true)
	await _ticks(_frames(_tuning.charge_time + _tuning.explode_time) + 3)
	assert_that(_last(&"failed")).is_equal(&"explode")
	assert_int(_count(&"launched")).is_equal(0)


func test_holding_past_full_sputters_the_power_back_down() -> void:
	# Past full the faulty jetpack loses power the way it built it up, so a
	# hold past full fires like one the same time short of full: there is no
	# free full-power shot.
	var past := _tuning.grace_time * 0.5
	var speeds: Array[float] = []
	for hold: float in [_tuning.charge_time + past, _tuning.charge_time - past, _tuning.charge_time]:
		_player.reset(_level().start.global_position)
		await _settle()
		_player.launch_now(hold, 90.0)
		speeds.append(_last(&"launched"))
	assert_float(speeds[0]).is_equal_approx(speeds[1], 1e-3)
	assert_float(speeds[0]).is_less(speeds[2])


func test_a_release_past_full_by_input_fires_less_than_full_power() -> void:
	await _settle()
	_jet(true)
	await _ticks(_frames(_tuning.charge_time + _tuning.grace_time * 0.5))
	_jet(false)
	await _ticks(_frames(_tuning.debounce_time) + 2)
	assert_float(_last(&"launched")).is_less(sqrt(_level().thrust_multiplier) * _tuning.base_thrust * 0.95)
	assert_int(_count(&"failed")).is_equal(0)


# --- Ground bursts ---------------------------------------------------------------


func test_a_short_level_burst_skids_and_stops_on_the_platform() -> void:
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.1, 0.0)
	assert_int(_count(&"failed")).is_equal(0)
	await _until(func() -> bool: return _player.state != Player.State.SKIDDING)
	assert_that(_player.state).is_equal(Player.State.IDLE)
	assert_float(_player.velocity.y).is_equal(0.0)


func test_a_burst_into_the_ground_short_of_full_skids_farther_with_more_power() -> void:
	# Level 1's start floor: short bursts to the left stay on it.
	await _settle()
	var start_x := _player.global_position.x
	_player.launch_now(_tuning.charge_time * 0.1, 180.0)
	await _until(func() -> bool: return _player.state != Player.State.SKIDDING)
	var short_skid := start_x - _player.global_position.x
	await _settle()
	start_x = _player.global_position.x
	_player.launch_now(_tuning.charge_time * 0.3, 180.0)
	await _until(func() -> bool: return _player.state != Player.State.SKIDDING)
	assert_int(_count(&"failed")).is_equal(0)
	assert_that(_player.state).is_equal(Player.State.IDLE)
	assert_float(start_x - _player.global_position.x).is_greater(short_skid)


func test_a_burst_into_the_ground_just_short_of_full_is_no_slam() -> void:
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.9, -45.0)
	await _until(func() -> bool: return _player.state != Player.State.SKIDDING)
	assert_bool(_events.has([&"failed", &"slam"])).is_false()


func test_a_full_burst_into_the_ground_is_a_slam_fail() -> void:
	await _settle()
	_player.launch_now(_tuning.charge_time, -45.0)
	assert_that(_last(&"failed")).is_equal(&"slam")


func test_a_burst_into_the_ground_after_reaching_full_is_a_slam_fail() -> void:
	# Over-charged: the power has sputtered back down, but the jetpack still
	# slams him into the floor.
	await _settle()
	_player.launch_now(_tuning.charge_time + _tuning.grace_time * 0.5, -60.0)
	assert_that(_last(&"failed")).is_equal(&"slam")


func test_a_slam_shoots_the_worker_off_the_platform_and_out_of_the_screen() -> void:
	var sprite: AnimatedSprite2D = _player.get_node("Sprite")
	await _settle()
	var start := sprite.global_position
	# Down and to the right: level 1's start floor ends in open air there.
	_player.launch_now(_tuning.charge_time, -60.0)
	assert_that(_last(&"failed")).is_equal(&"slam")
	# He stays on screen as himself, slammed down on the spot.
	assert_bool(sprite.visible).is_true()
	var facing := signf(sprite.scale.x)
	await _ticks(_frames(_tuning.slam_restart_delay) - 2)
	# Slid off the way he faced and blasted down: all of him below the screen
	# before the restart.
	var height := sprite.sprite_frames.get_frame_texture(&"fall", 0).get_height()
	assert_float((sprite.global_position.x - start.x) * facing).is_greater(0.0)
	assert_float(sprite.global_position.y - height).is_greater(_player.get_viewport_rect().size.y)


func test_a_slam_toward_a_fence_too_close_to_drop_past_ends_in_it() -> void:
	# The ledge ends 16 px from the left fence: too close.
	var sprite: AnimatedSprite2D = _player.get_node("Sprite")
	var zap: AnimatedSprite2D = _player.get_node("Zap")
	_stand_by_the_left_fence()
	await _settle()
	_player.launch_now(_tuning.charge_time, -120.0)
	assert_that(_last(&"failed")).is_equal(&"slam_fence")
	await _until(func() -> bool: return zap.visible)
	# He slid into the fence: the zap plays there, his front on its face.
	assert_bool(sprite.visible).is_false()
	var wall: Platform = _level().get_node("WallLeft")
	var front := _player.global_position.x + zap.position.x - Player.HURT_FRONT
	assert_float(front).is_equal_approx(wall.global_position.x + wall.size.x, 1.5)
	await _ticks(_frames(_tuning.slam_fence_restart_delay) + 5)
	assert_that(_player.state).is_equal(Player.State.IDLE)


func test_a_zapped_worker_who_comes_to_rest_on_a_platform_collapses_and_lies_there() -> void:
	# A slam into the left fence: he hops off it back onto the ledge.
	var zap: AnimatedSprite2D = _player.get_node("Zap")
	var ledge := _stand_by_the_left_fence()
	await _settle()
	_player.launch_now(_tuning.charge_time, -120.0)
	assert_that(_last(&"failed")).is_equal(&"slam_fence")
	var floor_top := ledge.global_position.y
	var shown: Array[StringName] = []
	for i in _frames(_tuning.slam_fence_restart_delay) - 1:
		if zap.visible and (shown.is_empty() or shown.back() != zap.animation):
			shown.append(zap.animation)
		await get_tree().physics_frame
	# Charred, he crumples onto the floor and stays down, burning, until the
	# restart: never back up on his feet in the standing flames.
	assert_array(shown.slice(shown.find(&"collapse"))).is_equal([&"collapse", &"lie"])
	assert_float(zap.global_position.y).is_equal(floor_top)
	# The fence was right in front of him: he staggered away from it as he
	# went down, so all of him lies clear of it, not in the fence.
	var wall: Platform = _level().get_node("WallLeft")
	assert_float(zap.global_position.x - PlayerFx.LIE_REACH).is_equal(wall.global_position.x + wall.size.x)


# --- HUD ---------------------------------------------------------------------------


func test_the_gauge_shows_the_true_multiplier_and_the_aimed_angle() -> void:
	var gauge: ThrustGauge = _main.get_node("HUD/Gauge")
	await _settle()
	assert_float(gauge.multiplier).is_equal(_level().thrust_multiplier)
	assert_int(gauge.angle_deg).is_equal(roundi(_player.aim_angle_deg))


# --- Teeter ------------------------------------------------------------------------


func test_a_landing_close_to_an_edge_teeters_toward_the_drop_then_steadies() -> void:
	var sprite: AnimatedSprite2D = _player.get_node("Sprite")
	var ground := _start_floor()
	# Level 1's start floor ends in open air on the right.
	var edge := ground.global_position.x + ground.size.x
	_player.reset(Vector2(edge - _tuning.teeter_edge_distance + 1.0, ground.global_position.y))
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.2, 90.0)  # a hop straight up
	await _until(func() -> bool: return _count(&"landed") > 0)
	await _until(func() -> bool: return sprite.animation == &"teeter")
	assert_float(sprite.scale.x).is_equal(1.0)  # facing the drop
	await _ticks(_frames(_tuning.teeter_time))
	assert_that(sprite.animation).is_equal(&"idle")


func test_a_landing_away_from_the_edges_never_teeters() -> void:
	var sprite: AnimatedSprite2D = _player.get_node("Sprite")
	var ground := _start_floor()
	var edge := ground.global_position.x + ground.size.x
	_player.reset(Vector2(edge - _tuning.teeter_edge_distance - 1.0, ground.global_position.y))
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.2, 90.0)
	await _until(func() -> bool: return _count(&"landed") > 0)
	for i in _frames(_tuning.teeter_time):
		assert_that(sprite.animation).is_not_equal(&"teeter")
		await get_tree().physics_frame


func test_a_charge_cuts_the_teeter_short() -> void:
	var sprite: AnimatedSprite2D = _player.get_node("Sprite")
	var ground := _start_floor()
	_player.reset(Vector2(ground.global_position.x + ground.size.x, ground.global_position.y))
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.2, 90.0)
	await _until(func() -> bool: return sprite.animation == &"teeter")
	await _ticks(_frames(_tuning.land_settle_time) + 2)
	_jet(true)
	await _ticks(2)
	assert_that(sprite.animation).is_equal(&"crouch")


# --- Walls -------------------------------------------------------------------------


func test_flying_into_a_screen_wall_is_a_wall_fail() -> void:
	# By the left wall: a shallow shot to the left hits it.
	_stand_by_the_left_fence()
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.8, 165.0)
	await _until(func() -> bool: return _count(&"failed") > 0 or _count(&"landed") > 0)
	assert_that(_last(&"failed")).is_equal(&"wall")


func test_a_restart_after_a_fail_clears_the_smoke() -> void:
	_stand_by_the_left_fence()
	await _settle()
	var smoke := (_player.get_node("Fx") as PlayerFx).smoke()
	# A short hop off the ledge's end: a fall, the quickest restart, well
	# inside the smoke's life.
	_player.launch_now(19.0 / 60.0, 61.0)
	await _until(func() -> bool: return _count(&"failed") > 0)
	assert_that(_last(&"failed")).is_equal(&"fall")
	assert_float(_tuning.restart_delay).is_less(SmokeTrail.LIFETIME)
	assert_int(smoke.count()).is_greater(0)
	await _until(func() -> bool: return _player.state != Player.State.DEAD)
	await _ticks(1)
	assert_int(smoke.count()).is_zero()


func test_the_wall_zaps_as_soon_as_the_drawn_body_touches_it() -> void:
	_stand_by_the_left_fence()
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.8, 165.0)
	await _until(func() -> bool: return _count(&"failed") > 0 or _count(&"landed") > 0)
	assert_that(_last(&"failed")).is_equal(&"wall")
	# Facing left into the left wall, his mask's edge (mirrored, a pixel
	# over) is on the wall's face, not inside the fence or short of it.
	var wall: Platform = _level().get_node("WallLeft")
	var body_edge := _player.global_position.x - (Player.HURT_FRONT - 1.0)
	assert_float(body_edge).is_equal_approx(wall.global_position.x + wall.size.x, 0.5)


func test_a_wall_fail_plays_the_jolt_and_the_voice_within_the_restart_delay() -> void:
	var zap: AudioStreamPlayer = _player.get_node("Sfx/WallZap")
	var voice: AudioStreamPlayer = _player.get_node("Sfx/WallVoice")
	_stand_by_the_left_fence()
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.8, 165.0)
	await _until(func() -> bool: return _count(&"failed") > 0 or _count(&"landed") > 0)
	assert_that(_last(&"failed")).is_equal(&"wall")
	assert_bool(zap.playing).is_true()
	assert_bool(voice.playing).is_true()
	# Both are over before the worker comes back.
	assert_float(zap.stream.get_length()).is_less_equal(_tuning.wall_restart_delay)
	assert_float(voice.stream.get_length()).is_less_equal(_tuning.wall_restart_delay)


# --- Fall off the bottom -----------------------------------------------------------


func test_a_fall_off_the_bottom_keeps_falling_out_of_the_screen() -> void:
	# A short hop to the right drops off the ledge's end and out of the
	# bottom of the screen.
	var sprite: AnimatedSprite2D = _player.get_node("Sprite")
	_stand_by_the_left_fence()
	await _settle()
	_player.launch_now(19.0 / 60.0, 61.0)
	await _until(func() -> bool: return _count(&"failed") > 0 or _count(&"landed") > 0)
	assert_that(_last(&"failed")).is_equal(&"fall")
	# The worker himself goes on falling, arms up, no stand-in shape.
	assert_bool(sprite.visible).is_true()
	assert_that(sprite.animation).is_equal(&"fall")
	# The sprite's position is his feet; its canvas reaches up past the hat.
	var height := sprite.sprite_frames.get_frame_texture(&"fall", 0).get_height()
	var bottom := _player.get_viewport_rect().size.y
	assert_float(sprite.global_position.y - height).is_less(bottom)
	await _ticks(_frames(_tuning.restart_delay) - 2)
	# All of him gone below the screen before the restart.
	assert_float(sprite.global_position.y - height).is_greater(bottom)


# --- Rules node (main.gd) --------------------------------------------------------


func test_a_fail_restarts_the_level_at_its_start_and_counts_the_attempt() -> void:
	# The HUD's right corner shows the try on the counter's wheels.
	assert_str(_tries().digits()).is_equal("0001")
	await _settle()
	_player.launch_now(_tuning.charge_time, -60.0)
	await _ticks(_frames(_tuning.slam_restart_delay) + 5)
	assert_str(_tries().digits()).is_equal("0002")
	assert_that(_player.state).is_equal(Player.State.IDLE)
	assert_that(_player.global_position).is_equal(_feet_to_body(_level().start.global_position))


func test_the_debug_start_comes_only_from_the_command_line() -> void:
	assert_that(MAIN_SCRIPT.debug_start(PackedStringArray())).is_equal(Vector2i(-1, -1))
	assert_that(MAIN_SCRIPT.debug_start(PackedStringArray(["--start=4.7"]))).is_equal(Vector2i(3, 6))
	assert_that(MAIN_SCRIPT.debug_start(PackedStringArray(["--other", "--start=2"]))) \
			.is_equal(Vector2i(1, 0))
	assert_that(MAIN_SCRIPT.debug_start(PackedStringArray(["--start=0", "--start=x"]))) \
			.is_equal(Vector2i(-1, -1))


func test_the_game_starts_at_the_bottom_of_the_first_section() -> void:
	var sections: Array[Section] = _main.sections
	assert_that(_main.current_section()).is_same(sections[0])
	assert_int(_main.current_screen()).is_equal(0)


func test_every_screen_of_the_climb_is_in_place_from_the_start() -> void:
	var screens := _levels_in_play()
	assert_int(screens.size()).is_equal(_main.current_section().levels.size())
	assert_that(screens[0]).is_same(_level())
	# Each screen's Start sits on the checkpoint below it, so the climb is
	# one piece and nothing pops in.
	for i in range(1, screens.size()):
		assert_that(screens[i].start.global_position.y) \
				.is_equal(screens[i - 1].exit_platform().global_position.y)


func test_landing_on_a_checkpoint_moves_up_to_the_screen_above() -> void:
	var screens := _levels_in_play()
	await _drop_onto(screens[0].exit_platform())
	await _until_screen_shown()
	assert_int(_main.current_screen()).is_equal(1)
	assert_int(_main.tries()).is_equal(1)
	assert_that(_level()).is_same(screens[1])
	# He goes on from where he stands.
	assert_that(_player.state).is_equal(Player.State.IDLE)


func test_landing_on_a_platform_of_a_higher_screen_moves_up_to_it() -> void:
	var screens := _levels_in_play()
	await _drop_onto(_route_platform(screens[2]))
	await _until_screen_shown()
	assert_int(_main.current_screen()).is_equal(2)
	assert_that(_level()).is_same(screens[2])


func test_a_fail_restarts_at_the_last_checkpoint_reached() -> void:
	var screens := _levels_in_play()
	await _drop_onto(screens[0].exit_platform())
	await _until_screen_shown()
	await _settle()
	# A full-power burst straight down: a slam.
	_player.launch_now(_tuning.charge_time, -90.0)
	await _ticks(_frames(_tuning.slam_restart_delay) + 5)
	assert_int(_main.current_screen()).is_equal(1)
	assert_int(_main.tries()).is_equal(2)
	assert_that(_level()).is_same(screens[1])
	assert_that(_player.global_position).is_equal(_feet_to_body(screens[1].start.global_position))
	var view := ClimbCamera.view_for(screens[1].start.global_position.y, screens[0].position.y,
			screens[-1].position.y)
	assert_that(_camera().position).is_equal(view.position)


func test_a_checkpoint_jumped_past_still_counts() -> void:
	var screens := _levels_in_play()
	# Onto the screen above the second checkpoint without landing on any
	# checkpoint below it: a skip saves time, never progress.
	var checkpoints := 0
	var skipped_to := 0
	for i in screens.size() - 1:
		if screens[i].checkpoint:
			checkpoints += 1
			if checkpoints == 2:
				skipped_to = i + 1
				break
	assert_int(skipped_to).is_greater(0)
	await _drop_onto(_route_platform(screens[skipped_to]))
	await _until_screen_shown()
	await _settle()
	_player.launch_now(_tuning.charge_time, -90.0)
	await _ticks(_frames(_tuning.slam_restart_delay) + 5)
	assert_int(_main.current_screen()).is_equal(skipped_to)
	assert_int(_main.tries()).is_equal(2)
	assert_that(_player.global_position).is_equal(
			_feet_to_body(screens[skipped_to].start.global_position))
	var view := ClimbCamera.view_for(screens[skipped_to].start.global_position.y, screens[0].position.y,
			screens[-1].position.y)
	assert_that(_camera().position).is_equal(view.position)


func test_each_checkpoint_post_stands_for_the_screen_above_and_starts_dark() -> void:
	var screens := _levels_in_play()
	for i in screens.size():
		var post := screens[i].exit_platform().checkpoint_post()
		assert_object(post).is_not_null()
		assert_bool(post.reached).is_false()
		if i + 1 < screens.size():
			assert_float(post.multiplier).is_equal(screens[i + 1].thrust_multiplier)
		else:
			# The top of the section has the exit elevator instead.
			assert_bool(post.visible).is_false()
	assert_object(_route_platform(screens[0]).checkpoint_post()).is_null()


func test_a_checkpoint_post_lights_on_landing() -> void:
	var screens := _levels_in_play()
	var post := screens[0].exit_platform().checkpoint_post()
	await _drop_onto(screens[0].exit_platform())
	assert_bool(post.reached).is_true()
	# Reached as he climbs: the lamp pops on with a few sparks.
	assert_bool(post.is_popping()).is_true()
	assert_int(post.spark_count()).is_greater(0)
	await _until_screen_shown()
	assert_bool(screens[1].exit_platform().checkpoint_post().reached).is_false()
	# A fail back to it keeps it lit.
	await _settle()
	_player.launch_now(_tuning.charge_time, -90.0)
	await _ticks(_frames(_tuning.slam_restart_delay) + 5)
	assert_bool(post.reached).is_true()
	# Lit again by the restart, it does not pop again.
	assert_bool(post.is_popping()).is_false()


func test_a_checkpoint_post_jumped_past_lights() -> void:
	var screens := _levels_in_play()
	await _drop_onto(_route_platform(screens[2]))
	await _until_screen_shown()
	assert_bool(screens[0].checkpoint).is_true()
	for i in 2:
		if screens[i].checkpoint:
			assert_bool(screens[i].exit_platform().checkpoint_post().reached).is_true()
	assert_bool(screens[2].exit_platform().checkpoint_post().reached).is_false()


func test_an_exit_that_is_no_checkpoint_moves_up_but_is_no_restart_point() -> void:
	_enter_first_section_with_stretches()
	var screens := _levels_in_play()
	assert_bool(screens[0].checkpoint).is_false()
	assert_bool(screens[0].exit_platform().checkpoint_post().visible).is_false()
	await _drop_onto(screens[0].exit_platform())
	# The number stays, so there is nothing to hold still for.
	await _ticks(2)
	assert_that(_player.state).is_equal(Player.State.IDLE)
	assert_int(_main.current_screen()).is_equal(1)
	await _settle()
	_player.launch_now(_tuning.charge_time, -90.0)
	await _ticks(_frames(_tuning.slam_restart_delay) + 5)
	# Back to the bottom of the section: no checkpoint was reached.
	assert_int(_main.current_screen()).is_equal(0)
	assert_int(_main.tries()).is_equal(2)
	assert_that(_player.global_position).is_equal(_feet_to_body(screens[0].start.global_position))


func test_a_fail_returns_to_the_last_checkpoint_of_a_stretch() -> void:
	_enter_first_section_with_stretches()
	var screens := _levels_in_play()
	var checkpoint := -1
	for i in screens.size() - 1:
		if screens[i].checkpoint:
			checkpoint = i
			break
	assert_int(checkpoint).is_greater(0)
	var post := screens[checkpoint].exit_platform().checkpoint_post()
	assert_bool(post.visible).is_true()
	assert_float(post.multiplier).is_equal(screens[checkpoint + 1].thrust_multiplier)
	await _drop_onto(screens[checkpoint].exit_platform())
	await _until_screen_shown()
	assert_bool(post.reached).is_true()
	# On, up the next screen, past its exit (no checkpoint).
	await _drop_onto(screens[checkpoint + 1].exit_platform())
	await _ticks(2)
	await _settle()
	_player.launch_now(_tuning.charge_time, -90.0)
	await _ticks(_frames(_tuning.slam_restart_delay) + 5)
	assert_int(_main.current_screen()).is_equal(checkpoint + 1)
	assert_that(_player.global_position).is_equal(
			_feet_to_body(screens[checkpoint + 1].start.global_position))


func test_a_checkpoint_jumped_past_counts_within_a_stretch() -> void:
	_enter_first_section_with_stretches()
	var screens := _levels_in_play()
	var checkpoint := -1
	for i in screens.size() - 2:
		if screens[i].checkpoint and not screens[i + 1].checkpoint:
			checkpoint = i
			break
	assert_int(checkpoint).is_greater(-1)
	# Past the checkpoint without landing on it, onto the screen after the
	# one it starts: back to the checkpoint, not to the screen landed in.
	await _drop_onto(_route_platform(screens[checkpoint + 2]))
	await _until_screen_shown()
	await _settle()
	_player.launch_now(_tuning.charge_time, -90.0)
	await _ticks(_frames(_tuning.slam_restart_delay) + 5)
	assert_int(_main.current_screen()).is_equal(checkpoint + 1)
	assert_that(_player.global_position).is_equal(
			_feet_to_body(screens[checkpoint + 1].start.global_position))
	assert_bool(screens[checkpoint].exit_platform().checkpoint_post().reached).is_true()


func test_the_gauge_changes_only_at_checkpoints() -> void:
	# A screen above an exit that is no checkpoint keeps the number of the
	# screen below (docs/LEVELS.md).
	var sections: Array[Section] = _main.sections
	for section in sections:
		for i in range(1, section.levels.size()):
			var below: Level = auto_free(section.levels[i - 1].instantiate())
			var level: Level = auto_free(section.levels[i].instantiate())
			if not below.checkpoint:
				assert_float(level.thrust_multiplier).override_failure_message(
						"%s: x%.1f above %s (x%.1f), whose exit is no checkpoint" % [
						level.name, level.thrust_multiplier, below.name, below.thrust_multiplier]) 						.is_equal(below.thrust_multiplier)


func test_a_fan_pushes_a_flight_while_its_body_is_in_the_stream() -> void:
	var fan := _add_fan(Fan.Blow.RIGHT, false)
	_start_flight_at(fan.stream_rect().get_center())
	await _ticks(3)
	# The push adds up alongside gravity, frame by frame.
	assert_float(_player.velocity.x / _player.velocity.y) \
			.is_equal_approx(_tuning.fan_weak_lift, 0.0001)


func test_a_strong_updraft_slows_the_fall_but_never_beats_gravity() -> void:
	var fan := _add_fan(Fan.Blow.UP, true)
	_start_flight_at(fan.stream_rect().get_center())
	await _ticks(2)
	var earlier := _player.velocity
	await _ticks(1)
	assert_float(_player.velocity.x).is_equal(0.0)
	# Still falling, only slower: gravity less the push, frame by frame.
	assert_float((_player.velocity.y - earlier.y) * Engine.physics_ticks_per_second) \
			.is_equal_approx(_tuning.gravity * (1.0 - _tuning.fan_strong_lift), 0.01)
	assert_float(fan.push().length()).is_less(_tuning.gravity)


func test_no_fan_pushes_as_hard_as_gravity_whatever_the_tuning_says() -> void:
	var fan := _add_fan(Fan.Blow.UP, true)
	var tuned := _tuning.fan_strong_lift
	_tuning.fan_strong_lift = 2.0
	var push := fan.push()
	_tuning.fan_strong_lift = tuned
	assert_float(push.length()).is_less(_tuning.gravity)


func test_a_full_jump_up_a_strong_updraft_under_a_ceiling_comes_back_down() -> void:
	var ledge := _stand_by_the_left_fence()
	var ceiling := preload("res://platform/platform.tscn").instantiate() as Platform
	ceiling.position = Vector2(32, 64)
	ceiling.size = Vector2(112, 16)
	_level().add_child(ceiling)
	var fan := Fan.new()
	fan.blow = Fan.Blow.UP
	fan.strong = true
	fan.position = Vector2(40, 96)
	fan.size = Vector2(96, 204)
	_level().add_child(fan)
	await _settle()
	_player.launch_now(_tuning.charge_time, 90.0)
	await _until(func() -> bool: return _player.state != Player.State.FLYING)
	assert_that(_last(&"landed")).is_same(ledge)


func test_a_flight_outside_the_stream_is_not_pushed() -> void:
	var fan := _add_fan(Fan.Blow.RIGHT, true)
	_start_flight_at(fan.stream_rect().get_center() + Vector2(0, fan.size.y))
	await _ticks(3)
	assert_float(_player.velocity.x).is_equal(0.0)


func test_standing_in_a_stream_is_not_pushed() -> void:
	var start := _level().start.global_position
	var fan := Fan.new()
	fan.blow = Fan.Blow.UP
	fan.strong = true
	fan.size = Vector2(64, 120)
	fan.global_position = start - Vector2(32, 100)
	_level().add_child(fan)
	await _ticks(30)
	assert_that(_player.state).is_equal(Player.State.IDLE)
	assert_that(_player.global_position).is_equal(_feet_to_body(start))


func test_landing_on_the_top_of_a_section_walks_into_the_elevator_and_rides_up() -> void:
	var top := _levels_in_play()[-1].exit_platform()
	var elevators := top.find_children("*", "Elevator", false, false)
	assert_int(elevators.size()).is_equal(1)
	var elevator := elevators[0] as Elevator
	var floor_y := elevator.global_position.y
	# He lands right of the door, so he walks left to it.
	await _settle()
	_player.reset(top.global_position + Vector2(top.size.x - 16.0, -8.0))
	_player.state = Player.State.FLYING
	# He walks in in front of the cabin; inside, the doors shut in front of him.
	await _until(func() -> bool: return _player.state == Player.State.WALKING)
	assert_bool(elevator.holds_worker()).is_false()
	await _ticks(2)
	assert_that((_player.get_node("Sprite") as AnimatedSprite2D).animation).is_equal(&"walk")
	_jet(true)
	await _until(func() -> bool: return _player.state == Player.State.WAITING)
	assert_float(_player.global_position.x).is_equal(elevator.door_x())
	assert_bool(elevator.holds_worker()).is_true()
	await _until(func() -> bool: return elevator.doors_open == 0.0)
	await _until(func() -> bool: return not _player.visible)
	await _until(func() -> bool: return elevator.global_position.y < floor_y - Elevator.SIZE.y)
	_jet(false)
	# A press during the ride never charges the jetpack.
	assert_int(_count(&"charge_started")).is_equal(0)


func test_a_near_miss_on_the_top_of_a_section_never_teeters_in_the_elevator() -> void:
	var sprite: AnimatedSprite2D = _player.get_node("Sprite")
	var top := _levels_in_play()[-1].exit_platform()
	await _settle()
	# Right at the edge: he teeters there, then walks off it into the cabin.
	_player.reset(top.global_position + Vector2(top.size.x - 1.0, -8.0))
	_player.state = Player.State.FLYING
	await _until(func() -> bool: return sprite.animation == &"teeter")
	await _until(func() -> bool: return _player.state == Player.State.WALKING)
	await _until(func() -> bool: return _player.state == Player.State.WAITING)
	while _player.visible:
		assert_that(sprite.animation).is_equal(&"idle")
		await get_tree().physics_frame


func test_landing_on_the_top_of_a_section_moves_on_to_the_bottom_of_the_next() -> void:
	var sections: Array[Section] = _main.sections
	assert_int(sections.size()).is_greater(1)
	var screens := _levels_in_play()
	await _drop_onto(screens[-1].exit_platform())
	await _until(func() -> bool: return _main.current_section() == sections[1] \
			and _player.state == Player.State.IDLE)
	var next := _levels_in_play()
	assert_int(next.size()).is_equal(sections[1].levels.size())
	assert_that(next[0].scene_file_path).is_equal(sections[1].levels[0].resource_path)
	assert_that(_level()).is_same(next[0])
	assert_that(_player.global_position).is_equal(_feet_to_body(next[0].start.global_position))
	assert_int(_main.current_screen()).is_equal(0)
	# The screen fades back in.
	var fade: ColorRect = _main.get_node("HUD/Fade")
	await _until(func() -> bool: return is_zero_approx(fade.color.a))


func test_the_tries_count_over_the_whole_climb() -> void:
	var sections: Array[Section] = _main.sections
	await _settle()
	_player.launch_now(_tuning.charge_time, -90.0)
	await _ticks(_frames(_tuning.slam_restart_delay) + 5)
	assert_int(_main.tries()).is_equal(2)
	await _drop_onto(_levels_in_play()[-1].exit_platform())
	await _until(func() -> bool: return _main.current_section() == sections[1] \
			and _player.state == Player.State.IDLE)
	# A new section never starts the count over.
	assert_int(_main.tries()).is_equal(2)
	assert_str(_tries().digits()).is_equal("0002")


func test_the_next_section_starts_with_the_worker_stepping_out_of_an_elevator() -> void:
	var sections: Array[Section] = _main.sections
	await _drop_onto(_levels_in_play()[-1].exit_platform())
	await _until(func() -> bool: return _main.current_section() == sections[1])
	var first := _levels_in_play()[0]
	var start := first.start.global_position
	var elevators := first.find_children("*", "Elevator", true, false)
	assert_int(elevators.size()).is_equal(1)
	var elevator := elevators[0] as Elevator
	# He is in the shut cabin while it comes up from below, beside the start
	# platform's left end, so the climb only ever goes up.
	var ground := elevator.get_parent() as Platform
	assert_bool(_player.visible).is_false()
	assert_float(elevator.doors_open).is_equal(0.0)
	assert_float(elevator.global_position.y).is_greater(start.y)
	assert_float(elevator.global_position.x + Elevator.SIZE.x / 2.0) \
			.is_less_equal(ground.global_position.x)
	# The doors open in front of him, then he walks out in front of the cabin.
	await _until(func() -> bool: return _player.visible)
	assert_bool(elevator.holds_worker()).is_true()
	await _until(func() -> bool: return _player.state == Player.State.WALKING)
	assert_bool(elevator.holds_worker()).is_false()
	assert_float(elevator.global_position.y).is_equal(start.y)
	assert_float(elevator.doors_open).is_equal(1.0)
	_jet(true)
	await _until(func() -> bool: return _player.state == Player.State.IDLE)
	_jet(false)
	# A press while he walks out never charges the jetpack.
	assert_int(_count(&"charge_started")).is_equal(0)
	assert_that(_player.global_position).is_equal(_feet_to_body(start))


func test_the_arrival_elevator_stays_a_floor_he_can_land_on_again() -> void:
	var sections: Array[Section] = _main.sections
	await _drop_onto(_levels_in_play()[-1].exit_platform())
	await _until(func() -> bool: return _main.current_section() == sections[1] \
			and _player.state == Player.State.IDLE)
	var elevator := _levels_in_play()[0].find_children("*", "Elevator", true, false)[0] as Elevator
	await _settle()
	_player.reset(Vector2(elevator.door_x(), elevator.global_position.y - 24.0))
	_player.state = Player.State.FLYING
	await _until(func() -> bool: return _player.state != Player.State.FLYING)
	assert_that(_player.state).is_equal(Player.State.IDLE)
	assert_float(_player.global_position.y + Player.SIZE.y / 2.0).is_equal(elevator.global_position.y)


func test_the_worker_bumps_his_head_where_his_hard_hat_is_drawn() -> void:
	# His collision box runs from his feet to the top of his hard hat as he
	# stands, so a bump under a platform comes where his head is drawn.
	var sprite := _player.get_node("Sprite") as AnimatedSprite2D
	var idle := sprite.sprite_frames.get_frame_texture(&"idle", 0).get_image()
	var hat_top := idle.get_used_rect().position.y
	assert_float(Player.SIZE.y).is_equal(Player.SPRITE_PIVOT.y - hat_top)
	assert_that(sprite.position.y).is_equal(Player.SIZE.y / 2.0)


func test_every_pipe_draws_exactly_its_hitbox() -> void:
	for section: Section in _main.sections:
		for scene in section.levels:
			var level := auto_free(scene.instantiate()) as Level
			for child in level.get_children():
				var platform := child as Platform
				if platform == null or platform.style != Platform.Style.PIPE:
					continue
				var label := "%s/%s" % [level.name, platform.name]
				# Only the flat wall plates show around it.
				assert_that(platform.drawn_rect()).override_failure_message(
						"%s draws outside its hitbox and wall plates" % label).is_equal(
						Rect2(platform.position, platform.size).grow(PipeArt.PLATE_RIM))
				var size := Vector2i(platform.size)
				var image := PipeArt.render(size)
				assert_that(image.get_size()).is_equal(size)
				# Solid where the worker stands or bumps his head: the top
				# edge only rounds off at the very ends, where the pipe turns
				# into the wall, and the middle row runs end to end.
				var corner := ceili(PipeArt.bend_length(size.y) * PipeArt.BEND_ROUNDING)
				for x in size.x:
					assert_float(image.get_pixel(x, floori(size.y / 2.0)).a).override_failure_message(
							"%s: a hole in the middle row at x %d" % [label, x]).is_equal(1.0)
					if x >= corner and x < size.x - corner:
						for y: int in [0, size.y - 1]:
							assert_float(image.get_pixel(x, y).a).override_failure_message(
									"%s: a hole in the edge at (%d, %d)" % [label, x, y]).is_equal(1.0)


func test_every_control_room_platform_that_stands_still_is_raised_floor_filling_its_hitbox() -> void:
	var floors := 0
	for section: Section in _main.sections:
		for scene in section.levels:
			var level := auto_free(scene.instantiate()) as Level
			for child in level.get_children():
				var platform := child as Platform
				if platform == null or platform.deadly or platform is MovingPlatform:
					continue
				var label := "%s/%s" % [level.name, platform.name]
				assert_bool(platform.style == Platform.Style.RAISED_FLOOR).override_failure_message(
						"%s: the Control Room's platforms are raised floor, no other section's are" % label) \
						.is_equal(section.title == "Control Room")
				if platform.style != Platform.Style.RAISED_FLOOR:
					continue
				floors += 1
				var size := Vector2i(platform.size)
				var image := RaisedFloorArt.render(size, hash(Vector2i(platform.position)))
				assert_that(image.get_size()).is_equal(size)
				# Solid everywhere: what looks like floor is floor, and the
				# top row, where the worker stands, is the brightest colour
				# from end to end.
				var top := Color(RaisedFloorArt.TOP)
				for x in size.x:
					assert_that(image.get_pixel(x, 0)).override_failure_message(
							"%s: the top edge is not lit at x %d" % [label, x]).is_equal(top)
					for y in size.y:
						assert_float(image.get_pixel(x, y).a).override_failure_message(
								"%s: a hole at (%d, %d)" % [label, x, y]).is_equal(1.0)
						assert_bool(image.get_pixel(x, y).get_luminance() <= top.get_luminance()) \
								.override_failure_message("%s: brighter than the top edge at (%d, %d)"
								% [label, x, y]).is_true()
	assert_int(floors).is_greater(0)


func test_every_loading_bay_platform_is_a_dock_edge_filling_its_hitbox_lit_along_the_top() -> void:
	var docks := 0
	for section: Section in _main.sections:
		for scene in section.levels:
			var level := auto_free(scene.instantiate()) as Level
			for child in level.get_children():
				var platform := child as Platform
				if platform == null or platform.deadly:
					continue
				var label := "%s/%s" % [level.name, platform.name]
				assert_bool(platform.style == Platform.Style.DOCK).override_failure_message(
						"%s: the Loading Bay's platforms are dock edges, no other section's are" % label) \
						.is_equal(section.title == "Loading Bay")
				if platform.style != Platform.Style.DOCK:
					continue
				docks += 1
				var size := Vector2i(platform.size)
				var image := DockArt.render(size, hash(Vector2i(platform.position)))
				assert_that(image.get_size()).is_equal(size)
				# Solid everywhere, and the top row, where the worker stands,
				# the brightest colour from end to end: the safety stripes
				# under it never outshine it.
				var top := Color(DockArt.TOP)
				for x in size.x:
					assert_that(image.get_pixel(x, 0)).override_failure_message(
							"%s: the top edge is not lit at x %d" % [label, x]).is_equal(top)
					for y in size.y:
						assert_float(image.get_pixel(x, y).a).override_failure_message(
								"%s: a hole at (%d, %d)" % [label, x, y]).is_equal(1.0)
						assert_bool(image.get_pixel(x, y).get_luminance() <= top.get_luminance()) \
								.override_failure_message("%s: brighter than the top edge at (%d, %d)"
								% [label, x, y]).is_true()
	assert_int(docks).is_greater(0)


func test_the_top_of_the_last_section_is_the_surface_with_no_elevator_or_post() -> void:
	var sections: Array[Section] = _main.sections
	_main.enter_section(sections.size() - 1)
	var top := _levels_in_play()[-1].exit_platform()
	assert_int(top.find_children("*", "Elevator", true, false).size()).is_equal(0)
	assert_bool(top.checkpoint_post().visible).is_false()
	# Every other section still leaves by elevator.
	_main.enter_section(sections.size() - 2)
	top = _levels_in_play()[-1].exit_platform()
	assert_int(top.find_children("*", "Elevator", true, false).size()).is_equal(1)


func test_the_yard_frames_a_whole_screen_beside_the_shaft_with_the_stand_in_it() -> void:
	var sections: Array[Section] = _main.sections
	_main.enter_section(sections.size() - 1)
	var top := _levels_in_play()[-1]
	var yard := top.get_node("Yard") as Yard
	var ground := top.exit_platform()
	var view := yard.view()
	assert_that(view.size).is_equal(Level.SIZE)
	assert_that(view.position).is_equal(view.position.round())
	# The door's outer face is on the dock floor, the stand out past its end,
	# and the shot keeps the door and the worker's whole body in view.
	assert_float(yard.door_x()).is_between(ground.global_position.x,
			ground.global_position.x + ground.size.x)
	assert_float(yard.stand_x()).is_greater(ground.global_position.x + ground.size.x)
	assert_bool(view.has_point(Vector2(yard.door_x(), ground.global_position.y - 1))).is_true()
	assert_bool(view.encloses(Rect2(yard.stand_x() - Player.SIZE.x, ground.global_position.y
			- Player.SIZE.y, 2.0 * Player.SIZE.x, Player.SIZE.y))).is_true()
	# The yard's ground is the dock floor's height.
	assert_float(yard.global_position.y).is_equal(ground.global_position.y)


func test_landing_on_the_surface_ends_the_climb_then_starts_over_at_the_bottom() -> void:
	var sections: Array[Section] = _main.sections
	_main.enter_section(sections.size() - 1)
	var finished := [0]
	_main.climb_finished.connect(func() -> void: finished[0] += 1)
	var gauge: Node2D = _main.get_node("HUD/Gauge")
	var ground := _levels_in_play()[-1].exit_platform()
	await _drop_onto(ground)
	await _until(func() -> bool: return finished[0] == 1)
	assert_bool(gauge.visible).is_false()
	assert_bool(_tries().visible).is_false()
	# Play is over: the screen walls go, every screen's (the pan shows them),
	# but the yard's fence, which goes dead and swings its gate open.
	await _ticks(1)
	var fence := _levels_in_play()[-1].get_node("WallRight") as YardFence
	for level in _levels_in_play():
		assert_array(level.find_children("*", "Wall", false, false)) \
				.is_equal([fence] if level == _levels_in_play()[-1] else [])
	assert_bool(fence.is_open()).is_true()
	assert_bool(fence.deadly).is_false()
	var gate := fence.get_node("Gate") as Sprite2D
	await _until(func() -> bool: return gate.frame == gate.hframes - 1)
	assert_bool((fence.get_node("CollisionShape2D") as CollisionShape2D).disabled).is_true()
	await _until(func() -> bool: return _player.state == Player.State.WALKING)
	# He walks out through the dock door to the yard's stand, the camera
	# panning to the yard as he passes the door, and a press meanwhile never
	# charges the jetpack.
	var yard := _levels_in_play()[-1].get_node("Yard") as Yard
	var camera := _main.get_node("Camera") as ClimbCamera
	_jet(true)
	await _until(func() -> bool: return _player.global_position.x >= yard.door_x())
	await _ticks(2)
	assert_bool(camera.on_shot()).is_true()
	await _until(func() -> bool: return _player.state == Player.State.WAITING)
	_jet(false)
	assert_float(_player.global_position.x).is_equal(yard.stand_x())
	assert_float(_player.global_position.y).is_equal(ground.global_position.y - Player.SIZE.y / 2)
	assert_that(camera.position).is_equal(yard.view().position)
	# There the yard's own worker takes his place and plays the ending's
	# scene, which ends with the camera risen into the sky.
	await _ticks(1)
	assert_bool(_player.visible).is_false()
	assert_bool(yard.is_playing()).is_true()
	# Once he has set his jetpack down it is on the ground only once: he
	# waits on the next clip's first frame, without it.
	var worker := yard.get_node("Worker") as AnimatedSprite2D
	var jetpack := yard.get_node("GroundJetpack") as Sprite2D
	await _until(func() -> bool: return jetpack.visible, _frames(Yard.UNMASK_AT) + 10)
	assert_str(worker.animation).is_equal("unmask")
	assert_int(worker.frame).is_equal(0)
	# It thunks as it topples onto the ground, not before.
	assert_bool(AudioGate.is_open).is_true()
	assert_bool(yard.jetpack_drop_player().playing).is_false()
	await _until(func() -> bool: return jetpack.frame >= Yard.JETPACK_DOWN_FRAME)
	assert_bool(yard.jetpack_drop_player().playing).is_true()
	# Once his mask is down he waits, still standing, on the kneel's first
	# frame, and then kneels only once: he never gets up to kneel again.
	var clips: Array[StringName] = []
	worker.animation_changed.connect(func() -> void: clips.append(worker.animation))
	var mask := yard.get_node("GroundMask") as Sprite2D
	await _until(func() -> bool: return mask.visible, _frames(Yard.KNEEL_AT - Yard.UNMASK_AT) + 10)
	assert_str(worker.animation).is_equal("kneel")
	assert_int(worker.frame).is_equal(0)
	await _until(func() -> bool: return not yard.is_playing(), _frames(Yard.END_AT) + 10)
	assert_array(clips).is_equal([&"kneel", &"kneel_breathe"])
	assert_that(camera.position).is_equal(yard.sky_view().position)
	# He has taken off his jetpack and his mask, left on the ground, and
	# kneels, catching his breath.
	assert_str(worker.animation).is_equal("kneel_breathe")
	# The jetpack has toppled over onto its side; the smoke and dust are gone.
	assert_bool(jetpack.visible).is_true()
	assert_int(jetpack.frame).is_equal(jetpack.hframes - 1)
	assert_bool((yard.get_node("GroundMask") as Sprite2D).visible).is_true()
	assert_bool((yard.get_node("JetpackPuff") as Sprite2D).visible).is_false()
	assert_bool((yard.get_node("DoorDust") as Sprite2D).visible).is_false()
	# Behind him the wall over the dock door has caved in: its rubble blocks
	# the door, and the door's own art is cut to the stump above it.
	var cave_in := yard.get_node("CaveIn") as Sprite2D
	assert_bool(cave_in.visible).is_true()
	assert_int(cave_in.frame).is_equal(cave_in.hframes - 1)
	assert_that(yard.dock_door.region_rect.size.y).is_equal(float(Yard.DOOR_KEPT_ROWS))
	# The dock's canopy has come down off the wall.
	assert_float((yard.get_node("DockCanopy") as Sprite2D).rotation).is_equal_approx(Yard.CANOPY_DROP, 0.0001)
	# Far off, the chimney has toppled.
	var chimney := yard.get_node("Chimney") as Sprite2D
	assert_int(chimney.frame).is_equal(chimney.hframes - 1)
	assert_int(_count(&"charge_started")).is_equal(0)
	assert_str((_main.get_node("HUD/SectionTitle") as SectionTitle).text()) \
			.contains("YOU MADE IT OUT")
	# Then the climb starts over at the bottom of the first section.
	await _until(func() -> bool: return _main.current_section() == sections[0])
	await _until(func() -> bool: return _player.state == Player.State.IDLE)
	assert_int(finished[0]).is_equal(1)
	assert_bool(gauge.visible).is_true()
	assert_bool(_tries().visible).is_true()
	assert_that(_player.global_position) \
			.is_equal(_feet_to_body(_levels_in_play()[0].start.global_position))
	# The camera is back on the climb.
	assert_bool(camera.on_shot()).is_false()
	assert_float(camera.position.x).is_equal(0.0)


func test_every_section_keeps_the_shaft_beside_its_start_platform_clear() -> void:
	var sections: Array[Section] = _main.sections
	for section in sections:
		var level := auto_free(section.levels[0].instantiate()) as Level
		var start := (level.get_node("Start") as Node2D).position
		var ground: Platform = null
		for child in level.get_children():
			var platform := child as Platform
			if platform != null and platform.position.y == start.y \
					and platform.position.x <= start.x \
					and start.x <= platform.position.x + platform.size.x:
				ground = platform
		assert_object(ground).is_not_null()
		# The arrival cabin rides up from the bottom of the screen to stand
		# beside the start platform's left end.
		var shaft := Rect2(ground.position.x - Elevator.SIZE.x, start.y - Elevator.SIZE.y,
				Elevator.SIZE.x, Level.SIZE.y - start.y + Elevator.SIZE.y)
		for child in level.get_children():
			var platform := child as Platform
			if platform != null:
				# A pipe's wall plates are on the wall, behind the cabin.
				var body := platform.drawn_rect()
				if platform.style == Platform.Style.PIPE:
					body = Rect2(platform.position, platform.size)
				assert_bool(body.intersects(shaft)).override_failure_message(
						"%s: %s stands in the arrival elevator's shaft" % [section.title, platform.name]) \
						.is_false()


func test_a_wall_fail_waits_the_wall_restart_delay_for_its_animation() -> void:
	_stand_by_the_left_fence()
	await _settle()
	_player.launch_now(_tuning.charge_time * 0.8, 165.0)
	await _until(func() -> bool: return _count(&"failed") > 0)
	await _ticks(_frames(_tuning.wall_restart_delay) - 5)
	assert_that(_player.state).is_equal(Player.State.DEAD)
	await _ticks(10)
	assert_that(_player.state).is_equal(Player.State.IDLE)


# --- Camera ------------------------------------------------------------------------


func test_the_camera_frames_the_worker_after_every_landing() -> void:
	var platform := _route_platform(_levels_in_play()[1])
	await _drop_onto(platform)
	await _ticks(_frames(_tuning.camera_pan_time) + 2)
	var feet_y := platform.global_position.y
	assert_float(_camera().position.y).is_equal(roundf(feet_y + _tuning.view_below_feet - Level.SIZE.y))


func test_the_camera_rises_with_a_flight_so_the_worker_stays_in_view() -> void:
	# Nothing overhead to bonk on.
	var start_floor := _start_floor()
	for level in _levels_in_play():
		for child in level.get_children():
			if child is Platform and child != start_floor:
				child.collision_layer = 0
	await _settle()
	# x4.0: a full charge straight up flies far above the view it left.
	_player.configure(4.0, Rect2(Vector2.ZERO, Level.SIZE))
	_player.launch_now(_tuning.charge_time, 90.0)
	var highest_view := INF
	for i in 600:
		if _player.state != Player.State.FLYING:
			break
		await get_tree().physics_frame
		var head := _player.global_position.y - Player.SIZE.y / 2.0
		assert_float(head).is_greater_equal(_camera().position.y)
		highest_view = minf(highest_view, _camera().position.y)
	assert_float(highest_view).is_less(_levels_in_play()[0].position.y)


func test_a_jump_falls_out_at_the_bottom_of_the_view_it_left_from() -> void:
	var platform := _route_platform(_levels_in_play()[1])
	await _drop_onto(platform)
	await _until_screen_shown()
	# Nothing left to land on: he drops straight past every platform.
	for level in _levels_in_play():
		for child in level.get_children():
			if child is Platform:
				child.collision_layer = 0
	_player.state = Player.State.FLYING
	await _until(func() -> bool: return _count(&"failed") > 0)
	assert_that(_last(&"failed")).is_equal(&"fall")
	var fall_line := platform.global_position.y + _tuning.view_below_feet
	assert_float(_player.global_position.y).is_between(fall_line, fall_line + 20.0)


# --- Helpers -----------------------------------------------------------------------


## Adds a fan blowing `blow` to level 1, its stream in open air left of the
## start.
# On the web, a looping sound started partway restarts every loop from that
# point, not from its beginning (Godot's web samples): it would roar with only
# the loop's tail. The roar starts at the beginning of its loop.
func test_the_thrust_roar_starts_at_the_beginning_of_its_loop() -> void:
	var thrust := _player.get_node("Sfx/Thrust") as AudioStreamPlayer
	await _settle()
	_jet(true)
	await _ticks(_frames(0.4))
	_jet(false)
	await _until(func() -> bool: return thrust.playing)
	assert_float(thrust.get_playback_position()).is_less(0.1)


func _add_fan(blow: Fan.Blow, strong: bool) -> Fan:
	var fan := Fan.new()
	fan.blow = blow
	fan.strong = strong
	fan.size = Vector2(96, 64)
	fan.position = Vector2(64, 64)
	_level().add_child(fan)
	return fan


## Puts the worker in flight, at rest, with the middle of his body at `center`.
func _start_flight_at(center: Vector2) -> void:
	_player.reset(center + Vector2(0, Player.SIZE.y / 2))
	_player.state = Player.State.FLYING


## Sends `jet` the way a player does (an input event, never the global state).
## Delivered at once: a queued event waits for the next idle frame, and under
## load several physics frames can run before it, so counted holds would
## drift.
func _jet(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"jet"
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Waits out the tuning's settle time, so the next press starts a charge.
func _settle() -> void:
	await _ticks(_frames(_tuning.land_settle_time) + 2)


## Runs physics frames until `done` returns true (fails the test after 10 s).
func _until(done: Callable, frames := 600) -> void:
	for i in frames:
		if done.call():
			return
		await get_tree().physics_frame
	fail("Still waiting after %d physics frames" % frames)


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)


## Stands the worker on a ledge added to level 1 by its left fence: the
## ledge runs from 16 px off the fence's face to 144 px from the screen's
## left, with open air past its right end. The worker stands 56 px out.
## Level 1's reactor stands there, so it is taken away first.
func _stand_by_the_left_fence() -> Platform:
	for reactor in _level().find_children("*", "Reactor", false, false):
		_level().remove_child(reactor)
		reactor.free()
	var ledge := preload("res://platform/platform.tscn").instantiate() as Platform
	ledge.position = Vector2(32, 300)
	ledge.size = Vector2(112, 60)
	_level().add_child(ledge)
	_player.reset(_level().global_position + Vector2(88, 300))
	return ledge


## The platform under level 1's Start marker.
func _start_floor() -> Platform:
	var start := (_level().get_node("Start") as Node2D).global_position
	for child in _level().get_children():
		var platform := child as Platform
		if platform != null and is_equal_approx(platform.global_position.y, start.y) \
				and platform.global_position.x <= start.x \
				and start.x <= platform.global_position.x + platform.size.x:
			return platform
	return null


func _level() -> Level:
	return get_tree().get_first_node_in_group(Level.GROUP)


func _tries() -> TryCounter:
	return _main.get_node("HUD/Tries")


func _camera() -> Camera2D:
	return _main.get_node("Camera")


## Builds the first section whose bottom screen's exit is no checkpoint.
func _enter_first_section_with_stretches() -> void:
	var sections: Array[Section] = _main.sections
	for index in sections.size():
		var bottom: Level = auto_free(sections[index].levels[0].instantiate())
		if not bottom.checkpoint:
			_main.enter_section(index)
			return
	fail("No section has an exit that is no checkpoint")


## A platform of `level` to stand on that is not its checkpoint.
func _route_platform(level: Level) -> Platform:
	for child in level.get_children():
		if child is Platform and not child.exit and not child.deadly:
			return child
	return null


## The levels in the tree, bottom to top.
func _levels_in_play() -> Array[Level]:
	var levels: Array[Level] = []
	for child in _main.get_children():
		if child is Level and not child.is_queued_for_deletion():
			levels.append(child)
	levels.sort_custom(func(a: Level, b: Level) -> bool: return a.position.y > b.position.y)
	return levels


## Drops the worker from just above the middle of `platform` onto it.
func _drop_onto(platform: Platform) -> void:
	await _settle()
	var top := platform.global_position + Vector2(platform.size.x / 2, 0)
	_player.reset(top - Vector2(0, 8))
	_player.state = Player.State.FLYING
	await _until(func() -> bool: return _player.state != Player.State.FLYING)


## Waits until the worker stands again after moving to another screen.
func _until_screen_shown() -> void:
	await _until(func() -> bool: return _player.state == Player.State.WAITING)
	await _until(func() -> bool: return _player.state != Player.State.WAITING)


func _feet_to_body(feet: Vector2) -> Vector2:
	return feet - Vector2(0, Player.SIZE.y / 2)


func _count(signal_name: StringName) -> int:
	return _events.filter(func(event: Array) -> bool: return event[0] == signal_name).size()


## The argument of the last `signal_name` the player sent (null if none).
func _last(signal_name: StringName) -> Variant:
	for i in range(_events.size() - 1, -1, -1):
		if _events[i][0] == signal_name:
			return _events[i][1]
	return null

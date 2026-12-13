extends GdUnitTestSuite
## The thrust gauge's mechanical counters (docs/ART.md, UI): a new multiplier
## rolls the drums through every number between, ticking, and they clunk
## into place on the true number; a change while the gauge is hidden shows
## at once, silently. The needle swings after the aim and rests exactly on
## it. Time runs in physics frames, so every result is exact.

const GAUGE_SCRIPT := preload("res://ui/thrust_gauge/thrust_gauge.gd")

var _tuning := Tuning.current()


func _gauge() -> ThrustGauge:
	var gauge: ThrustGauge = auto_free(GAUGE_SCRIPT.new())
	add_child(gauge)
	return gauge


## Rolls `gauge` to `multiplier` and returns every number it showed on the
## way, in tenths, one per frame, with whether the ticks and the clunk
## played and whether the clunk came only after the last tick.
func _roll(gauge: ThrustGauge, multiplier: float) -> Dictionary:
	var seen: Array[float] = []
	var ticked := false
	var clunked := false
	var ticked_after_clunk := false
	gauge.multiplier = multiplier
	assert_bool(gauge.is_rolling()).is_true()
	for i in _frames(_tuning.gauge_roll_time + 1.0):
		await get_tree().physics_frame
		seen.append(gauge.shown_tenths())
		# Audio runs on the real clock, faster or slower than the frames: each
		# play is stopped once seen, so a sound playing is a new play.
		if gauge.tick_sound().playing:
			ticked = true
			ticked_after_clunk = ticked_after_clunk or clunked
			gauge.tick_sound().stop()
		if gauge.clunk_sound().playing:
			clunked = true
			gauge.clunk_sound().stop()
		if not gauge.is_rolling():
			break
	gauge.tick_sound().stop()
	gauge.clunk_sound().stop()
	return {"seen": seen, "ticked": ticked, "clunked": clunked,
			"ticked_after_clunk": ticked_after_clunk}


func test_a_new_number_rolls_through_every_number_between_and_clunks_into_place() -> void:
	var gauge := _gauge()
	assert_float(gauge.shown_tenths()).is_equal(10.0)
	var roll: Dictionary = await _roll(gauge, 1.5)
	assert_bool(gauge.is_rolling()).is_false()
	assert_float(gauge.shown_tenths()).is_equal(15.0)
	assert_bool(roll.ticked).is_true()
	assert_bool(roll.clunked).is_true()
	assert_bool(roll.ticked_after_clunk).is_false()
	assert_float(gauge.tick_sound().volume_db).is_equal(_tuning.gauge_tick_volume)
	assert_float(gauge.clunk_sound().volume_db).is_equal(_tuning.gauge_clunk_volume)
	# Up through every number on the way, overrunning a little before it
	# drops back into place.
	var seen: Array[float] = roll.seen
	var whole: Array[int] = []
	for tenths in seen:
		if whole.is_empty() or floori(tenths) != whole[-1]:
			whole.append(floori(tenths))
	assert_array(whole.slice(0, 6)).is_equal([10, 11, 12, 13, 14, 15])
	assert_float(seen.max()).is_greater(15.0)
	assert_float(seen.max()).is_less(16.0)


func test_a_lower_number_rolls_the_drums_back() -> void:
	var gauge := _gauge()
	var roll: Dictionary = await _roll(gauge, 0.8)
	assert_float(gauge.shown_tenths()).is_equal(8.0)
	var seen: Array[float] = roll.seen
	assert_float(seen.min()).is_less(8.0)
	assert_float(seen.min()).is_greater(7.0)
	# The ones drum carried from 1 down to 0 as the tenths passed 9 to 0.
	assert_float(ThrustGauge._odometer(9.5, 1)).is_equal(0.5)


func test_a_change_while_hidden_shows_at_once_silently() -> void:
	var gauge := _gauge()
	gauge.visible = false
	gauge.multiplier = 2.3
	assert_bool(gauge.is_rolling()).is_false()
	assert_float(gauge.shown_tenths()).is_equal(23.0)
	assert_bool(gauge.tick_sound().playing).is_false()
	assert_bool(gauge.clunk_sound().playing).is_false()
	gauge.angle_deg = -45
	assert_bool(gauge.is_swinging()).is_false()
	assert_float(gauge.shown_angle()).is_equal(-45.0)


func test_the_needle_swings_after_the_aim_and_rests_exactly_on_it() -> void:
	var gauge := _gauge()
	gauge.angle_deg = 135
	await get_tree().physics_frame
	assert_bool(gauge.is_swinging()).is_true()
	assert_float(gauge.shown_angle()).is_between(90.0, 135.0)
	assert_float(gauge.shown_angle()).is_not_equal(135.0)
	var passed := false
	for i in _frames(1.0):
		await get_tree().physics_frame
		passed = passed or gauge.shown_angle() > 135.0
		if not gauge.is_swinging():
			break
	# A sprung needle: it swings a little past, then settles on the aim.
	assert_bool(passed).is_true()
	assert_bool(gauge.is_swinging()).is_false()
	assert_float(gauge.shown_angle()).is_equal(135.0)


func test_the_drums_turn_like_an_odometer() -> void:
	# A drum turns only while every drum right of it goes from 9 to 0.
	assert_float(ThrustGauge._odometer(58.0, 0)).is_equal(58.0)
	assert_float(ThrustGauge._odometer(58.0, 1)).is_equal(5.0)
	assert_float(ThrustGauge._odometer(59.25, 1)).is_equal(5.25)
	assert_float(ThrustGauge._odometer(199.5, 2)).is_equal(1.5)
	assert_float(ThrustGauge._odometer(189.5, 2)).is_equal(1.0)


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)

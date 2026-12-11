extends GdUnitTestSuite
## The opening (game/intro/intro.gd), run on the real game with its menus on:
## under the title the worker works at the valve with his jetpack on its rack;
## New climb plays the quake (the view shakes and dust falls, the lights cut
## out and come back with the beacon turning, he straps the jetpack on) and
## then the climb begins on the first screen; the quake breaks things (a
## chunk of ceiling crashes down, steam hisses, a cable sparks from then on;
## the panel's lamps chase calmly, go haywire, die with the power and blink
## the alarm on the emergency power);
## a click or Esc skips it and
## never charges or pauses; Continue goes straight on; the shake never moves
## the view the rules use.

const MAIN_SCENE := preload("res://main.tscn")
const SAVE_PATH := "user://intro_test_progress.cfg"
## docs/ART.md, Palette.
const ENDESGA_32: Array[String] = ["181425", "262b44", "3a4466", "5a6988", "8b9bb4",
		"c0cbdc", "ffffff", "3e2731", "733e39", "be4a2f", "d77643", "e4a672", "ead4aa",
		"b86f50", "a22633", "e43b44", "ff0044", "f77622", "feae34", "fee761", "63c74d",
		"3e8948", "265c42", "193c3e", "124e89", "0099db", "2ce8f5", "68386c", "b55088",
		"f6757a", "e8b796", "c28569"]
## The hazard reds, the exit's greens and the reactor's blues.
const MEANINGFUL: Array[String] = ["a22633", "e43b44", "ff0044", "63c74d", "3e8948",
		"265c42", "193c3e", "124e89", "0099db", "2ce8f5"]

var _main: Node
var _player: Player
var _title: TitleScreen
var _camera: ClimbCamera
var _tuning := Tuning.current()
var _charges := 0


func before_test() -> void:
	DirAccess.remove_absolute(SAVE_PATH)


func after_test() -> void:
	get_tree().paused = false
	_jet(false)
	DirAccess.remove_absolute(SAVE_PATH)


func test_under_the_title_he_works_at_the_valve_with_his_jetpack_on_the_rack() -> void:
	await _start()
	var intro := _intro()
	assert_bool(_player.visible).is_false()
	assert_bool(_worker(intro).visible).is_true()
	assert_str(_worker(intro).animation).is_equal("wrench")
	assert_bool(_worker(intro).is_playing()).is_true()
	assert_bool(_hung_jetpack(intro).visible).is_true()
	assert_bool(_beacon(intro).on).is_false()
	# Nothing is broken yet.
	for broken in [&"CeilingChunk", &"ChunkDust", &"SteamLeak", &"CableSparks"]:
		assert_bool((intro.get_node(NodePath(broken)) as Sprite2D).visible) \
				.override_failure_message("%s before the quake" % broken).is_false()
	assert_int(_panel(intro).mood).is_equal(ControlPanel.Mood.CALM)


func test_new_climb_plays_the_quake_then_the_climb_begins_at_the_bottom() -> void:
	await _start()
	var intro := _intro()
	var view: Rect2 = _main._view
	var camera_at := _camera.position
	_choose(&"new_climb")
	await _ticks(1)
	assert_bool(intro.is_playing()).is_true()
	assert_bool(_title.visible).is_false()
	assert_bool(_main.is_playing()).is_false()
	assert_bool(_main.get_node("HUD/Gauge").visible).is_false()
	var shook := false
	var dust := false
	var dark := false
	var beacon_lit_while_playing := false
	var chunk_fell := false
	var chunk_dust := false
	var steam := false
	var moods: Array[ControlPanel.Mood] = []
	var frames := 0
	while intro.is_playing():
		await get_tree().process_frame
		frames += 1
		if not intro.is_playing():
			break
		assert_int(frames).override_failure_message("the opening never ends").is_less(600)
		shook = shook or _camera.offset != Vector2.ZERO
		dust = dust or (intro.get_node("Quake/Sprinkle") as CPUParticles2D).emitting
		dark = dark or _shade(intro).color.a > 0.8
		beacon_lit_while_playing = beacon_lit_while_playing or _beacon(intro).on
		chunk_fell = chunk_fell or (intro.get_node("CeilingChunk") as Sprite2D).visible
		chunk_dust = chunk_dust or (intro.get_node("ChunkDust") as Sprite2D).visible
		steam = steam or (intro.get_node("SteamLeak") as Sprite2D).visible
		if moods.is_empty() or moods.back() != _panel(intro).mood:
			moods.append(_panel(intro).mood)
		# Only the drawing shakes: the view and the fall line stay put.
		assert_vector(_camera.position).is_equal(camera_at)
		assert_bool(_main._view == view).is_true()
		assert_int(_player.state).is_equal(Player.State.WAITING)
	assert_bool(shook).is_true()
	assert_bool(dust).is_true()
	assert_bool(dark).is_true()
	assert_bool(beacon_lit_while_playing).is_true()
	assert_bool(chunk_fell).is_true()
	assert_bool(chunk_dust).is_true()
	assert_bool(steam).is_true()
	assert_array(moods).is_equal([ControlPanel.Mood.CALM, ControlPanel.Mood.HAYWIRE,
			ControlPanel.Mood.DARK, ControlPanel.Mood.ALARM])
	# It lasts about Intro.END_AT.
	assert_float(frames / 60.0).is_between(Intro.END_AT - 0.2, Intro.END_AT + 0.3)
	await _ticks(2)
	assert_bool(_main.is_playing()).is_true()
	assert_int(_main._section).is_equal(0)
	assert_bool(_player.visible).is_true()
	assert_int(_player.state).is_equal(Player.State.IDLE)
	var start: Vector2 = _main._screens[0].start.global_position
	assert_vector(_player.global_position + Vector2(0, Player.SIZE.y / 2.0)).is_equal(start)
	assert_bool(_worker(intro).visible).is_false()
	assert_bool(_hung_jetpack(intro).visible).is_false()
	assert_bool(_beacon(intro).on).is_true()
	assert_float(_shade(intro).color.a).is_equal(0.0)
	assert_bool(_main.get_node("HUD/Gauge").visible).is_true()
	# The section's card comes now, as the climb begins.
	assert_bool((_main.get_node("HUD/SectionTitle") as Control).visible).is_true()
	# From now on the steam hisses and the cable spits sparks now and then;
	# the chunk is gone.
	assert_bool((intro.get_node("SteamLeak") as Sprite2D).visible).is_true()
	assert_bool((intro.get_node("CeilingChunk") as Sprite2D).visible).is_false()
	assert_int(_panel(intro).mood).is_equal(ControlPanel.Mood.ALARM)
	await _until_sparks(intro)
	# The rumble rolls off and the view settles back exactly.
	var quake := intro.get_node("Quake") as Quake
	while quake.is_rumbling():
		await get_tree().process_frame
	assert_vector(_camera.offset).is_equal(Vector2.ZERO)


func test_a_click_skips_the_opening_and_never_charges() -> void:
	await _start()
	var intro := _intro()
	_choose(&"new_climb")
	await _ticks(Intro.QUAKE_AT * 60.0 + 10)
	assert_bool(intro.is_playing()).is_true()
	_jet(true)
	await _ticks(2)
	assert_bool(intro.is_playing()).is_false()
	assert_bool(_main.is_playing()).is_true()
	assert_vector(_camera.offset).is_equal(Vector2.ZERO)
	assert_bool(_hung_jetpack(intro).visible).is_false()
	# Held on, the skipping click never charges.
	await _ticks(_frames(_tuning.land_settle_time) + 10)
	assert_int(_charges).is_equal(0)
	_jet(false)
	await _ticks(_frames(_tuning.land_settle_time) + 2)
	_jet(true)
	await _ticks(2)
	assert_int(_charges).is_equal(1)


func test_esc_skips_the_opening_and_does_not_pause() -> void:
	await _start()
	var intro := _intro()
	_choose(&"new_climb")
	await _ticks(30)
	_key(KEY_ESCAPE)
	await _ticks(2)
	assert_bool(intro.is_playing()).is_false()
	assert_bool(_main.is_playing()).is_true()
	assert_bool(get_tree().paused).is_false()


func test_continue_goes_straight_on_without_the_opening() -> void:
	await _start(Progress.new(0, 1, 3))
	_choose(&"continue")
	await _ticks(2)
	assert_bool(_main.is_playing()).is_true()
	var intro := _intro()
	assert_bool(intro.is_playing()).is_false()
	assert_bool(_worker(intro).visible).is_false()
	assert_bool(_hung_jetpack(intro).visible).is_false()
	assert_bool(_player.visible).is_true()
	assert_bool((intro.get_node("SteamLeak") as Sprite2D).visible).is_true()
	assert_int(_panel(intro).mood).is_equal(ControlPanel.Mood.ALARM)
	await _until_sparks(intro)


func test_a_fail_after_the_opening_restarts_without_it() -> void:
	await _start()
	_choose(&"new_climb")
	await _ticks(2)
	_intro().skip()
	await _ticks(2)
	# A slam: full power into the ground.
	await _ticks(_frames(_tuning.land_settle_time) + 2)
	_player.launch_now(_tuning.charge_time, -90.0)
	await _ticks(_frames(_tuning.slam_restart_delay) + 30)
	assert_int(_main.tries()).is_equal(2)
	var intro := _intro()
	assert_bool(intro.is_playing()).is_false()
	assert_bool(_worker(intro).visible).is_false()
	assert_bool(_player.visible).is_true()


func test_the_panel_lamps_keep_to_the_palette_and_never_mean_danger() -> void:
	for lamp: Color in [ControlPanel.AMBER, ControlPanel.YELLOW]:
		assert_array(ENDESGA_32).contains([lamp.to_html(false)])
		assert_array(MEANINGFUL).not_contains([lamp.to_html(false)])


func test_the_beacon_light_keeps_every_color_in_the_palette_and_its_meaning() -> void:
	var lit: Dictionary = Beacon.LIGHT_MAP
	assert_array(lit.keys()).contains_exactly_in_any_order(ENDESGA_32)
	for color: String in lit:
		assert_array(ENDESGA_32).contains([lit[color]])
		# Only red means kills, green the exit, blue the reactor: they stay,
		# and nothing else turns into them.
		assert_bool(MEANINGFUL.has(lit[color])).is_equal(MEANINGFUL.has(color))
	for kept: String in MEANINGFUL:
		assert_str(lit[kept]).is_equal(kept)


func _start(saved: Progress = null) -> void:
	if saved != null:
		saved.save_to(SAVE_PATH)
	_charges = 0
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.save_path = SAVE_PATH
	add_child(_main)
	_player = _main.get_node("Player")
	_title = _main.get_node("Menus/TitleScreen")
	_camera = _main.get_node("Camera")
	_player.charge_started.connect(func() -> void: _charges += 1)
	await _ticks(2)


func _choose(action: StringName) -> void:
	_title.menu().choose(_title.actions().find(action))


func _intro() -> Intro:
	return _main._intro()


func _worker(intro: Intro) -> AnimatedSprite2D:
	return intro.get_node("Worker")


func _hung_jetpack(intro: Intro) -> Sprite2D:
	return intro.get_node("HungJetpack")


func _beacon(intro: Intro) -> Beacon:
	return intro.get_node("Beacon")


func _panel(intro: Intro) -> ControlPanel:
	return intro.get_node("ControlPanel") as ControlPanel


func _shade(intro: Intro) -> ColorRect:
	return intro.get_node("Dark/Shade")


func _jet(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"jet"
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _key(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: float) -> void:
	for i in roundi(count):
		await get_tree().physics_frame


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)


## Waits until the cable spits sparks: within its longest rest and the spit.
func _until_sparks(intro: Intro) -> void:
	var sparks := intro.get_node("CableSparks") as Sprite2D
	var limit := _frames(Intro.SPARK_REST_MAX + 1.0)
	for i in limit:
		if sparks.visible:
			return
		await get_tree().physics_frame
	fail("the cable never sparked")

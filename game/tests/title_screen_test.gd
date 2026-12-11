extends GdUnitTestSuite
## The title screen, the pause menu and the saved progress (docs/GDD.md, UI
## and Carry-over), run on the real game with its menus on: the game starts
## on the title over the first screen with the worker held still, New climb
## plays the opening first (tests/intro_test.gd), Continue
## goes on from the saved checkpoint, New climb asks before it loses progress,
## Esc pauses, the title theme plays only on the title, the menus click (silent until the first input), a pause drops a charge, and no click on a menu ever charges the
## jetpack.

const MAIN_SCENE := preload("res://main.tscn")
const SAVE_PATH := "user://title_screen_test_progress.cfg"

var _main: Node
var _player: Player
var _title: TitleScreen
var _pause: PauseMenu
var _tuning := Tuning.current()
var _charges := 0
var _launches := 0


func before_test() -> void:
	DirAccess.remove_absolute(SAVE_PATH)
	AudioGate.is_open = false


func after_test() -> void:
	AudioGate.is_open = false
	get_tree().paused = false
	_jet(false)
	DirAccess.remove_absolute(SAVE_PATH)


## Starts the game with `saved` as the progress on disk (null: none).
func _start(saved: Progress = null) -> void:
	if saved != null:
		saved.save_to(SAVE_PATH)
	_charges = 0
	_launches = 0
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.save_path = SAVE_PATH
	add_child(_main)
	_player = _main.get_node("Player")
	_title = _main.get_node("Menus/TitleScreen")
	_pause = _main.get_node("Menus/PauseMenu")
	_player.charge_started.connect(func() -> void: _charges += 1)
	_player.launched.connect(func(_speed: float) -> void: _launches += 1)
	await _ticks(2)


func test_the_game_starts_on_the_title_over_the_first_screen_with_the_worker_held() -> void:
	await _start()
	assert_bool(_title.visible).is_true()
	assert_bool(_main.is_playing()).is_false()
	assert_int(_main._section).is_equal(0)
	assert_bool(_main.get_node("HUD/Gauge").visible).is_false()
	assert_bool(_main.get_node("HUD/Tries").visible).is_false()
	assert_int(_player.state).is_equal(Player.State.WAITING)
	var hint := _main.find_child("ControlsHint", true, false) as ControlsHint
	await _ticks(_frames(_tuning.controls_hint_fade_time) + 2)
	assert_float(hint.modulate.a).is_equal(0.0)
	_jet(true)
	await _ticks(_frames(_tuning.land_settle_time) + 5)
	_jet(false)
	assert_int(_charges).is_equal(0)


func test_without_saved_progress_there_is_no_continue() -> void:
	await _start()
	assert_array(_title.actions()).is_equal([&"new_climb", &"settings", &"credits"])


func test_progress_at_the_start_offers_no_continue() -> void:
	await _start(Progress.new(0, 0))
	assert_array(_title.actions()).is_equal([&"new_climb", &"settings", &"credits"])


func test_new_climb_starts_play_at_the_bottom_with_the_hud_and_the_hint() -> void:
	await _start()
	_title.menu().choose(_title.actions().find(&"new_climb"))
	await _skip_intro()
	assert_bool(_title.visible).is_false()
	assert_bool(_main.is_playing()).is_true()
	assert_bool(_main.get_node("HUD/Gauge").visible).is_true()
	var hint := _main.find_child("ControlsHint", true, false) as ControlsHint
	await _ticks(_frames(_tuning.controls_hint_fade_time) + 2)
	assert_float(hint.modulate.a).is_equal(1.0)
	await _ticks(_frames(_tuning.land_settle_time) + 2)
	_jet(true)
	await _ticks(2)
	assert_int(_charges).is_equal(1)


func test_continue_shows_where_it_goes_on_and_restarts_at_that_checkpoint() -> void:
	await _start(Progress.new(1, 2, 7))
	assert_array(_title.actions()).is_equal([&"continue", &"new_climb", &"settings", &"credits"])
	assert_str(_title.menu().items[0]).is_equal("CONTINUE  2-3")
	_title.menu().choose(0)
	await _ticks(2)
	assert_bool(_main.is_playing()).is_true()
	assert_int(_main._section).is_equal(1)
	assert_int(_main._checkpoint).is_equal(2)
	var start: Vector2 = _main._screens[2].start.global_position
	assert_vector(_player.global_position + Vector2(0, Player.SIZE.y / 2.0)).is_equal(start)
	# The tries go on counting from where they were.
	assert_int(_main.tries()).is_equal(7)
	assert_str((_main.get_node("HUD/Tries") as TryCounter).digits()).is_equal("0007")


func test_new_climb_with_progress_asks_first_and_starting_over_saves_the_bottom() -> void:
	await _start(Progress.new(1, 2))
	_title.menu().choose(_title.actions().find(&"new_climb"))
	await _ticks(1)
	assert_bool(_main.is_playing()).is_false()
	assert_array(_title.actions()).is_equal([&"", &"start_over", &"back"])
	assert_str(_title.menu().items[0]).is_equal("LOSE 2-3?")
	assert_bool(_title.menu().is_button(0)).is_false()
	_title.menu().choose(_title.actions().find(&"back"))
	assert_array(_title.actions()).is_equal([&"continue", &"new_climb", &"settings", &"credits"])
	_title.menu().choose(_title.actions().find(&"new_climb"))
	_title.menu().choose(_title.actions().find(&"start_over"))
	await _skip_intro()
	assert_bool(_main.is_playing()).is_true()
	assert_int(_main._section).is_equal(0)
	assert_int(_main.tries()).is_equal(1)
	var saved := Progress.load_from(SAVE_PATH)
	assert_int(saved.section).is_equal(0)
	assert_int(saved.checkpoint).is_equal(0)
	assert_int(saved.tries).is_equal(1)


func test_a_fail_saves_its_try_at_once() -> void:
	await _start()
	_main.play_from(0, 0)
	await _ticks(_frames(_tuning.land_settle_time) + 5)
	# A full-power burst straight down: a slam.
	_player.launch_now(_tuning.charge_time, -90.0)
	await _ticks(_frames(_tuning.slam_restart_delay) + 5)
	assert_int(_main.tries()).is_equal(2)
	assert_int(Progress.load_from(SAVE_PATH).tries).is_equal(2)


func test_reaching_a_checkpoint_or_a_section_saves_the_restart_point() -> void:
	await _start()
	_main.play_from(0, 0)
	_main._reach_checkpoints(2)
	var saved := Progress.load_from(SAVE_PATH)
	assert_int(saved.section).is_equal(0)
	assert_int(saved.checkpoint).is_equal(_main._checkpoint)
	assert_int(saved.checkpoint).is_greater(0)
	_main.enter_section(2)
	saved = Progress.load_from(SAVE_PATH)
	assert_int(saved.section).is_equal(2)
	assert_int(saved.checkpoint).is_equal(0)


func test_the_title_saves_nothing() -> void:
	await _start()
	assert_object(Progress.load_from(SAVE_PATH)).is_null()


func test_credits_show_and_go_back() -> void:
	await _start()
	_title.menu().choose(_title.actions().find(&"credits"))
	assert_bool(_title.get_node("Credits").visible).is_true()
	assert_array(_title.actions()).is_equal([&"licenses", &"back"])
	_title.menu().cancelled.emit()
	assert_bool(_title.get_node("Credits").visible).is_false()
	assert_array(_title.actions()).is_equal([&"new_climb", &"settings", &"credits"])


func test_the_licenses_show_godot_and_its_components_scroll_and_go_back() -> void:
	await _start()
	_title.menu().choose(_title.actions().find(&"credits"))
	_title.menu().choose(_title.actions().find(&"licenses"))
	var licenses := _title.licenses()
	assert_bool(licenses.visible).is_true()
	assert_bool(_title.get_node("Credits").visible).is_false()
	assert_bool(_title.get_node("Logo").visible).is_false()
	assert_array(_title.actions()).is_equal([&"back"])
	# docs.godotengine.org, "Complying with licenses": the notice, then the
	# engine's license, then its components' copyrights and licenses.
	var text := LicensesCard.text()
	assert_str(text).starts_with(LicensesCard.GODOT_NOTICE)
	assert_str(text).contains(Engine.get_license_text().strip_edges())
	assert_str(text).contains("FreeType").contains("License FTL:")
	assert_str((licenses.get_node("Text") as RichTextLabel).text).is_equal(text)
	# The card and the menu fit on the screen.
	assert_float(_title.menu().position.y + _title.menu().size.y).is_less_equal(Level.SIZE.y)
	assert_float(licenses.position.y).is_greater_equal(0.0)
	await _ticks(2)
	_key(KEY_DOWN)
	await _ticks(1)
	assert_float(licenses.scroll_position()).is_greater(0.0)
	_key(KEY_UP)
	await _ticks(1)
	assert_float(licenses.scroll_position()).is_equal(0.0)
	_key(KEY_ESCAPE)
	assert_bool(licenses.visible).is_false()
	assert_bool(_title.get_node("Credits").visible).is_true()
	assert_int(_title.menu().selected).is_equal(_title.actions().find(&"licenses"))


func test_reaching_the_surface_ends_on_the_title_with_nothing_to_continue() -> void:
	await _start(Progress.new(1, 2))
	var last: int = _main.sections.size() - 1
	_main.play_from(last, 0)
	await _until(func() -> bool: return _player.state == Player.State.IDLE)
	var ground: Platform = _main._screens[-1].exit_platform()
	_player.reset(ground.global_position + Vector2(ground.size.x / 2, -8))
	_player.state = Player.State.FLYING
	await _until(func() -> bool: return _title.visible)
	assert_bool(_main.is_playing()).is_false()
	assert_int(_main._section).is_equal(0)
	assert_bool(_main.get_node("HUD/Gauge").visible).is_false()
	assert_array(_title.actions()).is_equal([&"new_climb", &"settings", &"credits"])
	assert_bool(Progress.load_from(SAVE_PATH).is_past_start()).is_false()


func test_the_menu_ticks_as_the_lamp_moves_thocks_on_a_choice_and_springs_back_on_esc() -> void:
	await _start(Progress.new(1, 2))
	var menu := _title.menu()
	# Keys open the gate themselves (AudioGate reads input before the menu).
	# Each sound is checked right after its input, which the menu handles at
	# once: the sounds last 25-91 ms, which a frame on a busy machine can
	# outlast.
	_key(KEY_DOWN)
	assert_bool(menu.sound(&"move").playing).is_true()
	assert_float(menu.sound(&"move").volume_db).is_equal(_tuning.menu_move_volume)
	assert_bool(menu.sound(&"select").playing).is_false()
	menu.choose(_title.actions().find(&"credits"))
	assert_bool(menu.sound(&"select").playing).is_true()
	assert_float(menu.sound(&"select").volume_db).is_equal(_tuning.menu_select_volume)
	await _ticks(1)
	_key(KEY_ESCAPE)
	assert_bool(menu.sound(&"back").playing).is_true()
	assert_float(menu.sound(&"back").volume_db).is_equal(_tuning.menu_back_volume)
	assert_array(_title.actions()).contains([&"new_climb"])


func test_the_mouse_moving_over_the_menu_before_any_input_is_silent() -> void:
	await _start(Progress.new(1, 2))
	var menu := _title.menu()
	var index := _title.actions().find(&"new_climb")
	assert_int(menu.selected).is_not_equal(index)
	var motion := InputEventMouseMotion.new()
	motion.position = menu.get_global_transform_with_canvas() * menu.glass_rect(index).get_center()
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await _ticks(1)
	assert_int(menu.selected).is_equal(index)
	assert_bool(menu.sound(&"move").playing).is_false()


func test_opening_the_pause_menu_throws_the_switch() -> void:
	await _start()
	_title.menu().choose(_title.actions().find(&"new_climb"))
	await _skip_intro()
	assert_bool(_pause.sound().playing).is_false()
	_key(KEY_ESCAPE)
	await _ticks(1)
	assert_bool(_pause.visible).is_true()
	assert_bool(_pause.sound().playing).is_true()
	assert_float(_pause.sound().volume_db).is_equal(_tuning.pause_volume)


func test_the_title_theme_waits_for_the_first_input_and_fades_in() -> void:
	await _start()
	var music := _title.music()
	assert_str(music.bus).is_equal("Music")
	await _ticks(10)
	assert_bool(music.playing).is_false()
	# The first input opens the gate (AudioGate's own test: tests/fan_sound_test.gd).
	AudioGate.is_open = true
	AudioGate.opened.emit()
	assert_bool(music.playing).is_true()
	assert_float(music.level()).is_less(0.1)
	await _ticks(_frames(_tuning.music_fade_time) + 5)
	assert_float(music.level()).is_equal(1.0)
	assert_float(music.volume_db).is_equal_approx(_tuning.title_theme_volume, 0.01)


func test_the_title_theme_fades_out_when_the_climb_begins_and_comes_back_on_the_title() -> void:
	AudioGate.is_open = true
	await _start()
	var music := _title.music()
	await _ticks(_frames(_tuning.music_fade_time) + 5)
	_title.menu().choose(_title.actions().find(&"new_climb"))
	await _ticks(roundi(_frames(_tuning.music_fade_time) / 2.0))
	assert_bool(music.playing).is_true()
	assert_float(music.level()).is_between(0.2, 0.8)
	await _ticks(_frames(_tuning.music_fade_time))
	assert_bool(music.playing).is_false()
	_main.show_title()
	await _ticks(2)
	assert_bool(music.playing).is_true()
	assert_float(music.get_playback_position()).is_less(0.5)


func test_the_title_theme_loops() -> void:
	assert_bool((TitleMusic.THEME as AudioStreamOggVorbis).loop).is_true()


func test_esc_pauses_on_the_pause_menu_and_esc_again_resumes() -> void:
	await _start()
	_main.play_from(0, 0)
	await _ticks(2)
	_key(KEY_ESCAPE)
	assert_bool(get_tree().paused).is_true()
	assert_bool(_pause.visible).is_true()
	_pause.menu().grab_focus()
	_key(KEY_ESCAPE)
	assert_bool(get_tree().paused).is_false()
	assert_bool(_pause.visible).is_false()


func test_esc_on_the_title_does_not_pause() -> void:
	await _start()
	_key(KEY_ESCAPE)
	assert_bool(get_tree().paused).is_false()
	assert_bool(_pause.visible).is_false()


func test_quit_to_title_goes_back_to_the_first_screen_unpaused() -> void:
	await _start()
	_main.play_from(1, 0)
	await _ticks(2)
	_main.pause()
	_pause.menu().choose(PauseMenu.ACTIONS.find(&"quit"))
	await _ticks(2)
	assert_bool(get_tree().paused).is_false()
	assert_bool(_title.visible).is_true()
	assert_bool(_main.is_playing()).is_false()
	assert_int(_main._section).is_equal(0)
	assert_int(_player.state).is_equal(Player.State.WAITING)
	# The cabin coming up into section 2 was freed: its walk out never puts
	# him back in play under the title.
	await _ticks(_frames(_tuning.elevator_rise_time + 2 * _tuning.elevator_door_time) + 60)
	assert_int(_player.state).is_equal(Player.State.WAITING)


func test_a_pause_drops_a_charge_and_the_held_button_does_not_launch_on_resume() -> void:
	await _start()
	_main.play_from(0, 0)
	await _ticks(_frames(_tuning.land_settle_time) + 2)
	_jet(true)
	await _ticks(10)
	assert_int(_player.state).is_equal(Player.State.CHARGING)
	_main.pause()
	await _ticks(2)
	_main.resume()
	await _ticks(2)
	assert_int(_player.state).is_equal(Player.State.IDLE)
	_jet(false)
	await _ticks(_frames(_tuning.debounce_time) + 5)
	assert_int(_launches).is_equal(0)
	assert_int(_player.state).is_equal(Player.State.IDLE)


func test_clicking_a_menu_button_never_charges_the_jetpack() -> void:
	await _start()
	var menu := _title.menu()
	var index := _title.actions().find(&"new_climb")
	var center := menu.get_global_transform_with_canvas() * menu.glass_rect(index).get_center()
	_click(center, true)
	await _ticks(1)
	_click(center, false)
	await _ticks(1)
	# The opening plays: the next click there skips it, and charges nothing.
	assert_bool(_main.is_playing()).is_false()
	_click(center, true)
	await _ticks(1)
	_click(center, false)
	await _ticks(1)
	assert_bool(_main.is_playing()).is_true()
	await _ticks(_frames(_tuning.land_settle_time) + 5)
	assert_int(_charges).is_equal(0)
	# The same spot charges once the menu and the opening are gone: the clicks
	# that chose New climb and skipped the opening were theirs alone.
	_click(center, true)
	await _ticks(2)
	assert_int(_charges).is_equal(1)
	_click(center, false)


## New climb's opening (the quake), skipped with a click, which never
## charges (tests/intro_test.gd).
func _skip_intro() -> void:
	await _ticks(1)
	_jet(true)
	await _ticks(1)
	_jet(false)
	await _ticks(2)


func _click(at: Vector2, pressed: bool) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.position = at
	click.global_position = at
	Input.parse_input_event(click)
	Input.flush_buffered_events()


func _key(keycode: Key) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode
		key.pressed = pressed
		Input.parse_input_event(key)
		Input.flush_buffered_events()


func _jet(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"jet"
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Waits until `done` is true, failing after a minute of game time.
func _until(done: Callable) -> void:
	for i in Engine.physics_ticks_per_second * 60:
		if done.call():
			return
		await get_tree().physics_frame
	fail("timed out")


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)

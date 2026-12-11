extends GdUnitTestSuite
## The settings (docs/GDD.md, UI): music and sound effects volume, mute and
## fullscreen, from the title screen and the pause menu, run on the real game
## with its menus on. The volumes turn the Music and SFX buses, mute the
## Master bus, and both are kept between visits.

const MAIN_SCENE := preload("res://main.tscn")
const PROGRESS_PATH := "user://settings_test_progress.cfg"
const SETTINGS_PATH := "user://settings_test_settings.cfg"
const DEFAULT_SETTINGS_PATH := "user://settings.cfg"

var _main: Node
var _player: Player
var _title: TitleScreen
var _pause: PauseMenu
var _charges := 0


func before_test() -> void:
	DirAccess.remove_absolute(PROGRESS_PATH)
	DirAccess.remove_absolute(SETTINGS_PATH)
	GameSettings.path = SETTINGS_PATH
	GameSettings.load_saved()


func after_test() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(PROGRESS_PATH)
	DirAccess.remove_absolute(SETTINGS_PATH)
	GameSettings.path = DEFAULT_SETTINGS_PATH
	GameSettings.load_saved()


func _start() -> void:
	_charges = 0
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.save_path = PROGRESS_PATH
	add_child(_main)
	_player = _main.get_node("Player")
	_title = _main.get_node("Menus/TitleScreen")
	_pause = _main.get_node("Menus/PauseMenu")
	_player.charge_started.connect(func() -> void: _charges += 1)
	await _ticks(2)


func test_the_volumes_start_full_and_turn_their_bus_down() -> void:
	var music := AudioServer.get_bus_index(&"Music")
	var sfx := AudioServer.get_bus_index(&"SFX")
	assert_int(GameSettings.music_level).is_equal(GameSettings.LEVELS)
	assert_float(AudioServer.get_bus_volume_db(music)).is_equal_approx(0.0, 0.001)
	GameSettings.set_music_level(5)
	assert_float(AudioServer.get_bus_volume_db(music)).is_equal_approx(GameSettings.level_db(5), 0.001)
	assert_float(GameSettings.level_db(5)).is_less(-6.0)
	assert_bool(AudioServer.is_bus_mute(music)).is_false()
	# All the way down is silence.
	GameSettings.set_sfx_level(0)
	assert_bool(AudioServer.is_bus_mute(sfx)).is_true()
	GameSettings.set_sfx_level(1)
	assert_bool(AudioServer.is_bus_mute(sfx)).is_false()


func test_mute_silences_everything_and_the_settings_are_kept() -> void:
	GameSettings.set_music_level(3)
	GameSettings.set_sfx_level(7)
	GameSettings.set_muted(true)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Master"))).is_true()
	GameSettings.music_level = GameSettings.LEVELS
	GameSettings.muted = false
	GameSettings.load_saved()
	assert_int(GameSettings.music_level).is_equal(3)
	assert_int(GameSettings.sfx_level).is_equal(7)
	assert_bool(GameSettings.muted).is_true()
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Master"))).is_true()


func test_settings_from_the_title_step_with_the_arrows_and_esc_goes_back() -> void:
	await _start()
	var logo: Control = _title.get_node("Logo")
	_title.menu().choose(_title.actions().find(&"settings"))
	var settings := _title.settings()
	assert_bool(settings.visible).is_true()
	assert_bool(_title.menu().visible).is_false()
	assert_bool(logo.visible).is_false()
	var menu := settings.menu()
	assert_array(Array(menu.items)).is_equal(["MUSIC", "SOUNDS", "MUTE OFF", "FULLSCREEN OFF", "BACK"])
	# The music row is lit first: left turns it down a step.
	assert_int(menu.selected).is_equal(settings.actions().find(&"music"))
	_key(KEY_LEFT)
	assert_int(GameSettings.music_level).is_equal(GameSettings.LEVELS - 1)
	_key(KEY_RIGHT)
	_key(KEY_RIGHT)
	assert_int(GameSettings.music_level).is_equal(GameSettings.LEVELS)
	_key(KEY_DOWN)
	_key(KEY_LEFT)
	assert_int(GameSettings.sfx_level).is_equal(GameSettings.LEVELS - 1)
	menu.choose(settings.actions().find(&"mute"))
	assert_bool(GameSettings.muted).is_true()
	assert_str(menu.items[settings.actions().find(&"mute")]).is_equal("MUTE ON")
	_key(KEY_ESCAPE)
	assert_bool(settings.visible).is_false()
	assert_bool(_title.menu().visible).is_true()
	assert_bool(logo.visible).is_true()
	assert_int(_title.menu().selected).is_equal(_title.actions().find(&"settings"))


func test_a_click_on_a_bar_sets_its_level_and_never_charges_the_jetpack() -> void:
	await _start()
	_title.menu().choose(_title.actions().find(&"settings"))
	var settings := _title.settings()
	var menu := settings.menu()
	var row := settings.actions().find(&"sfx")
	var bar := menu.bar_rect(row)
	# The middle of the fourth segment.
	var spot := bar.position + Vector2(3 * (MenuPanel.SEGMENT.x + MenuPanel.SEGMENT_GAP) + 2,
			bar.size.y / 2.0)
	var at := menu.get_global_transform_with_canvas() * spot
	_click(at, true)
	await _ticks(1)
	_click(at, false)
	await _ticks(1)
	assert_int(GameSettings.sfx_level).is_equal(4)
	assert_int(menu.levels[row]).is_equal(4)
	# Left of the bar: off.
	var left := menu.get_global_transform_with_canvas() * Vector2(bar.position.x - 2.0, bar.get_center().y)
	_click(left, true)
	_click(left, false)
	await _ticks(1)
	assert_int(GameSettings.sfx_level).is_equal(0)
	assert_bool(settings.visible).is_true()
	assert_int(_charges).is_equal(0)


func test_settings_from_the_pause_menu_and_esc_goes_back_to_it() -> void:
	await _start()
	_main.play_from(0, 0)
	await _ticks(2)
	_main.pause()
	_pause.menu().choose(PauseMenu.ACTIONS.find(&"settings"))
	assert_bool(_pause.settings().visible).is_true()
	assert_bool(_pause.menu().visible).is_false()
	_key(KEY_ESCAPE)
	# Back on the pause menu, still paused.
	assert_bool(_pause.settings().visible).is_false()
	assert_bool(_pause.menu().visible).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_int(_pause.menu().selected).is_equal(PauseMenu.ACTIONS.find(&"settings"))
	_key(KEY_ESCAPE)
	assert_bool(get_tree().paused).is_false()
	assert_bool(_pause.visible).is_false()


func test_the_pause_menu_opens_on_its_own_page() -> void:
	await _start()
	_main.play_from(0, 0)
	await _ticks(2)
	_main.pause()
	_pause.menu().choose(PauseMenu.ACTIONS.find(&"settings"))
	_main.resume()
	_main.pause()
	assert_bool(_pause.settings().visible).is_false()
	assert_bool(_pause.menu().visible).is_true()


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


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

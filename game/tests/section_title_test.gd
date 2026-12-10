extends GdUnitTestSuite
## The section's name card (ui/section_title), run on the real game: it shows
## the section's number and name when a section starts, for the tuned time,
## never on a restart, and never takes a click from the jetpack.

const MAIN_SCENE := preload("res://main.tscn")

var _main: Node
var _player: Player
var _card: SectionTitle
var _tuning := Tuning.current()
var _charges := 0


func before_test() -> void:
	_charges = 0
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)
	_player = _main.get_node("Player")
	_card = _main.get_node("HUD/SectionTitle")
	_player.charge_started.connect(func() -> void: _charges += 1)


func after_test() -> void:
	var release := InputEventAction.new()
	release.action = &"jet"
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func test_the_game_starts_with_the_first_section_name_card() -> void:
	var first: Section = _main.sections[0]
	assert_str(_card.text()).is_equal("SECTION 1\n%s" % first.title.to_upper())
	assert_bool(_card.visible).is_true()
	await _ticks(_frames(_tuning.section_title_fade_time) + 1)
	assert_float(_card.modulate.a).is_equal(1.0)
	# Still shown for the whole hold, then gone after the fade out.
	await _ticks(_frames(_tuning.section_title_time) - 2)
	assert_float(_card.modulate.a).is_equal(1.0)
	await _ticks(_frames(_tuning.section_title_fade_time) + 4)
	assert_bool(_card.visible).is_false()


func test_the_card_sits_whole_pixels_in_the_top_middle_of_the_screen() -> void:
	var box := (_card.get_child(0) as Control).get_global_rect()
	var screen := _card.get_viewport_rect().size
	assert_float(box.position.x).is_equal(roundf(box.position.x))
	assert_float(box.position.y).is_equal(roundf(box.position.y))
	assert_float(absf(box.get_center().x - screen.x / 2.0)).is_less_equal(0.5)
	assert_float(box.end.y).is_less(screen.y / 2.0)
	# Wide names fit on the screen.
	for index in _main.sections.size():
		_main.enter_section(index)
		box = (_card.get_child(0) as Control).get_global_rect()
		assert_float(box.position.x).is_greater_equal(0.0)
		assert_float(box.end.x).is_less_equal(screen.x)


func test_the_next_section_shows_its_own_name_card() -> void:
	await _until(func() -> bool: return not _card.visible)
	var screens := _main.get_children().filter(func(node: Node) -> bool: return node is Level)
	var top := (screens[-1] as Level).exit_platform()
	await _settle()
	_player.reset(top.global_position + Vector2(top.size.x / 2, -8))
	_player.state = Player.State.FLYING
	var second: Section = _main.sections[1]
	await _until(func() -> bool: return _main.current_section() == second)
	assert_str(_card.text()).is_equal("SECTION 2\n%s" % second.title.to_upper())
	assert_bool(_card.visible).is_true()


func test_a_restart_after_a_fail_shows_no_card() -> void:
	await _until(func() -> bool: return not _card.visible)
	_player.failed.emit(&"fall")
	await _ticks(_frames(_tuning.restart_delay) + 2)
	assert_bool(_card.visible).is_false()


func test_a_click_on_the_card_still_charges_the_jetpack() -> void:
	await _settle()
	var center := (_card.get_child(0) as Control).get_global_rect().get_center()
	assert_bool(_card.visible).is_true()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = center
	click.global_position = center
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	await _ticks(2)
	click = click.duplicate() as InputEventMouseButton
	click.pressed = false
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	assert_int(_charges).is_equal(1)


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

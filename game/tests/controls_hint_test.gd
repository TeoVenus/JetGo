extends GdUnitTestSuite
## The controls hint on the first screen (ui/controls_hint), run on the real
## game: shown when the game starts, clear of the platforms and of the aim
## arrow, gone for good after the first launch, kept through a fail without a
## launch, and never takes a click from the jetpack.

const MAIN_SCENE := preload("res://main.tscn")
## Past the tip of the aim arrow from the worker's middle: its head ends about
## 52 px out (player/aim_arrow.gd).
const ARROW_REACH := 56.0

var _main: Node
var _player: Player
var _hint: ControlsHint
var _tuning := Tuning.current()
var _charges := 0


func before_test() -> void:
	_charges = 0
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)
	_player = _main.get_node("Player")
	_hint = _main.find_child("ControlsHint", true, false) as ControlsHint
	_player.charge_started.connect(func() -> void: _charges += 1)


func after_test() -> void:
	_jet(false)


func test_the_game_starts_with_the_hint_shown() -> void:
	assert_object(_hint).is_not_null()
	assert_bool(_hint.visible).is_true()
	await _ticks(_frames(_tuning.controls_hint_fade_time) + 2)
	assert_float(_hint.modulate.a).is_equal(1.0)


func test_the_hint_sits_whole_pixels_on_screen_clear_of_platforms_and_the_aim_arrow() -> void:
	await _settle()
	var box := _global_rect().grow(1)
	assert_vector(box.position).is_equal(box.position.round())
	var view := Rect2(_main.get_node("Camera").global_position, Level.SIZE)
	assert_bool(view.encloses(box)).override_failure_message("%s is not in %s" % [box, view]).is_true()
	var level := _hint.get_parent() as Level
	for child in level.get_children():
		var platform := child as Platform
		if platform != null:
			var rect := Rect2(level.to_global(platform.drawn_rect().position), platform.drawn_rect().size)
			assert_bool(box.intersects(rect)).override_failure_message(
					"the hint %s overlaps %s" % [box, platform.name]).is_false()
	assert_float(box.end.y).is_less(_player.global_position.y - ARROW_REACH)


func test_the_first_launch_fades_it_out_for_good() -> void:
	await _settle()
	var launched := [false]
	_player.launched.connect(func(_speed: float) -> void: launched[0] = true)
	_jet(true)
	await _ticks(10)
	_jet(false)
	# The release launches once its debounce has passed.
	await _until(func() -> bool: return launched[0])
	assert_bool(_hint.gone()).is_true()
	await _ticks(_frames(_tuning.controls_hint_fade_time) + 2)
	assert_bool(_hint.visible).is_false()
	# Back on the start after a fail, it stays gone.
	_player.failed.emit(&"fall")
	await _ticks(_frames(_tuning.restart_delay) + 4)
	assert_bool(_hint.visible).is_false()


func test_a_fail_without_a_launch_keeps_it() -> void:
	await _settle()
	# Held until the jetpack explodes: a fail, but no launch.
	_jet(true)
	var failed := [false]
	_player.failed.connect(func(_kind: StringName) -> void: failed[0] = true)
	await _until(func() -> bool: return failed[0])
	_jet(false)
	await _ticks(_frames(_tuning.explode_restart_delay) + 4)
	assert_bool(_hint.gone()).is_false()
	assert_bool(_hint.visible).is_true()
	assert_float(_hint.modulate.a).is_equal(1.0)


func test_a_click_on_the_hint_still_charges_the_jetpack() -> void:
	await _settle()
	var center := _hint.get_global_transform_with_canvas() * _hint.rect().get_center()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = center
	click.global_position = center
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	await _ticks(2)
	assert_int(_charges).is_equal(1)
	click = click.duplicate() as InputEventMouseButton
	click.pressed = false
	Input.parse_input_event(click)
	Input.flush_buffered_events()


func _global_rect() -> Rect2:
	return Rect2(_hint.to_global(_hint.rect().position), _hint.rect().size)


func _jet(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"jet"
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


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

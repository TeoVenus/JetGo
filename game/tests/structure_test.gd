extends GdUnitTestSuite
## The structure layer from docs/ART.md (Structure), checked on the real
## game: each section shows its own sheet (or none), and the layer sits
## between the back wall and the levels in depth, in draw order and in
## scroll speed, so it reads as the plane between them.

const MAIN_SCENE := preload("res://main.tscn")

var _main: Node


func before_test() -> void:
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)


func test_each_section_shows_its_own_structure_or_none() -> void:
	var structure := _main.get_node("Structure") as Parallax2D
	var frame := _main.get_node("Structure/Frame") as Sprite2D
	var sections: Array[Section] = _main.sections
	var shown := 0
	for index in sections.size():
		_main.enter_section(index)
		var sheet := sections[index].structure
		assert_bool(structure.visible).override_failure_message(
				"section %d: structure shown %s, has a sheet %s"
				% [index + 1, structure.visible, sheet != null]).is_equal(sheet != null)
		if sheet == null:
			assert_object(frame.texture).is_null()
		else:
			assert_object(frame.texture).is_same(sheet)
			shown += 1
	assert_int(shown).is_greater(0)


func test_structure_sits_between_the_wall_and_the_levels() -> void:
	var background := _main.get_node("Background") as Parallax2D
	var structure := _main.get_node("Structure") as Parallax2D
	assert_int(structure.z_index).is_greater(background.z_index)
	assert_int(structure.z_index).is_less(Platform.PLATES_Z)
	assert_float(structure.scroll_scale.y).is_greater(background.scroll_scale.y)
	assert_float(structure.scroll_scale.y).is_less(1.0)


func test_every_structure_sheet_repeats_on_the_layer_and_covers_the_view() -> void:
	var structure := _main.get_node("Structure") as Parallax2D
	var frame := _main.get_node("Structure/Frame") as Sprite2D
	var period := structure.repeat_size.y
	# One period more than the view, so the repeat never shows a gap.
	assert_float(frame.region_rect.size.y).is_greater_equal(Level.SIZE.y + period)
	assert_float(fmod(frame.region_rect.size.y, period)).is_equal(0.0)
	assert_int(frame.texture_repeat).is_equal(CanvasItem.TEXTURE_REPEAT_ENABLED)
	var sections: Array[Section] = _main.sections
	for section in sections:
		if section.structure == null:
			continue
		assert_int(section.structure.get_width()).is_equal(int(Level.SIZE.x))
		assert_int(section.structure.get_height()).is_equal(int(period))

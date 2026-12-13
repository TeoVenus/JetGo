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


func test_no_wall_feature_or_hung_piece_stands_behind_the_structure() -> void:
	var wall := _main.get_node("Background/Wall") as SectionWall
	var sections: Array[Section] = _main.sections
	for index in sections.size():
		_main.enter_section(index)
		var sheet := sections[index].structure
		if sheet == null:
			continue
		var image := sheet.get_image()
		var tile := Vector2(wall.tile_set.tile_size)
		for cell in wall.get_used_cells():
			if wall.get_cell_atlas_coords(cell) == SectionWall.PLAIN:
				continue
			var left := cell.x * tile.x + SectionWall.FEATURE_AREA.position.x
			assert_bool(_covers(image, left, SectionWall.FEATURE_AREA.size.x)) \
					.override_failure_message("section %d: feature at %s behind the structure"
						% [index + 1, cell]).is_false()
		for piece in wall.hung_pieces():
			assert_bool(_covers(image, piece.position.x, piece.texture.get_width())) \
					.override_failure_message("section %d: %s behind the structure"
						% [index + 1, piece.texture.resource_path]).is_false()


## Whether the structure `image` draws anything in the columns from `left`,
## `width` wide.
func _covers(image: Image, left: float, width: float) -> bool:
	for x in range(maxi(0, int(left)), mini(image.get_width(), int(left + width))):
		for y in image.get_height():
			if image.get_pixel(x, y).a > 0.0:
				return true
	return false

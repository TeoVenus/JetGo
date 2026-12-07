extends GdUnitTestSuite
## The back wall's layout rule from docs/ART.md (Backgrounds), checked on the
## real game: in every view the camera rests on, no wall feature shows behind
## a platform or a fan housing, so they always stand on plain wall. The wall
## is read where the real Parallax2D draws it, not recomputed.

const MAIN_SCENE := preload("res://main.tscn")

var _main: Node


func before_test() -> void:
	_main = auto_free(MAIN_SCENE.instantiate())
	add_child(_main)


func test_no_wall_feature_shows_behind_a_platform_or_fan_in_any_resting_view() -> void:
	var camera := _main.get_node("Camera") as Camera2D
	var background := _main.get_node("Background") as Parallax2D
	var wall := _main.get_node("Background/Wall") as TileMapLayer
	var sections: Array[Section] = _main.sections
	for index in sections.size():
		_main.enter_section(index)
		await get_tree().process_frame
		var levels := _levels_in_play()
		var solid: Array[Rect2] = []
		var feet: Array[float] = []
		for level in levels:
			for child in level.get_children():
				var platform := child as Platform
				if platform != null:
					solid.append(_global(level, platform.drawn_rect()))
					if not platform.deadly:
						feet.append(platform.global_position.y)
				var fan := child as Fan
				if fan != null:
					solid.append(_global(level, fan.drawn_rect()))
		for feet_y in feet:
			var view := ClimbCamera.view_for(feet_y, camera.lowest_top, camera.highest_top)
			camera.frame(view.position.y, true)
			await get_tree().process_frame
			await get_tree().process_frame
			for cell in wall.get_used_cells():
				if wall.get_cell_atlas_coords(cell) == SectionWall.PLAIN:
					continue
				var tile := Vector2(wall.tile_set.tile_size)
				var corner := wall.to_global(wall.map_to_local(cell) - tile / 2.0)
				# The Parallax2D repeats the layout above and below.
				for copy in [-1, 0, 1]:
					var feature := Rect2(corner + SectionWall.FEATURE_AREA.position
							+ Vector2(0, copy * background.repeat_size.y), SectionWall.FEATURE_AREA.size)
					var seen := feature.intersection(view)
					if not seen.has_area():
						continue
					for rect in solid:
						assert_bool(seen.intersects(rect)).override_failure_message(
								"%s, standing at y %d: the feature in cell %s shows behind %s"
								% [sections[index].title, feet_y, cell, rect]).is_false()


func _global(level: Level, rect: Rect2) -> Rect2:
	return Rect2(level.to_global(rect.position), rect.size)


func _levels_in_play() -> Array[Level]:
	var levels: Array[Level] = []
	for child in _main.get_children():
		if child is Level and not child.is_queued_for_deletion():
			levels.append(child)
	return levels

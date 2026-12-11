extends GdUnitTestSuite
## The back wall's layout rule from docs/ART.md (Backgrounds), checked on the
## real game: in every view the camera rests on, no wall feature shows behind
## a platform or a fan housing, and no window behind a platform that stands
## still, so they always stand on plain wall. The wall
## is read where the real Parallax2D draws it, not recomputed.

const MAIN_SCENE := preload("res://main.tscn")

var _main: Node


func before_test() -> void:
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	add_child(_main)


func test_no_wall_feature_or_window_shows_behind_a_platform_in_any_resting_view() -> void:
	var camera := _main.get_node("Camera") as Camera2D
	var background := _main.get_node("Background") as Parallax2D
	var wall := _main.get_node("Background/Wall") as TileMapLayer
	var sections: Array[Section] = _main.sections
	for index in sections.size():
		_main.enter_section(index)
		await get_tree().process_frame
		var levels := _levels_in_play()
		var solid: Array[Rect2] = []
		var standing: Array[Rect2] = []
		var feet: Array[float] = []
		for level in levels:
			for child in level.get_children():
				var platform := child as Platform
				if platform != null:
					solid.append(_global(level, platform.drawn_rect()))
					if platform is not MovingPlatform:
						standing.append(_global(level, platform.drawn_rect()))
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
				var coords := wall.get_cell_atlas_coords(cell)
				if coords == SectionWall.PLAIN:
					continue
				# A window (row 1 on) only has to keep clear of standing platforms.
				var window := coords.y >= 1
				var kind := "window" if window else "feature"
				var tile := Vector2(wall.tile_set.tile_size)
				var corner := wall.to_global(wall.map_to_local(cell) - tile / 2.0)
				# The Parallax2D repeats the layout above and below.
				for copy in [-1, 0, 1]:
					var feature := Rect2(corner + SectionWall.FEATURE_AREA.position
							+ Vector2(0, copy * background.repeat_size.y), SectionWall.FEATURE_AREA.size)
					var seen := feature.intersection(view)
					if not seen.has_area():
						continue
					for rect in standing if window else solid:
						assert_bool(seen.intersects(rect)).override_failure_message(
								"%s, standing at y %d: the %s in cell %s shows behind %s"
								% [sections[index].title, feet_y, kind, cell, rect]).is_false()


## Each level's wall pieces (safety signs, the crane hook): on the wall where
## the level places them while the worker stands on its start. Signs,
## scrolling with the wall, are never behind a platform or a fan housing, and
## never two at once, in any view the camera rests on. No sign is ever
## repeated: one warning is enough.
func test_wall_pieces_show_where_placed_and_signs_once_one_at_a_time_never_behind_a_platform() -> void:
	var camera := _main.get_node("Camera") as Camera2D
	var background := _main.get_node("Background") as Parallax2D
	var wall := _main.get_node("Background/Wall") as SectionWall
	var sections: Array[Section] = _main.sections
	var total := 0
	var textures := {}
	for index in sections.size():
		_main.enter_section(index)
		await get_tree().process_frame
		var levels := _levels_in_play()
		var placed: Array[WallPiece] = []
		var solid: Array[Rect2] = []
		var feet: Array[float] = []
		for level in levels:
			for child in level.get_children():
				if child is WallPiece:
					placed.append(child)
				var platform := child as Platform
				if platform != null:
					solid.append(_global(level, platform.drawn_rect()))
					if not platform.deadly:
						feet.append(platform.global_position.y)
				var fan := child as Fan
				if fan != null:
					solid.append(_global(level, fan.drawn_rect()))
		var bolted := wall.hung_pieces()
		assert_int(bolted.size()).is_equal(placed.size())
		for safety_sign in placed:
			if safety_sign is not SafetySign:
				continue
			total += 1
			assert_bool(textures.has(safety_sign.texture)).override_failure_message(
					"%s repeats a sign" % safety_sign.name).is_false()
			textures[safety_sign.texture] = true
		# On the same wall, signs keep their places to each other in every view.
		for i in bolted.size():
			for j in range(i + 1, bolted.size()):
				var a := Rect2(bolted[i].position, bolted[i].texture.get_size())
				var b := Rect2(bolted[j].position, bolted[j].texture.get_size())
				assert_bool(a.intersects(b)).override_failure_message("%s: %s overlaps %s on the wall"
						% [sections[index].title, placed[i].name, placed[j].name]).is_false()
		# Standing on its level's start, each sign shows where the level puts it.
		for i in placed.size():
			var level := placed[i].get_parent() as Level
			var start := level.start.global_position.y
			camera.frame(ClimbCamera.view_for(start, camera.lowest_top, camera.highest_top).position.y, true)
			await get_tree().process_frame
			await get_tree().process_frame
			assert_vector(_shown(bolted[i], background, start).position) \
					.override_failure_message("%s: %s shows at %s" % [level.name, placed[i].name,
							_shown(bolted[i], background, start).position]) \
					.is_equal(placed[i].global_position)
		for feet_y in feet:
			var view := ClimbCamera.view_for(feet_y, camera.lowest_top, camera.highest_top)
			camera.frame(view.position.y, true)
			await get_tree().process_frame
			await get_tree().process_frame
			var in_view: Array[String] = []
			for i in bolted.size():
				if placed[i] is not SafetySign:
					continue
				var seen := _shown(bolted[i], background, feet_y).intersection(view)
				if not seen.has_area():
					continue
				in_view.append(placed[i].name)
				for rect in solid:
					assert_bool(seen.intersects(rect)).override_failure_message(
							"%s, standing at y %d: %s shows behind %s" % [sections[index].title,
							feet_y, placed[i].name, rect]).is_false()
			# One sign at a time: more reads as clutter.
			assert_int(in_view.size()).override_failure_message("%s, standing at y %d: %s all show"
					% [sections[index].title, feet_y, in_view]).is_less_equal(1)
	assert_int(total).is_greater(0)


## A wall piece hanging from above (the Loading Bay's crane hook) runs out of
## the top of every view the camera rests on that shows it: its chain never
## ends in mid-air.
func test_hanging_wall_pieces_never_show_their_top() -> void:
	var camera := _main.get_node("Camera") as Camera2D
	var background := _main.get_node("Background") as Parallax2D
	var wall := _main.get_node("Background/Wall") as SectionWall
	var sections: Array[Section] = _main.sections
	var hanging := 0
	for index in sections.size():
		_main.enter_section(index)
		await get_tree().process_frame
		var placed: Array[WallPiece] = []
		var feet: Array[float] = []
		for level in _levels_in_play():
			for child in level.get_children():
				if child is WallPiece:
					placed.append(child)
				var platform := child as Platform
				if platform != null and not platform.deadly:
					feet.append(platform.global_position.y)
		var hung := wall.hung_pieces()
		for feet_y in feet:
			var view := ClimbCamera.view_for(feet_y, camera.lowest_top, camera.highest_top)
			camera.frame(view.position.y, true)
			await get_tree().process_frame
			await get_tree().process_frame
			for i in hung.size():
				if not placed[i].hangs_from_above:
					continue
				for shown in _copies(hung[i], background, feet_y):
					if shown.intersects(view):
						assert_float(shown.position.y).override_failure_message(
								"%s, standing at y %d: the top of %s shows at %d" % [sections[index].title,
								feet_y, placed[i].name, shown.position.y]).is_less(view.position.y)
		for piece in placed:
			if piece.hangs_from_above:
				hanging += 1
	assert_int(hanging).is_greater(0)


func test_a_floor_slab_lies_under_each_checkpoint_where_the_wall_changes_floor() -> void:
	var camera := _main.get_node("Camera") as Camera2D
	var wall := _main.get_node("Background/Wall") as SectionWall
	var sections: Array[Section] = _main.sections
	for index in sections.size():
		_main.enter_section(index)
		await get_tree().process_frame
		var floors := wall.tile_set.get_source_count()
		var changes := wall.floor_changes()
		var checkpoints: Array[Platform] = []
		var levels := _levels_in_play()
		for level in levels.slice(0, -1):
			if level.checkpoint:
				checkpoints.append(level.exit_platform())
		assert_int(changes.size()).override_failure_message(
				"%s: %d floors need %d changes" % [sections[index].title, floors, floors - 1]) \
				.is_equal(mini(floors - 1, checkpoints.size()))
		var tile := float(wall.tile_set.tile_size.y)
		var slab_height := float(sections[index].floor_slab.get_height()) if changes.size() > 0 else 0.0
		for k in changes.size():
			var feet_y := checkpoints[k].global_position.y
			camera.frame(ClimbCamera.view_for(feet_y, camera.lowest_top, camera.highest_top).position.y, true)
			await get_tree().process_frame
			await get_tree().process_frame
			var label := "%s, checkpoint %d" % [sections[index].title, k + 1]
			# Standing on the checkpoint, the slab's top is just under his feet.
			var slab_top := wall.to_global(Vector2(0, changes[k] - slab_height / 2.0)).y
			# The Parallax2D draws the layout once more above and below.
			var repeat := (_main.get_node("Background") as Parallax2D).repeat_size.y
			slab_top += roundf((feet_y - slab_top) / repeat) * repeat
			assert_float(slab_top - feet_y).override_failure_message(
					"%s: the slab's top is %.1f px under the feet" % [label, slab_top - feet_y]) \
					.is_equal_approx(SectionWall.SLAB_BELOW_FEET, 1.0)
			var below := wall.local_to_map(Vector2(0, changes[k] + 1))
			var above := wall.local_to_map(Vector2(0, changes[k] - tile - 1))
			assert_int(wall.get_cell_source_id(below)).override_failure_message(
					"%s: the wall under the slab is not floor %d" % [label, k + 1]) \
					.is_equal(wall.tile_set.get_source_id(k))
			assert_int(wall.get_cell_source_id(above)).override_failure_message(
					"%s: the wall over the slab is not floor %d" % [label, k + 2]) \
					.is_equal(wall.tile_set.get_source_id(k + 1))
			# The row the change cuts through shows no feature or window.
			for column in ceili(Level.SIZE.x / tile):
				var cut := Vector2i(column, below.y)
				var coords := wall.get_cell_atlas_coords(cut)
				assert_bool(coords == SectionWall.PLAIN).override_failure_message(
						"%s: a feature or window in %s, cut by the floor change" % [label, cut]).is_true()


func test_the_offices_windows_stand_in_a_grid_take_turns_and_open_their_blinds_going_up() -> void:
	var wall := _main.get_node("Background/Wall") as SectionWall
	var sections: Array[Section] = _main.sections
	_main.enter_section(sections.find_custom(func(section: Section) -> bool:
			return section.title == "Control Room"))
	await get_tree().process_frame
	var windows: Array[Vector2i] = []
	for cell in wall.get_used_cells():
		if wall.get_cell_atlas_coords(cell).y >= 1:
			windows.append(cell)
	assert_int(windows.size()).is_greater_equal(3)
	for cell in windows:
		assert_int(cell.x % SectionWall.WINDOW_COLUMN_STEP).override_failure_message(
				"the window in %s is off the grid" % cell).is_zero()
	# Lowest first: the step never goes back down.
	windows.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y)
	for i in range(1, windows.size()):
		assert_int(wall.get_cell_atlas_coords(windows[i]).x).override_failure_message(
				"the window in %s is darker than one below it" % windows[i]) \
				.is_greater_equal(wall.get_cell_atlas_coords(windows[i - 1]).x)
	var steps := windows.map(func(cell: Vector2i) -> int: return wall.get_cell_atlas_coords(cell).x)
	assert_int(steps.min()).is_equal(0)
	assert_int(steps.max()).is_equal(2)
	# Both views show, and no window shows the same view as its neighbour in
	# the grid, beside it or over it.
	var views := windows.map(func(cell: Vector2i) -> int: return wall.get_cell_atlas_coords(cell).y)
	assert_int(views.min()).is_equal(1)
	assert_int(views.max()).is_equal(2)
	for a in windows:
		for b in windows:
			var gap := (b - a).abs()
			if gap == Vector2i(SectionWall.WINDOW_COLUMN_STEP, 0) or gap == Vector2i(0, 1):
				assert_int(wall.get_cell_atlas_coords(a).y).override_failure_message(
						"the windows in %s and %s show the same view" % [a, b]) 						.is_not_equal(wall.get_cell_atlas_coords(b).y)


## The platforms' top and body colors mean "you can stand here": no back wall
## (and no daylight in it) may use them, or it reads as a platform.
func test_no_back_wall_uses_a_platform_color() -> void:
	var platform_colors: Array[Color] = [Color("c0cbdc"), Color("8b9bb4"), Color.WHITE]
	var sections: Array[Section] = _main.sections
	for section in sections:
		for i in section.wall_tiles.get_source_count():
			var atlas := section.wall_tiles.get_source(section.wall_tiles.get_source_id(i)) as TileSetAtlasSource
			var image := atlas.texture.get_image()
			var found := {}
			for y in image.get_height():
				for x in image.get_width():
					var pixel := image.get_pixel(x, y)
					if pixel.a > 0.0 and pixel in platform_colors:
						found[pixel.to_html(false)] = true
			assert_array(found.keys()).override_failure_message("%s: %s uses platform colors %s"
					% [section.title, atlas.texture.resource_path, found.keys()]).is_empty()


## Where `sprite`, hung on the wall, shows in the world now: the copy of
## the Parallax2D's repeat nearest `near_y` (by its whole extent, so a tall
## piece like the crane hook's chain is judged by all of it, not its top).
func _shown(sprite: Sprite2D, background: Parallax2D, near_y: float) -> Rect2:
	var best := Rect2()
	var best_gap := INF
	for copy in _copies(sprite, background, near_y):
		var gap := maxf(0.0, maxf(copy.position.y - near_y, near_y - copy.end.y))
		if gap < best_gap:
			best_gap = gap
			best = copy
	return best


## The copies of `sprite` the Parallax2D's repeat draws around `near_y`.
func _copies(sprite: Sprite2D, background: Parallax2D, near_y: float) -> Array[Rect2]:
	var at := sprite.global_position
	var repeat := background.repeat_size.y
	var k := roundf((near_y - at.y) / repeat)
	var copies: Array[Rect2] = []
	for offset in [-1.0, 0.0, 1.0]:
		copies.append(Rect2(at + Vector2(0, (k + offset) * repeat), sprite.texture.get_size()))
	return copies


func _global(level: Level, rect: Rect2) -> Rect2:
	return Rect2(level.to_global(rect.position), rect.size)


func _levels_in_play() -> Array[Level]:
	var levels: Array[Level] = []
	for child in _main.get_children():
		if child is Level and not child.is_queued_for_deletion():
			levels.append(child)
	return levels

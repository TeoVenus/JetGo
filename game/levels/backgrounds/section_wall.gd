class_name SectionWall
extends TileMapLayer
## A section's back wall (see docs/ART.md, Backgrounds): plain plate tiles
## everywhere, and feature tiles (a hatch, a vent...) spread over the open
## wall, never behind a platform or a fan housing in any view the camera
## rests on, so they always stand on plain wall. Presentation only: laid out once from the play order
## by the rules node; the parent Parallax2D repeats the layout endlessly.
##
## Each atlas source of the TileSet is one floor's wall, bottom floor first:
## a section with one source has one wall all the way up. Floor k begins at
## the section's k-th checkpoint: a concrete floor slab (`slab`) is drawn
## across the wall there, its top `SLAB_BELOW_FEET` under the checkpoint's
## top as the worker standing on it sees it, and the floors meet behind its
## middle. The tile row the change cuts through keeps the floor below's plain
## tile, with the floor above's drawn over its upper part, and no feature.
##
## Each atlas holds the plain tile at (0, 0) and the features after it in the
## same row. Any further rows hold a window, one view per row (the Offices:
## two skylines), in steps that change going up the floor, lowest first (from
## blinds shut to open, so daylight grows toward the surface). The views take
## turns along the grid, so no window shows the same view as its neighbours. Windows are set in an orderly grid,
## every `WINDOW_COLUMN_STEP`-th column from the first in every row, like an
## office front, and left out where a standing platform would hide one in a
## resting view or a floor change cuts the row. All tiles of a floor share
## the same edges, so any layout is seamless.
##
## The levels' wall pieces (WallPiece: safety signs, the crane hook) are hung
## on here too, each where it shows in its level while the worker stands on
## the level's start, and no feature or window is laid under one.

const PLAIN := Vector2i(0, 0)
## Where every feature and window is drawn inside its tile.
const FEATURE_AREA := Rect2(36, 36, 56, 56)
## Windows go in every this-many-th column, from the first.
const WINDOW_COLUMN_STEP := 2
## Fixed, so the wall looks the same on every run.
const LAYOUT_SEED := 7
## How far a floor slab's top is under the checkpoint's top, in the view of
## the worker standing on it: a storey's floor just under his feet, never
## level with the platform top he stands on.
const SLAB_BELOW_FEET := 16.0

## Share of the tiles that get a feature, where the platforms leave room.
@export_range(0.0, 0.5, 0.01) var feature_share := 0.25

## The floor slab drawn across the wall where one floor's wall meets the
## next, centered on that line and repeated across the screen. Set by the
## rules node from the section.
var slab: Texture2D

## The wall's own y of every floor change, bottom floor first.
var _floor_changes: Array[float] = []
## The wall's own top and bottom of the laid rows.
var _laid := Vector2.ZERO
var _slabs: Node2D
var _pieces: Node2D

@onready var _parallax := get_parent() as Parallax2D


## Lays the wall out behind `levels`, placed as the rules node places them:
## the first level's top at 0, each next one with its Start on the exit.
func lay_out(levels: Array[PackedScene]) -> void:
	clear()
	var climb := _climb(levels)
	var rests: Array[float] = climb.rests
	var drawn: Array[Rect2] = climb.drawn
	var standing: Array[Rect2] = climb.standing
	var checkpoints: Array[Vector2] = climb.checkpoints
	var tile := Vector2(tile_set.tile_size)
	var columns := ceili(Level.SIZE.x / tile.x)
	# The wall moves at scroll_scale of the camera: a view resting with its
	# top at `top` shows the wall from scroll * top down.
	var scroll := _parallax.scroll_scale.y
	var pieces := _place_pieces(climb.pieces, scroll)
	var first_row := floori(scroll * rests.min() / tile.y)
	# Every hung piece lies whole inside the laid rows, or the repeat would
	# wrap its far end (the crane hook's chain top) round to the other end.
	for rect in pieces:
		first_row = mini(first_row, floori(rect.position.y / tile.y))
	var rows := ceili(Level.SIZE.y / tile.y) - first_row
	_parallax.repeat_size = Vector2(0, rows * tile.y)
	_laid = Vector2(first_row, first_row + rows) * tile.y

	# Where the wall shows each checkpoint's top in the view of the worker
	# standing on it, and the slab under it.
	var slab_height := float(slab.get_height()) if slab != null else 0.0
	_floor_changes.clear()
	for k in mini(tile_set.get_source_count() - 1, checkpoints.size()):
		var feet_y := checkpoints[k].x
		var view_top := checkpoints[k].y
		_floor_changes.append(roundf(feet_y - (1.0 - scroll) * view_top
				+ SLAB_BELOW_FEET + slab_height / 2.0))

	var open: Array[Vector2i] = []
	for row in range(first_row, first_row + rows):
		for column in columns:
			var cell := Vector2i(column, row)
			var source := _source(cell)
			set_cell(cell, source, PLAIN)
			if _cut(cell) or _under_piece(cell, tile, rows, pieces):
				continue
			var window := _window(source, cell)
			if column % WINDOW_COLUMN_STEP == 0 and window != PLAIN:
				if not _covered(cell, tile, rows, scroll, rests, standing):
					set_cell(cell, source, window)
			elif not _covered(cell, tile, rows, scroll, rests, drawn):
				open.append(cell)
	_update_slabs()

	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT_SEED
	_shuffle(open, rng)
	var wanted := roundi(feature_share * columns * rows)
	var placed: Array[Vector2i] = []
	# Taken in turn on each floor, so every floor shows all its features.
	var next_feature := {}
	for cell in open:
		if placed.size() >= wanted:
			break
		if placed.any(func(other: Vector2i) -> bool: return _touching(cell, other, rows)):
			continue
		var source := _source(cell)
		var features := _feature_tiles(source)
		if features.is_empty():
			continue
		var turn: int = next_feature.get(source, 0)
		next_feature[source] = turn + 1
		set_cell(cell, source, features[turn % features.size()])
		placed.append(cell)


## The wall's own y of every floor change, bottom floor first.
func floor_changes() -> Array[float]:
	return _floor_changes


## The atlas source (the floor) of `cell`: one floor up for every change at
## or below its bottom edge. A row a change cuts through belongs to the floor
## below.
func _source(cell: Vector2i) -> int:
	var bottom := (cell.y + 1) * tile_set.tile_size.y
	var floor_index := 0
	for y in _floor_changes:
		if bottom <= y:
			floor_index += 1
	return tile_set.get_source_id(floor_index)


## The window of `source` in `cell`: its view by its place in the grid, its
## step by the row's height on the floor, or PLAIN if the floor has no windows.
func _window(source: int, cell: Vector2i) -> Vector2i:
	var views := (tile_set.get_source(source) as TileSetAtlasSource).get_atlas_grid_size().y - 1
	if views < 1:
		return PLAIN
	var view := 1 + posmod(floori(float(cell.x) / WINDOW_COLUMN_STEP) + cell.y, views)
	var steps := _row_tiles(source, view)
	var row := cell.y
	var index := 0
	for i in tile_set.get_source_count():
		if tile_set.get_source_id(i) == source:
			index = i
	var bottom := _floor_changes[index - 1] if index > 0 else _laid.y
	var top := _floor_changes[index] if index < _floor_changes.size() else _laid.x
	var middle := (row + 0.5) * tile_set.tile_size.y
	var up := (bottom - middle) / (bottom - top)
	return steps[clampi(floori(up * steps.size()), 0, steps.size() - 1)]


## Hangs each piece of `placed` (its texture, where it shows in the world and
## the top of the view it shows there in) on the wall, and returns where
## each sits in the wall's own frame.
func _place_pieces(placed: Array[Dictionary], scroll: float) -> Array[Rect2]:
	if not is_instance_valid(_pieces):
		_pieces = Node2D.new()
		_pieces.name = "Pieces"
		# Over the wall's tiles.
		_pieces.z_index = 1
		add_child(_pieces)
	for child in _pieces.get_children():
		_pieces.remove_child(child)
		child.queue_free()
	var rects: Array[Rect2] = []
	for entry in placed:
		var world: Rect2 = entry.world
		# The wall shows its own y at y + (1 - scroll) * view_top in the world.
		var at := (world.position - Vector2(0, (1.0 - scroll) * float(entry.view_top))).round()
		var sprite := Sprite2D.new()
		sprite.texture = entry.texture
		sprite.centered = false
		sprite.position = at
		_pieces.add_child(sprite)
		rects.append(Rect2(at, world.size))
	return rects


## The pieces hung on the wall, in the levels' order, in the wall's own
## frame (for tests).
func hung_pieces() -> Array[Sprite2D]:
	var sprites: Array[Sprite2D] = []
	if is_instance_valid(_pieces):
		for child in _pieces.get_children():
			sprites.append(child as Sprite2D)
	return sprites


## Whether a feature or window in `cell` would sit under any of `pieces`,
## also across the repeat.
func _under_piece(cell: Vector2i, tile: Vector2, rows: int, pieces: Array[Rect2]) -> bool:
	var area := Rect2(Vector2(cell) * tile + FEATURE_AREA.position, FEATURE_AREA.size)
	for copy in [-1, 0, 1]:
		var placed := Rect2(area.position + Vector2(0, copy * rows * tile.y), area.size)
		for rect in pieces:
			if placed.intersects(rect):
				return true
	return false


## Whether a floor change cuts through `cell`.
func _cut(cell: Vector2i) -> bool:
	var top := cell.y * tile_set.tile_size.y
	return _floor_changes.any(func(y: float) -> bool:
			return y > top and y < top + tile_set.tile_size.y)


func _update_slabs() -> void:
	if not is_instance_valid(_slabs):
		_slabs = Node2D.new()
		_slabs.name = "Slabs"
		# Over the wall's tiles.
		_slabs.z_index = 1
		_slabs.draw.connect(_draw_slabs)
		add_child(_slabs)
	_slabs.queue_redraw()


## Over each change, the floor above's plain tile down to the change in the
## row it cuts through, then the slab.
func _draw_slabs() -> void:
	var tile := Vector2(tile_set.tile_size)
	for index in _floor_changes.size():
		var y := _floor_changes[index]
		var row := floori(y / tile.y)
		var row_top := row * tile.y
		var source := tile_set.get_source_id(index + 1)
		var above := tile_set.get_source(source) as TileSetAtlasSource
		var part := Rect2(above.get_tile_texture_region(PLAIN).position,
				Vector2(tile.x, y - row_top))
		var x := 0.0
		while x < Level.SIZE.x:
			if part.size.y > 0.0:
				_slabs.draw_texture_rect_region(above.texture, Rect2(Vector2(x, row_top), part.size), part)
			x += tile.x
		if slab == null:
			continue
		var size := slab.get_size()
		x = 0.0
		while x < Level.SIZE.x:
			_slabs.draw_texture(slab, Vector2(x, y - size.y / 2.0))
			x += size.x


## The climb as the rules node builds it: `rests`, the top of every view the
## camera rests on (the worker standing on any platform, framed as the rules
## node frames him), `drawn`, every platform and fan housing in the world,
## `standing`, every platform that never moves (moving ones pass over windows
## anyway), `pieces`, every wall piece (its texture, where it shows in the
## world and the top of the view it shows there in: the one the worker
## standing on its level's start sees), and
## `checkpoints`, for every checkpoint below the top, bottom first, its top
## (x) and the top of the view the worker stands in on it (y).
func _climb(levels: Array[PackedScene]) -> Dictionary:
	var tops: Array[float] = []
	var feet: Array[float] = []
	var drawn: Array[Rect2] = []
	var standing: Array[Rect2] = []
	var checkpoint_feet: Array[float] = []
	var pieces: Array[Dictionary] = []
	var top := 0.0
	var exit_top := 0.0
	for index in levels.size():
		var level := levels[index].instantiate() as Level
		if index > 0:
			top = exit_top - (level.get_node("Start") as Node2D).position.y
		tops.append(top)
		var shift := Vector2(0, top)
		var start_feet := top + (level.get_node("Start") as Node2D).position.y
		for child in level.get_children():
			var piece := child as WallPiece
			if piece != null:
				var rect := piece.rect()
				# The view top is only known once every level is placed.
				pieces.append({texture = piece.texture,
						world = Rect2(rect.position + shift, rect.size), feet = start_feet})
			var platform := child as Platform
			if platform != null:
				var rect: Rect2 = platform.drawn_rect()
				drawn.append(Rect2(rect.position + shift, rect.size))
				if platform is not MovingPlatform:
					standing.append(Rect2(rect.position + shift, rect.size))
				if not platform.deadly:
					feet.append(top + platform.position.y)
				if platform.exit:
					exit_top = top + platform.position.y
					if level.checkpoint and index < levels.size() - 1:
						checkpoint_feet.append(exit_top)
			var fan := child as Fan
			if fan != null:
				var housing := fan.drawn_rect()
				drawn.append(Rect2(housing.position + shift, housing.size))
		level.free()
	var rests: Array[float] = []
	for y in feet:
		var view_top := ClimbCamera.view_for(y, tops[0], tops[-1]).position.y
		if view_top not in rests:
			rests.append(view_top)
	var checkpoints: Array[Vector2] = []
	for y in checkpoint_feet:
		checkpoints.append(Vector2(y, ClimbCamera.view_for(y, tops[0], tops[-1]).position.y))
	for entry in pieces:
		entry.view_top = ClimbCamera.view_for(entry.feet, tops[0], tops[-1]).position.y
	return {rests = rests, drawn = drawn, standing = standing, checkpoints = checkpoints,
			pieces = pieces}


## Whether a feature or window in `cell` would sit behind any of `drawn` in
## any resting view.
func _covered(cell: Vector2i, tile: Vector2, rows: int, scroll: float, rests: Array[float], drawn: Array[Rect2]) -> bool:
	var area := Rect2(Vector2(cell) * tile + FEATURE_AREA.position, FEATURE_AREA.size)
	for view_top in rests:
		var view := Rect2(Vector2(0, view_top), Level.SIZE)
		# Where the wall's own frame sits in the world in this view.
		var shift := (1.0 - scroll) * view_top
		for copy in [-1, 0, 1]:
			var placed := Rect2(area.position + Vector2(0, shift + copy * rows * tile.y), area.size)
			for rect in drawn:
				var seen := rect.intersection(view)
				if seen.has_area() and placed.intersects(seen):
					return true
	return false


## Next to each other, also across the repeat from the last row to the first.
func _touching(a: Vector2i, b: Vector2i, rows: int) -> bool:
	var dy := posmod(a.y - b.y, rows)
	return absi(a.x - b.x) <= 1 and mini(dy, rows - dy) <= 1


## The first row's features of `source`, left to right.
func _feature_tiles(source: int) -> Array[Vector2i]:
	var tiles := _row_tiles(source, 0)
	tiles.erase(PLAIN)
	return tiles


func _row_tiles(source: int, row: int) -> Array[Vector2i]:
	var atlas := tile_set.get_source(source) as TileSetAtlasSource
	var tiles: Array[Vector2i] = []
	for index in atlas.get_tiles_count():
		var coords := atlas.get_tile_id(index)
		if coords.y == row:
			tiles.append(coords)
	tiles.sort()
	return tiles


## Fisher-Yates with the given generator (Array.shuffle uses the global one).
func _shuffle(cells: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := cells[i]
		cells[i] = cells[j]
		cells[j] = swap

class_name SectionWall
extends TileMapLayer
## A section's back wall (see docs/ART.md, Backgrounds): plain plate tiles
## everywhere, and feature tiles (a hatch, a vent...) spread over the open
## wall, never behind a platform or a fan housing in any view the camera
## rests on, so they always stand on plain wall. Presentation only: laid out once from the play order
## by the rules node; the parent Parallax2D repeats the layout endlessly.
##
## The TileSet's one atlas holds the plain tile at (0, 0) and the features
## after it in the same row. All its tiles share the same edges, so any
## layout is seamless.
##
## The levels' wall pieces (WallPiece: safety signs, the crane hook) are hung
## on here too, each where it shows in its level while the worker stands on
## the level's start, and no feature is laid under one.

const PLAIN := Vector2i(0, 0)
## Where every feature is drawn inside its tile.
const FEATURE_AREA := Rect2(36, 36, 56, 56)
## Fixed, so the wall looks the same on every run.
const LAYOUT_SEED := 7

## Share of the tiles that get a feature, where the platforms leave room.
@export_range(0.0, 0.5, 0.01) var feature_share := 0.25

var _pieces: Node2D

@onready var _parallax := get_parent() as Parallax2D


## Lays the wall out behind `levels`, placed as the rules node places them:
## the first level's top at 0, each next one with its Start on the exit.
## No feature goes where `structure` (the section's structure sheet, see
## Section) runs in front of the wall: it covers its columns all the way up,
## so a feature there would always show half hidden at some point.
func lay_out(levels: Array[PackedScene], structure: Texture2D = null) -> void:
	clear()
	var blocked := _structure_columns(structure)
	var climb := _climb(levels)
	var rests: Array[float] = climb.rests
	var drawn: Array[Rect2] = climb.drawn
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

	var source := tile_set.get_source_id(0)
	var open: Array[Vector2i] = []
	for row in range(first_row, first_row + rows):
		for column in columns:
			var cell := Vector2i(column, row)
			set_cell(cell, source, PLAIN)
			if not _under_piece(cell, tile, rows, pieces) \
					and not _behind_structure(column, tile, blocked) \
					and not _covered(cell, tile, rows, scroll, rests, drawn):
				open.append(cell)

	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT_SEED
	_shuffle(open, rng)
	var wanted := roundi(feature_share * columns * rows)
	var features := _feature_tiles(source)
	if features.is_empty():
		return
	var placed: Array[Vector2i] = []
	for cell in open:
		if placed.size() >= wanted:
			break
		if placed.any(func(other: Vector2i) -> bool: return _touching(cell, other, rows)):
			continue
		# Taken in turn, so the wall shows all its features.
		set_cell(cell, source, features[placed.size() % features.size()])
		placed.append(cell)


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


## For each x of the view, whether `structure` draws anything in that column
## (empty for no structure).
static func _structure_columns(structure: Texture2D) -> PackedByteArray:
	var blocked := PackedByteArray()
	if structure == null:
		return blocked
	var image := structure.get_image()
	blocked.resize(image.get_width())
	for x in image.get_width():
		for y in image.get_height():
			if image.get_pixel(x, y).a > 0.0:
				blocked[x] = 1
				break
	return blocked


## Whether a feature in `column` would sit behind the structure.
static func _behind_structure(column: int, tile: Vector2, blocked: PackedByteArray) -> bool:
	var left := int(column * tile.x + FEATURE_AREA.position.x)
	for x in range(left, left + int(FEATURE_AREA.size.x)):
		if x < blocked.size() and blocked[x] == 1:
			return true
	return false


## Whether a feature in `cell` would sit under any of `pieces`,
## also across the repeat.
func _under_piece(cell: Vector2i, tile: Vector2, rows: int, pieces: Array[Rect2]) -> bool:
	var area := Rect2(Vector2(cell) * tile + FEATURE_AREA.position, FEATURE_AREA.size)
	for copy in [-1, 0, 1]:
		var placed := Rect2(area.position + Vector2(0, copy * rows * tile.y), area.size)
		for rect in pieces:
			if placed.intersects(rect):
				return true
	return false


## The climb as the rules node builds it: `rests`, the top of every view the
## camera rests on (the worker standing on any platform, framed as the rules
## node frames him), `drawn`, every platform, fan housing and wall cover in the world,
## and `pieces`, every wall piece (its texture, where it shows in the world
## and the top of the view it shows there in: the one the worker standing on
## its level's start sees).
func _climb(levels: Array[PackedScene]) -> Dictionary:
	var tops: Array[float] = []
	var feet: Array[float] = []
	var drawn: Array[Rect2] = []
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
				if not platform.deadly:
					feet.append(top + platform.position.y)
				if platform.exit:
					exit_top = top + platform.position.y
			var fan := child as Fan
			if fan != null:
				var housing := fan.drawn_rect()
				drawn.append(Rect2(housing.position + shift, housing.size))
			var cover := child as WallCover
			if cover != null:
				var covered := cover.drawn_rect()
				drawn.append(Rect2(covered.position + shift, covered.size))
		level.free()
	var rests: Array[float] = []
	for y in feet:
		var view_top := ClimbCamera.view_for(y, tops[0], tops[-1]).position.y
		if view_top not in rests:
			rests.append(view_top)
	for entry in pieces:
		entry.view_top = ClimbCamera.view_for(entry.feet, tops[0], tops[-1]).position.y
	return {rests = rests, drawn = drawn, pieces = pieces}


## Whether a feature in `cell` would sit behind any of `drawn` in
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


## The features of `source`: every tile but the plain one, left to right.
func _feature_tiles(source: int) -> Array[Vector2i]:
	var atlas := tile_set.get_source(source) as TileSetAtlasSource
	var tiles: Array[Vector2i] = []
	for index in atlas.get_tiles_count():
		tiles.append(atlas.get_tile_id(index))
	tiles.erase(PLAIN)
	tiles.sort()
	return tiles


## Fisher-Yates with the given generator (Array.shuffle uses the global one).
func _shuffle(cells: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := cells[i]
		cells[i] = cells[j]
		cells[j] = swap

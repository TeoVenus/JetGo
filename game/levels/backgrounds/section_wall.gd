class_name SectionWall
extends TileMapLayer
## A section's back wall (see docs/ART.md, Backgrounds): plain plate tiles
## everywhere, and feature tiles (a hatch, a vent...) spread over the open
## wall, never behind a platform or a fan housing in any view the camera
## rests on, so they always stand on plain wall. Presentation only: laid out once from the play order
## by the rules node; the parent Parallax2D repeats the layout endlessly.
##
## The atlas holds the plain tile at (0, 0) and the features after it in the
## same row. All tiles share the same edges, so any layout is seamless.

const PLAIN := Vector2i(0, 0)
## Where every feature is drawn inside its tile.
const FEATURE_AREA := Rect2(38, 38, 52, 52)
## Fixed, so the wall looks the same on every run.
const LAYOUT_SEED := 7

## Share of the tiles that get a feature, where the platforms leave room.
@export_range(0.0, 0.5, 0.01) var feature_share := 0.25

@onready var _parallax := get_parent() as Parallax2D


## Lays the wall out behind `levels`, placed as the rules node places them:
## the first level's top at 0, each next one with its Start on the exit.
func lay_out(levels: Array[PackedScene]) -> void:
	clear()
	var climb := _climb(levels)
	var rests: Array[float] = climb.rests
	var drawn: Array[Rect2] = climb.drawn
	var tile := Vector2(tile_set.tile_size)
	var columns := ceili(Level.SIZE.x / tile.x)
	# The wall moves at scroll_scale of the camera: a view resting with its
	# top at `top` shows the wall from scroll * top down.
	var scroll := _parallax.scroll_scale.y
	var first_row := floori(scroll * rests.min() / tile.y)
	var rows := ceili(Level.SIZE.y / tile.y) - first_row
	_parallax.repeat_size = Vector2(0, rows * tile.y)

	var open: Array[Vector2i] = []
	for row in range(first_row, first_row + rows):
		for column in columns:
			var cell := Vector2i(column, row)
			set_cell(cell, 0, PLAIN)
			if not _covered(cell, tile, rows, scroll, rests, drawn):
				open.append(cell)

	var features := _feature_tiles()
	if features.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT_SEED
	_shuffle(open, rng)
	var wanted := roundi(feature_share * columns * rows)
	var placed: Array[Vector2i] = []
	for cell in open:
		if placed.size() >= wanted:
			break
		if placed.any(func(other: Vector2i) -> bool: return _touching(cell, other, rows)):
			continue
		set_cell(cell, 0, features[placed.size() % features.size()])
		placed.append(cell)


## The climb as the rules node builds it: `rests`, the top of every view the
## camera rests on (the worker standing on any platform, framed as the rules
## node frames him), and `drawn`, every platform and fan housing in the world.
func _climb(levels: Array[PackedScene]) -> Dictionary:
	var tops: Array[float] = []
	var feet: Array[float] = []
	var drawn: Array[Rect2] = []
	var top := 0.0
	var exit_top := 0.0
	for index in levels.size():
		var level := levels[index].instantiate() as Level
		if index > 0:
			top = exit_top - (level.get_node("Start") as Node2D).position.y
		tops.append(top)
		var shift := Vector2(0, top)
		for child in level.get_children():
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
		level.free()
	var rests: Array[float] = []
	for y in feet:
		var view_top := ClimbCamera.view_for(y, tops[0], tops[-1]).position.y
		if view_top not in rests:
			rests.append(view_top)
	return {rests = rests, drawn = drawn}


## Whether a feature in `cell` would sit behind a platform or a fan housing
## in any resting view.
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


func _feature_tiles() -> Array[Vector2i]:
	var atlas := tile_set.get_source(0) as TileSetAtlasSource
	var tiles: Array[Vector2i] = []
	for index in atlas.get_tiles_count():
		var coords := atlas.get_tile_id(index)
		if coords != PLAIN:
			tiles.append(coords)
	return tiles


## Fisher-Yates with the given generator (Array.shuffle uses the global one).
func _shuffle(cells: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := cells[i]
		cells[i] = cells[j]
		cells[j] = swap

@tool
class_name Wall
extends Platform
## A screen wall: a deadly Platform (any touch is a wall splat) drawn as the
## section's live coil column, with arcs crackling along it and warning signs
## bolted on. The art and its measures: docs/ART.md and
## art_source/wall/coil_column.md. The arcs only animate; they never
## change what kills.

enum Side { LEFT, RIGHT }

const COLUMN_LEFT: Texture2D = preload("res://wall/sprites/coil_column_left.png")
const COLUMN_RIGHT: Texture2D = preload("res://wall/sprites/coil_column_right.png")
const ARCS_LEFT: Texture2D = preload("res://wall/sprites/coil_column_arcs_left.png")
const ARCS_RIGHT: Texture2D = preload("res://wall/sprites/coil_column_arcs_right.png")
const SIGN_HIGH_VOLTAGE: Texture2D = preload("res://wall/sprites/sign_high_voltage.png")
const SIGN_SKULL: Texture2D = preload("res://wall/sprites/sign_skull.png")

## Height of one column tile (four coil units, the background tile's height);
## the tile repeats down the wall.
const TILE_HEIGHT := 128
## One frame of the arc sheet (frames left to right), lined up with the
## column tile.
const ARC_SIZE := Vector2i(20, TILE_HEIGHT)
const ARC_FRAMES := 4
## Seconds per arc frame.
const ARC_FRAME_TIME := 0.08
## How far the arcs' sparks reach past the wall into the room.
const ARC_OVERHANG := ARC_SIZE.x - 16
## Gap between a sign and the wall's outer (screen) edge.
const SIGN_INSET := 1
## Height of one coil unit (a collar and a housing) in the column tile.
const COIL_UNIT := 32
## Where a sign's top sits in a coil unit: centered on the housing, clear of
## the collars.
const SIGN_ROW := 15

## Which screen edge this wall stands on; the live contacts face the room.
@export var side := Side.LEFT:
	set(value):
		side = value
		queue_redraw()

## Top of each high voltage sign, in px down from the wall's top, moved to
## the nearest coil housing.
@export var high_voltage_signs := PackedInt32Array():
	set(value):
		high_voltage_signs = value
		queue_redraw()

## Top of each skull sign, in px down from the wall's top, moved to the
## nearest coil housing.
@export var skull_signs := PackedInt32Array():
	set(value):
		skull_signs = value
		queue_redraw()

var _arc_frame := 0


func _init() -> void:
	deadly = true
	set_notify_transform(true)


func _notification(what: int) -> void:
	# The pattern follows the world position (see _draw_tiled).
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


## The Platform settings a wall never changes: it is always deadly, with no
## bracket, post or pipe. Never saved, so a level file cannot turn a wall
## harmless (an editor save after a script reload once wrote scrambled
## values onto them), and hidden from the inspector.
const FIXED_PROPERTIES: Array[StringName] = [
	&"exit", &"post_on_right", &"deadly", &"bracket", &"style"]


func _validate_property(property: Dictionary) -> void:
	if property.name in FIXED_PROPERTIES:
		property.usage &= ~(PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_EDITOR)


func _animates() -> bool:
	return true


func _process(_delta: float) -> void:
	var frame := int(Time.get_ticks_msec() / (ARC_FRAME_TIME * 1000.0)) % ARC_FRAMES
	if frame != _arc_frame:
		_arc_frame = frame
		queue_redraw()


func _draw() -> void:
	var left := side == Side.LEFT
	_draw_tiled(COLUMN_LEFT if left else COLUMN_RIGHT, 0, 0.0, size.x)
	for top in high_voltage_signs:
		_draw_sign(SIGN_HIGH_VOLTAGE, top)
	for top in skull_signs:
		_draw_sign(SIGN_SKULL, top)
	_draw_tiled(ARCS_LEFT if left else ARCS_RIGHT, _arc_frame * ARC_SIZE.x,
			0.0 if left else size.x - ARC_SIZE.x, ARC_SIZE.x)


func _draw_sign(texture: Texture2D, top: int) -> void:
	var x := SIGN_INSET if side == Side.LEFT \
			else int(size.x) - SIGN_INSET - texture.get_width()
	# Housings follow the world-anchored pattern (see _draw_tiled).
	var world_top := roundi(global_position.y) + top
	var sign_top := roundi((world_top - SIGN_ROW) / float(COIL_UNIT)) * COIL_UNIT + SIGN_ROW
	draw_texture(texture, Vector2(x, sign_top - roundi(global_position.y)))


## Repeats a TILE_HEIGHT tall column of `texture` (from `source_x`, `width`
## wide) down the wall at `x`, from `from_y` (px down from the wall's top) to
## its bottom, cut at both ends. The pattern is anchored to the world, not to
## the wall, so the walls of two stacked levels line up while the camera pans
## between them.
func _draw_tiled(texture: Texture2D, source_x: int, x: float, width: float,
		from_y := 0) -> void:
	var height := int(size.y)
	var phase := posmod(roundi(global_position.y), TILE_HEIGHT)
	for top in range(-phase, height, TILE_HEIGHT):
		var skip := maxi(0, from_y - top)
		var rows := mini(TILE_HEIGHT - skip, height - (top + skip))
		if rows <= 0:
			continue
		draw_texture_rect_region(texture, Rect2(x, top + skip, width, rows),
				Rect2(source_x, skip, width, rows))

@tool
class_name Wall
extends Platform
## A screen wall: a deadly Platform (any touch is a wall splat) drawn as the
## section's electric fence, with arcs crackling along it and warning signs
## bolted on. The art and its measures: docs/ART.md and
## art_source/wall/fence_reactor.md. The arcs only animate; they never
## change what kills.

enum Side { LEFT, RIGHT }

const FENCE_LEFT: Texture2D = preload("res://wall/sprites/fence_reactor_left.png")
const FENCE_RIGHT: Texture2D = preload("res://wall/sprites/fence_reactor_right.png")
const ARCS_LEFT: Texture2D = preload("res://wall/sprites/fence_reactor_arcs_left.png")
const ARCS_RIGHT: Texture2D = preload("res://wall/sprites/fence_reactor_arcs_right.png")
const SIGN_HIGH_VOLTAGE: Texture2D = preload("res://wall/sprites/sign_high_voltage.png")
const SIGN_SKULL: Texture2D = preload("res://wall/sprites/sign_skull.png")

## Height of one fence tile; the tile repeats down the wall.
const TILE_HEIGHT := 32
## One frame of the arc sheet (frames left to right). The arcs repeat every
## ARC_SIZE.y px down the wall.
const ARC_SIZE := Vector2i(20, 96)
const ARC_FRAMES := 4
## Seconds per arc frame.
const ARC_FRAME_TIME := 0.08
## The wall row under arc frame row 0: the middle of an insulator.
const ARC_ROW := 26
## How far the arcs' sparks reach past the wall into the room.
const ARC_OVERHANG := ARC_SIZE.x - 16
## Gap between a sign and the wall's outer (screen) edge.
const SIGN_INSET := 1

## Which screen edge this wall stands on; the fence faces the room.
@export var side := Side.LEFT:
	set(value):
		side = value
		queue_redraw()

## Top of each high voltage sign, in px down from the wall's top.
@export var high_voltage_signs := PackedInt32Array():
	set(value):
		high_voltage_signs = value
		queue_redraw()

## Top of each skull sign, in px down from the wall's top.
@export var skull_signs := PackedInt32Array():
	set(value):
		skull_signs = value
		queue_redraw()

var _arc_frame := 0


func _init() -> void:
	deadly = true


func _process(_delta: float) -> void:
	var frame := int(Time.get_ticks_msec() / (ARC_FRAME_TIME * 1000.0)) % ARC_FRAMES
	if frame != _arc_frame:
		_arc_frame = frame
		queue_redraw()


func _draw() -> void:
	var left := side == Side.LEFT
	var height := int(size.y)
	_draw_fence(FENCE_LEFT if left else FENCE_RIGHT, height)
	for top in high_voltage_signs:
		_draw_sign(SIGN_HIGH_VOLTAGE, top)
	for top in skull_signs:
		_draw_sign(SIGN_SKULL, top)
	_draw_arcs(ARCS_LEFT if left else ARCS_RIGHT, height,
			0.0 if left else size.x - ARC_SIZE.x)


func _draw_fence(tile: Texture2D, height: int) -> void:
	for top in range(0, height, TILE_HEIGHT):
		var rows := mini(TILE_HEIGHT, height - top)
		draw_texture_rect_region(tile, Rect2(0, top, size.x, rows),
				Rect2(0, 0, size.x, rows))


func _draw_sign(texture: Texture2D, top: int) -> void:
	var x := SIGN_INSET if side == Side.LEFT \
			else int(size.x) - SIGN_INSET - texture.get_width()
	draw_texture(texture, Vector2(x, top))


## The current arc frame down the whole wall, cut at its top and bottom.
func _draw_arcs(sheet: Texture2D, height: int, x: float) -> void:
	for top in range(ARC_ROW - ARC_SIZE.y, height, ARC_SIZE.y):
		var skip := maxi(0, -top)
		var rows := mini(ARC_SIZE.y - skip, height - (top + skip))
		draw_texture_rect_region(sheet,
				Rect2(x, top + skip, ARC_SIZE.x, rows),
				Rect2(_arc_frame * ARC_SIZE.x, skip, ARC_SIZE.x, rows))

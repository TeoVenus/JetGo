@tool
class_name Platform
extends StaticBody2D
## Platform: a solid rectangle whose top edge the player lands on, drawn as a
## catwalk 9-slice. Its sides and underside bounce the player off, unless it
## is deadly (the screen walls, later electrified platforms): then any touch
## is a fail. The node's position is the rectangle's top-left corner. Resize
## it with `size` in the inspector; the collision shape follows.

## The catwalk style, a 9-slice: 16 px ends and a wider repeating middle
## (see docs/ART.md, Environment).
const CATWALK: Texture2D = preload("res://platform/platform_catwalk.png")
## Size of one 9-slice piece, in pixels.
const SLICE := 16.0
const COLOR_EXIT := Color("63c74d")
## Hazard warning color, so deadly surfaces never look like safe platforms.
const COLOR_DEADLY := Color("e43b44")
## The physics layer deadly platforms are on as well as the platform layer
## (1): the player checks his whole drawn body against it, so touching one
## always kills, while standing and bouncing use his narrower collision box.
const HAZARD_LAYER := 2

@export var size := Vector2(96, 32):
	set(value):
		size = value.round()
		_update_shape()
		queue_redraw()

## The level's exit: landing here clears the level. One per level.
@export var exit := false:
	set(value):
		exit = value
		queue_redraw()

## Kills on any touch (a wall splat) instead of bouncing the player off.
@export var deadly := false:
	set(value):
		deadly = value
		set_collision_layer_value(HAZARD_LAYER, deadly)
		queue_redraw()

func _ready() -> void:
	_update_shape()


func _update_shape() -> void:
	if not is_node_ready():
		return
	# Looked up each time, not @onready: in the editor this script can be
	# attached to a node that was already ready (so @onready never ran), or
	# the collision node can be missing while a scene is being built.
	var collision := get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if collision == null or collision.shape == null:
		return
	# The shape is local to each scene instance (resource_local_to_scene), so
	# resizing one platform never changes another.
	var shape := collision.shape as RectangleShape2D
	shape.size = size
	collision.position = size / 2


func _draw() -> void:
	if deadly:
		draw_rect(Rect2(Vector2.ZERO, size), COLOR_DEADLY)
		return
	_draw_nine_slice(CATWALK)
	if exit:
		# Greybox exit marker until the exit platform art exists.
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 2)), COLOR_EXIT)


## Draws `texture` (a 3x3 grid: SLICE px ends, a repeating middle) over the
## whole platform: corners once, edges and center tiled. A platform under two
## slices tall or wide shows half of each edge slice, cut from the outer
## edges inward, so the lip and the ends always show.
func _draw_nine_slice(texture: Texture2D) -> void:
	var tex_size := texture.get_size()
	var cols := _slice_spans(size.x, tex_size.x)
	var rows := _slice_spans(size.y, tex_size.y)
	for row: Vector3 in rows:
		for col: Vector3 in cols:
			draw_texture_rect_region(texture,
					Rect2(col.x, row.x, col.y, row.y),
					Rect2(col.z, row.z, col.y, row.y))


## Splits `length` into spans along one axis of a texture `tex_length` long,
## as Vector3(destination start, length, source start). The middle of the
## texture (everything between the two SLICE px ends) repeats, cut short at
## the end, so a middle wider than SLICE keeps its details in place.
func _slice_spans(length: float, tex_length: float) -> Array[Vector3]:
	var start_len := minf(SLICE, floorf(length / 2.0))
	var end_len := minf(SLICE, length - start_len)
	var middle_len := tex_length - 2.0 * SLICE
	var spans: Array[Vector3] = [Vector3(0, start_len, 0)]
	var x := start_len
	while x < length - end_len:
		var piece := minf(middle_len, length - end_len - x)
		spans.append(Vector3(x, piece, SLICE))
		x += piece
	spans.append(Vector3(length - end_len, end_len, tex_length - end_len))
	return spans

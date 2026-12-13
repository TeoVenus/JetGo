@tool
class_name Platform
extends StaticBody2D
## Platform: a solid rectangle whose top edge the player lands on, drawn as a
## catwalk 9-slice, a coolant pipe, a section of raised floor or a dock edge (`style`). Its sides and underside bounce
## the player off, unless it is deadly (the screen walls, later electrified
## platforms): then any touch is a fail. The node's position is the rectangle's top-left corner. Resize
## it with `size` in the inspector; the collision shape follows.

## The catwalk style, a 9-slice: 16 px ends and a wider repeating middle
## (see docs/ART.md, Environment).
const CATWALK: Texture2D = preload("res://platform/platform_catwalk.png")
## Size of one 9-slice piece, in pixels.
const SLICE := 16.0
## Hazard warning color, so deadly surfaces never look like safe platforms.
const COLOR_DEADLY := Color("e43b44")
## A dark truss beam that bolts a platform to a screen wall, drawn behind it
## (see docs/ART.md, Environment): a TRUSS_LENGTH px piece that repeats
## along the beam, then the wall plate. Drawn for the right wall, mirrored
## for the left.
const WALL_BRACKET: Texture2D = preload("res://platform/wall_bracket.png")
const BRACKET_TRUSS_LENGTH := 33.0
## How far below the deck the beam's top runs, so the platform sits on it.
const BRACKET_DROP := 12.0
## How far the beam reaches under the platform from its far end.
const BRACKET_TUCK := 8.0

## How far the checkpoint post's center stands from the platform's left end
## (or right end, with post_on_right).
const POST_X := 24.0

## Which screen wall a bracket bolts the platform to, if any.
enum Bracket { NONE, LEFT_WALL, RIGHT_WALL }

## How the platform is drawn: a Reactor Core catwalk, a Cooling and
## Ventilation coolant pipe, a Control Room raised floor section or a
## Loading Bay concrete dock edge (see docs/ART.md, Environment).
enum Style { CATWALK, PIPE, RAISED_FLOOR, DOCK }

## Where a pipe's wall plates draw: flat on the wall, behind everything in
## front of it (the elevator's cabin and cable included), only the wall
## itself further back.
const PLATES_Z := -5
## Grit shaken off its ends (Grit), by style, in its own material: rust off a
## catwalk, flaking paint and grime off a pipe, dust off a raised floor,
## concrete off a dock edge, now and then a chip of its yellow stripe
## (docs/ART.md, Effects).
const GRIT_COLORS := {
	Style.CATWALK: [Color("733e39"), Color("b86f50"), Color("3e2731")],
	Style.PIPE: [Color("5a6988"), Color("3a4466"), Color("733e39")],
	Style.RAISED_FLOOR: [Color("5a6988"), Color("8b9bb4"), Color("3a4466")],
	Style.DOCK: [Color("8b9bb4"), Color("5a6988"), Color("5a6988"), Color("feae34")],
}
## An end this close to the screen's side sheds nothing: it meets the fence.
const GRIT_FENCE_GAP := 24.0
## How a speck leaves an end: outward px/s, and how far under the top, px.
const GRIT_SPEED := Vector2(12.0, 36.0)
const GRIT_DEPTH := 4

## How often the bubbles in a pipe's sight window move up a pixel.
const BUBBLE_FPS := 10.0

## The physics layer deadly platforms are on as well as the platform layer
## (1): the player checks his whole drawn body against it, so touching one
## always kills, while standing and bouncing use his narrower collision box.
const HAZARD_LAYER := 2

@export var size := Vector2(96, 32):
	set(value):
		size = value.round()
		_update_shape()
		_update_art()
		_update_post()
		queue_redraw()

## The level's exit, its checkpoint: landing here moves up to the screen
## above. One per level. It carries a checkpoint post.
@export var exit := false:
	set(value):
		exit = value
		_update_post()

## Stands the checkpoint post near the right end instead of the left, for an
## exit whose left end carries something else (a fan housing).
@export var post_on_right := false:
	set(value):
		post_on_right = value
		_update_post()

## How far the platform's drawing sits below its body, in whole pixels: the
## landing dip (PlayerFx). Drawing only: the body never moves. The deck and
## what stands on it (the checkpoint post) dip; what is bolted to the wall
## (the bracket, a pipe's wall plates, a cart's rail) does not.
var visual_dip := 0.0:
	set(value):
		if value != visual_dip:
			visual_dip = value
			_update_post()
			queue_redraw()

## Kills on any touch (a wall splat) instead of bouncing the player off.
@export var deadly := false:
	set(value):
		deadly = value
		set_collision_layer_value(HAZARD_LAYER, deadly)
		queue_redraw()

## Bolts the platform to a screen wall with a dark beam behind it, so it is
## held up by something. Decoration only: the beam never collides.
@export var bracket := Bracket.NONE:
	set(value):
		bracket = value
		_update_bracket()

## The look. A pipe fills the platform exactly and turns into the wall
## behind it at both ends, so it needs no bracket. A raised floor section
## and a dock edge fill it exactly too.
@export var style := Style.CATWALK:
	set(value):
		style = value
		_update_art()

## Draws the bracket behind every platform and the player. Made in code and
## never saved with the scene.
var _bracket_node: Node2D
var _grit: Grit
## The exit's checkpoint post, made in code like the bracket.
var _post: CheckpointPost
## A pipe's, raised floor's or dock edge's picture, built from its size.
var _art_texture: ImageTexture
## Draws the wall plates a pipe's ends go into, from their picture.
var _plates: Node2D
var _plates_texture: ImageTexture
## The glass of a pipe's sight window (empty without one), and which step
## of the bubbles' rise it shows.
var _window := Rect2()
var _bubble_step := -1


func _ready() -> void:
	_update_shape()
	_update_bracket()
	_update_post()
	_update_art()
	if Engine.is_editor_hint():
		# Moving a platform in the editor changes how far its wall is.
		set_notify_transform(true)


func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSFORM_CHANGED:
		return
	if is_instance_valid(_bracket_node):
		_bracket_node.queue_redraw()
	# A raised floor's cables and a dock's wear are picked by its place.
	if style == Style.RAISED_FLOOR or style == Style.DOCK:
		_update_art()


## The checkpoint post standing on the exit, null on any other platform.
func checkpoint_post() -> CheckpointPost:
	return _post if is_instance_valid(_post) else null


func _update_post() -> void:
	if not is_node_ready():
		return
	if not exit:
		if is_instance_valid(_post):
			_post.queue_free()
		_post = null
		return
	if not is_instance_valid(_post):
		var stale := get_node_or_null(^"Post")
		if stale != null:
			remove_child(stale)
			stale.queue_free()
		_post = CheckpointPost.new()
		_post.name = "Post"
		add_child(_post)
	_post.position = Vector2(size.x - POST_X if post_on_right else POST_X, visual_dip)


func _update_bracket() -> void:
	if not is_node_ready():
		return
	# The editor can free the node while it rebuilds a scene, so test it with
	# is_instance_valid, not against null.
	if bracket == Bracket.NONE:
		if is_instance_valid(_bracket_node):
			_bracket_node.queue_free()
		_bracket_node = null
		return
	if not is_instance_valid(_bracket_node):
		# One left over from before a script reload in the editor is
		# connected to the old script: replace it.
		var stale := get_node_or_null(^"Bracket")
		if stale != null:
			remove_child(stale)
			stale.queue_free()
		_bracket_node = Node2D.new()
		_bracket_node.name = "Bracket"
		_bracket_node.z_index = -1
		_bracket_node.draw.connect(_draw_bracket)
		add_child(_bracket_node)
	_bracket_node.queue_redraw()


## Everything the platform draws, its bracket included, in the level's frame.
func drawn_rect() -> Rect2:
	var rect := Rect2(position, size)
	if style == Style.PIPE:
		var plates := PipeArt.plates_rect(Vector2i(size))
		rect = rect.merge(Rect2(position + Vector2(plates.position), Vector2(plates.size)))
	if bracket == Bracket.NONE:
		return rect
	var right := bracket == Bracket.RIGHT_WALL
	var wall_x := _bracket_wall_x()
	var tex_size := WALL_BRACKET.get_size()
	# The wall plate is drawn whole even when the beam is shorter.
	var reach := maxf(absf(wall_x - _bracket_far_x()), tex_size.x - BRACKET_TRUSS_LENGTH)
	var beam_x := wall_x - reach if right else wall_x
	return rect.merge(Rect2(beam_x, position.y + BRACKET_DROP, reach, tex_size.y))


func _bracket_wall_x() -> float:
	return Level.SIZE.x - Level.WALL_WIDTH if bracket == Bracket.RIGHT_WALL else Level.WALL_WIDTH


## Where the beam ends, under the platform's far end.
func _bracket_far_x() -> float:
	return position.x + BRACKET_TUCK if bracket == Bracket.RIGHT_WALL \
			else position.x + size.x - BRACKET_TUCK


## Draws the beam from the wall to under the platform's far end, the wall
## plate against the wall and truss pieces repeating out from it. Positions
## are in the level's frame, where the walls are.
func _draw_bracket() -> void:
	var right := bracket == Bracket.RIGHT_WALL
	var wall_x := _bracket_wall_x()
	var length := absf(wall_x - _bracket_far_x())
	var tex_size := WALL_BRACKET.get_size()
	var plate := tex_size.x - BRACKET_TRUSS_LENGTH
	# Local frame: the wall at x 0, the room toward -x (mirrored on the left).
	_bracket_node.draw_set_transform(Vector2(wall_x - position.x, BRACKET_DROP),
			0.0, Vector2(1.0 if right else -1.0, 1.0))
	_bracket_node.draw_texture_rect_region(WALL_BRACKET,
			Rect2(-plate, 0, plate, tex_size.y),
			Rect2(BRACKET_TRUSS_LENGTH, 0, plate, tex_size.y))
	var x := plate
	while x < length:
		var piece := minf(BRACKET_TRUSS_LENGTH, length - x)
		# A short last piece keeps the truss end next to the previous piece.
		_bracket_node.draw_texture_rect_region(WALL_BRACKET,
				Rect2(-x - piece, 0, piece, tex_size.y),
				Rect2(BRACKET_TRUSS_LENGTH - piece, 0, piece, tex_size.y))
		x += piece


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
	# Left set for a subclass drawing on top (a cart's wheels, cracks).
	draw_set_transform(art_offset())
	if deadly:
		draw_rect(Rect2(Vector2.ZERO, size), COLOR_DEADLY)
		return
	if _art_texture != null:
		draw_texture(_art_texture, Vector2.ZERO)
		_draw_bubbles()
		return
	_draw_nine_slice(CATWALK)


func _process(_delta: float) -> void:
	if not _window.has_area():
		return
	var step := floori(Time.get_ticks_msec() / 1000.0 * BUBBLE_FPS)
	if step != _bubble_step:
		_bubble_step = step
		queue_redraw()


## Whether a landing dips the platform: not when deadly, and not when an
## elevator stands on its deck (the section's top), which would show a gap
## under the cabin.
func can_dip() -> bool:
	return not deadly and not get_children().any(func(child: Node) -> bool: return child is Elevator)


## Whether a landing shakes grit off its ends: as for the dip. A cart rides
## its rail clean (MovingPlatform).
func sheds_grit() -> bool:
	return can_dip()


## Shakes `per_end` specks of grit off each of its ends (none off an end that
## meets the screen's fence). Presentation only.
func shed_grit(per_end: int) -> void:
	if per_end <= 0:
		return
	if _grit == null:
		_grit = Grit.new()
		_grit.name = "%sGrit" % name
		# Beside the platform, not in it: a broken crumbling platform hides
		# itself, and the grit already falling must not vanish with it.
		var holder := get_parent() if get_parent() != null else self
		holder.add_child(_grit)
	var colors: Array = GRIT_COLORS[style]
	var top := global_position.y
	for end: float in [-1.0, 1.0]:
		var x := global_position.x - 1.0 if end < 0.0 else global_position.x + size.x
		if x < GRIT_FENCE_GAP or x > Level.SIZE.x - GRIT_FENCE_GAP:
			continue
		for i in per_end:
			var at := Vector2(x, top + randi_range(1, GRIT_DEPTH))
			var velocity := Vector2(end * randf_range(0.3, 1.0) * GRIT_SPEED.x,
					randf_range(0.0, GRIT_SPEED.y))
			_grit.drop(at, velocity, colors[randi() % colors.size()])


## The grit falling off it, for the tests.
func grit() -> Grit:
	return _grit


## Where the platform's own drawing sits relative to its body: the landing
## dip. A subclass that shakes its drawing adds to it.
func art_offset() -> Vector2:
	return Vector2(0.0, visual_dip)


## Whether the platform redraws over time, so it processes. A pipe's sight
## window moves bubbles; a subclass with its own animation says so here.
func _animates() -> bool:
	return _window.has_area()


## Rebuilds the pipe's or raised floor's picture after a change, or drops it
## when the platform is a catwalk.
func _update_art() -> void:
	if not is_node_ready():
		return
	var pipe := style == Style.PIPE
	_art_texture = null
	_plates_texture = null
	_window = Rect2()
	if style == Style.RAISED_FLOOR:
		_art_texture = ImageTexture.create_from_image(
				RaisedFloorArt.render(Vector2i(size), hash(Vector2i(position))))
	if style == Style.DOCK:
		_art_texture = ImageTexture.create_from_image(
				DockArt.render(Vector2i(size), hash(Vector2i(position))))
	if pipe:
		_art_texture = ImageTexture.create_from_image(PipeArt.render(Vector2i(size)))
		_plates_texture = ImageTexture.create_from_image(PipeArt.plates(Vector2i(size)))
		_window = Rect2(PipeArt.window_rect(Vector2i(size)))
	set_process(_animates())
	if not pipe:
		if is_instance_valid(_plates):
			_plates.queue_free()
		_plates = null
	else:
		if not is_instance_valid(_plates):
			# One left over from before a script reload in the editor is
			# connected to the old script: replace it.
			var stale := get_node_or_null(^"Plates")
			if stale != null:
				remove_child(stale)
				stale.queue_free()
			_plates = Node2D.new()
			_plates.name = "Plates"
			_plates.z_index = PLATES_Z
			_plates.draw.connect(_draw_plates)
			add_child(_plates)
		_plates.queue_redraw()
	queue_redraw()


func _draw_plates() -> void:
	if _plates_texture != null:
		_plates.draw_texture(_plates_texture, Vector2(PipeArt.plates_rect(Vector2i(size)).position))


## Coolant bubbles rising behind the sight window's glass, each at its own
## place and speed, the same on every run (presentation only).
func _draw_bubbles() -> void:
	if not _window.has_area():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	var height := int(_window.size.y) - 1
	var count := maxi(3, int(_window.get_area() / 70.0))
	for i in count:
		var x := _window.position.x + rng.randi_range(1, int(_window.size.x) - 3)
		var speed := rng.randi_range(1, 3)
		var rise := posmod(_bubble_step * speed + rng.randi_range(0, height), height)
		var big := rng.randf() < 0.3
		var y := _window.end.y - 1 - rise
		var bubble := Rect2(x, y, 2 if big else 1, 2 if big else 1)
		bubble = bubble.intersection(Rect2(_window.position + Vector2(0, 1),
				_window.size - Vector2(0, 1)))
		if bubble.has_area():
			draw_rect(bubble, PipeArt.COOLANT_LIGHT)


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

@tool
class_name Platform
extends StaticBody2D
## Platform: a solid rectangle whose top edge the player lands on, drawn as a
## catwalk 9-slice or a coolant pipe (`style`). Its sides and underside bounce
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

## How far the checkpoint post's center stands from the platform's left end.
const POST_X := 24.0

## Which screen wall a bracket bolts the platform to, if any.
enum Bracket { NONE, LEFT_WALL, RIGHT_WALL }

## How the platform is drawn: a Reactor Core catwalk or a Cooling and
## Ventilation coolant pipe (see docs/ART.md, Environment).
enum Style { CATWALK, PIPE }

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
		_update_pipe()
		queue_redraw()

## The level's exit, its checkpoint: landing here moves up to the screen
## above. One per level. It carries a checkpoint post.
@export var exit := false:
	set(value):
		exit = value
		_update_post()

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

## The look. A pipe is as thick as the platform and needs no bracket.
@export var style := Style.CATWALK:
	set(value):
		style = value
		_update_pipe()

@export_group("Pipe")
## What the pipe does past each end: stops at a blind flange, bends up or
## down into a dimmer run that goes into the wall, or runs on dimmer to the
## screen wall behind the fence. Decoration only: the elbows and runs never
## collide.
@export var pipe_left := PipeArt.End.CAP:
	set(value):
		pipe_left = value
		_update_pipe()
@export var pipe_right := PipeArt.End.CAP:
	set(value):
		pipe_right = value
		_update_pipe()
## How far each run goes past its elbow before it enters the wall, in px
## (a run to the screen wall reaches it whatever this says).
@export_range(8, 720, 1, "suffix:px") var pipe_left_run := 48:
	set(value):
		pipe_left_run = value
		_update_pipe()
@export_range(8, 720, 1, "suffix:px") var pipe_right_run := 48:
	set(value):
		pipe_right_run = value
		_update_pipe()
@export_group("")

## Draws the bracket behind every platform and the player. Made in code and
## never saved with the scene.
var _bracket_node: Node2D
## The exit's checkpoint post, made in code like the bracket.
var _post: CheckpointPost
## A pipe's picture, built from its size and ends, and where its top-left
## corner is relative to the platform's.
var _pipe_texture: ImageTexture
var _pipe_origin := Vector2.ZERO
## Draws the pipe's elbows and runs behind every platform and the player.
var _pipe_back: Node2D
## The glass of a pipe's sight window (empty without one), and which step
## of the bubbles' rise it shows.
var _window := Rect2()
var _bubble_step := -1


func _ready() -> void:
	_update_shape()
	_update_bracket()
	_update_post()
	_update_pipe()
	if Engine.is_editor_hint():
		# Moving a platform in the editor changes how far its wall is.
		set_notify_transform(true)


func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSFORM_CHANGED:
		return
	if is_instance_valid(_bracket_node):
		_bracket_node.queue_redraw()
	if style == Style.PIPE and PipeArt.End.WALL in [pipe_left, pipe_right]:
		_update_pipe()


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
	_post.position = Vector2(POST_X, 0)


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


## Everything the platform draws, its bracket and pipe elbows included, in the
## level's frame.
func drawn_rect() -> Rect2:
	var rect := Rect2(position, size)
	if style == Style.PIPE:
		var pipe := _pipe_bounds()
		rect = rect.merge(Rect2(position + Vector2(pipe.position), Vector2(pipe.size)))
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
	if deadly:
		draw_rect(Rect2(Vector2.ZERO, size), COLOR_DEADLY)
		return
	if style == Style.PIPE and _pipe_texture != null:
		# The straight pipe in front; its elbows are drawn behind (_pipe_back).
		draw_texture_rect_region(_pipe_texture, Rect2(Vector2.ZERO, size),
				Rect2(-_pipe_origin, size))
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


## Rebuilds the pipe's picture and its elbows' node after a change, or
## removes them when the platform is not a pipe.
func _update_pipe() -> void:
	if not is_node_ready():
		return
	var pipe := style == Style.PIPE
	_pipe_texture = null
	_window = Rect2()
	if pipe:
		var area := _pipe_bounds()
		_pipe_origin = Vector2(area.position)
		_pipe_texture = ImageTexture.create_from_image(PipeArt.render(Vector2i(size),
				pipe_left, pipe_right, _run(true), _run(false)))
		_window = Rect2(PipeArt.window_rect(Vector2i(size)))
	set_process(_window.has_area())
	if not pipe:
		if is_instance_valid(_pipe_back):
			_pipe_back.queue_free()
		_pipe_back = null
	else:
		if not is_instance_valid(_pipe_back):
			# One left over from before a script reload in the editor is
			# connected to the old script: replace it.
			var stale := get_node_or_null(^"PipeBack")
			if stale != null:
				remove_child(stale)
				stale.queue_free()
			_pipe_back = Node2D.new()
			_pipe_back.name = "PipeBack"
			_pipe_back.z_index = -1
			_pipe_back.draw.connect(_draw_pipe_back)
			add_child(_pipe_back)
		_pipe_back.queue_redraw()
	queue_redraw()


## The boxes a pipe platform draws in, in the level's frame: the platform
## itself, then its elbows and runs (see PipeArt.pieces). Just the platform's
## rectangle for a catwalk.
func pipe_pieces() -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	if style != Style.PIPE:
		boxes.append(Rect2(position, size))
		return boxes
	for piece in PipeArt.pieces(Vector2i(size), pipe_left, pipe_right, _run(true), _run(false)):
		boxes.append(Rect2(position + Vector2(piece.position), Vector2(piece.size)))
	return boxes


func _pipe_bounds() -> Rect2i:
	return PipeArt.bounds(Vector2i(size), pipe_left, pipe_right, _run(true), _run(false))


## How far the run past one end goes: to the screen's edge, behind the fence,
## for a run to the wall.
func _run(at_left: bool) -> int:
	if (pipe_left if at_left else pipe_right) == PipeArt.End.WALL:
		return roundi(position.x if at_left else Level.SIZE.x - position.x - size.x)
	return pipe_left_run if at_left else pipe_right_run


func _draw_pipe_back() -> void:
	if _pipe_texture != null:
		_pipe_back.draw_texture(_pipe_texture, _pipe_origin)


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

@tool
class_name CrumblingPlatform
extends Platform
## A platform that breaks away a moment after the worker lands on it (see
## docs/GDD.md, Crumbling platforms): the rules node (main.gd) calls
## step_on() on a landing, and from then on the platform counts its own
## physics frames. It shakes harder as its time runs out, breaks (it stops
## colliding and is no longer drawn), and is back whole the tuning's
## crumble_return_time later, or later still while the worker is where it
## would be. restore() brings it back at once (a fail). It decides nothing
## else: the worker standing on it falls by himself once it is gone.
##
## Greybox look until its art is made: the catwalk with dark cracks and
## chunks missing from its top corners.

## Every crumbling platform, so a restart can bring them all back.
const GROUP := &"crumbling_platforms"
## How far it shakes either way at the end of its time, px.
const SHAKE := 2.0
## Frames between two shake steps.
const SHAKE_PERIOD := 2
## The cracks and missing chunks, darker than any platform.
const COLOR_CRACK := Color("181425")

## Whole, cracking (counting down after a landing) or broken (gone).
enum Phase { WHOLE, CRACKING, BROKEN }

## Emitted when it breaks.
signal broke
## Emitted when it is back whole.
signal restored

var phase := Phase.WHOLE
## Physics frames left until it breaks (cracking) or comes back (broken).
var _frames_left := 0
## Frames since it started cracking, for the shake.
var _cracking_for := 0


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	set_physics_process(not Engine.is_editor_hint())


## The worker landed on it: starts the countdown to the break. A landing on
## one already cracking changes nothing.
func step_on() -> void:
	if phase != Phase.WHOLE:
		return
	phase = Phase.CRACKING
	_cracking_for = 0
	_frames_left = _frames(Tuning.current().crumble_time)


## Back whole at once, as if never stepped on.
func restore() -> void:
	var was_broken := phase == Phase.BROKEN
	phase = Phase.WHOLE
	_set_solid(true)
	queue_redraw()
	if was_broken:
		restored.emit()


## How far through its countdown it is, 0 (just landed on) to 1 (breaking).
## 0 while whole or broken.
func crack_ratio() -> float:
	if phase != Phase.CRACKING:
		return 0.0
	var total := _frames(Tuning.current().crumble_time)
	return clampf(float(_cracking_for) / float(maxi(total, 1)), 0.0, 1.0)


## Whether it holds the worker up: whole or still cracking.
func solid() -> bool:
	return phase != Phase.BROKEN


func _physics_process(_delta: float) -> void:
	match phase:
		Phase.CRACKING:
			_cracking_for += 1
			_frames_left -= 1
			queue_redraw()
			if _frames_left <= 0:
				_break()
		Phase.BROKEN:
			_frames_left -= 1
			if _frames_left <= 0 and not _worker_in_the_way():
				restore()


func _break() -> void:
	phase = Phase.BROKEN
	_frames_left = _frames(Tuning.current().crumble_return_time)
	_set_solid(false)
	queue_redraw()
	broke.emit()


func _set_solid(value: bool) -> void:
	visible = value
	var shape := get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if shape != null:
		# Deferred: the physics server may be flushing queries this frame. The
		# change lands at the end of the frame, the same frame every run.
		shape.set_deferred(&"disabled", not value)


## Whether a body other than a platform overlaps where it stands.
func _worker_in_the_way() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var box := RectangleShape2D.new()
	# A pixel in from each side, so a platform it touches never counts.
	box.size = size - Vector2(2, 2)
	query.shape = box
	query.transform = Transform2D(0.0, global_position + size / 2.0)
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.get("collider") is CharacterBody2D:
			return true
	return false


static func _frames(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)


func _draw() -> void:
	# Shakes the drawing only, never the body, harder near the break.
	var shake := roundf(SHAKE * crack_ratio())
	var side := 1.0 if _cracking_for % (2 * SHAKE_PERIOD) < SHAKE_PERIOD else -1.0
	draw_set_transform(Vector2(shake * side, 0.0))
	super._draw()
	_draw_cracks()
	draw_set_transform(Vector2.ZERO)


## Jagged cracks down from the top, one every 32 px, and a notch out of each
## top corner.
func _draw_cracks() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, 4, 3), COLOR_CRACK)
	draw_rect(Rect2(0, 3, 2, 2), COLOR_CRACK)
	draw_rect(Rect2(w - 4, 0, 4, 3), COLOR_CRACK)
	draw_rect(Rect2(w - 2, 3, 2, 2), COLOR_CRACK)
	var x := 12.0
	while x < w - 8.0:
		var y := 0.0
		var step := 0
		while y < h - 2.0:
			var dx := 1.0 if step % 2 == 0 else -1.0
			draw_rect(Rect2(x, y, 1, 3), COLOR_CRACK)
			x += dx
			y += 3.0
			step += 1
		x += 32.0

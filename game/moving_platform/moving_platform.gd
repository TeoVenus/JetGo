@tool
class_name MovingPlatform
extends Platform
## A platform that moves back and forth along a rail (see docs/GDD.md,
## Moving platforms): it waits `pause` seconds where it is placed (home),
## slides `travel` px sideways at `speed`, waits at the far end, slides back,
## and so on forever. Its place is a function of the physics frames since it
## was built, on whole pixels, so every run is the same and the level solver
## can try every moment (set_time).
##
## The worker standing on it rides along (Player); a launch from it flies as
## from a still platform: its speed is never added to the jump. It is drawn
## as a small rail cart (CartArt) whose wheels roll on a rail drawn behind it
## from end to end, in background values, so where it goes and where it
## stops is always visible. In the editor a faint outline marks the far end.

## The rail: a dark track under the cart's wheels, lit on top, with an end
## stop past each end of the platform's way.
const COLOR_RAIL := Color("262b44")
const COLOR_RAIL_LIGHT := Color("3a4466")
const COLOR_STOP := Color("5a6988")
const RAIL_THICKNESS := 4.0
const STOP_SIZE := Vector2(4, 8)
## How far the rail's top is above the platform's bottom: the wheels sit in
## it.
const RAIL_RISE := 2.0
const COLOR_EDITOR_FAR := Color("2ce8f5")

## The parts of its way, in order (see leg_at).
enum Leg { HOME, OUT, FAR, BACK }

## How far it slides from home, px: positive to the right, negative to the
## left.
@export var travel := 128.0:
	set(value):
		travel = roundf(value)
		_update_rail()
## How fast it slides, px a second.
@export_range(10.0, 240.0, 1.0, "suffix:px/s") var speed := 40.0:
	set(value):
		speed = value
		_update_rail()
## How long it waits at each end, seconds.
@export_range(0.0, 5.0, 0.05, "suffix:s") var pause := 1.0:
	set(value):
		pause = value
		_update_rail()
## Seconds into its cycle it starts at, so platforms of one screen can move
## out of step.
@export_range(0.0, 20.0, 0.05, "suffix:s") var delay := 0.0:
	set(value):
		delay = value
		_update_rail()

## How far it moved in the last physics frame (whole pixels): a worker
## standing on it moves as much.
var moved := Vector2.ZERO

## Where it was placed: the home end of its way.
var _home := Vector2.ZERO
## Physics frames since it was built (or set_time).
var _ticks := 0
## Draws the rail behind the platform and the worker.
var _rail: Node2D


func _ready() -> void:
	super._ready()
	_home = position
	# Before the worker moves, so he rides where it is this frame.
	process_physics_priority = -10
	set_physics_process(not Engine.is_editor_hint())
	_update_rail()


## A cart rides its rail clean: no grit off its ends.
func sheds_grit() -> bool:
	return false


## Seconds one trip out and back takes, pauses included.
func cycle() -> float:
	return 2.0 * (pause + absf(travel) / speed)


## How far from home it is (px, along x, whole pixels) `seconds` after it
## was built.
func offset_at(seconds: float) -> float:
	return offset_for(seconds, motion())


## Its way as one value, for tools that copy its moves (reach_sim.gd):
## travel, speed, pause, delay.
func motion() -> Vector4:
	return Vector4(travel, speed, pause, delay)


## How far from home a platform moving by `motion` (see motion()) is,
## `seconds` after it was built, in whole pixels.
static func offset_for(seconds: float, motion_: Vector4) -> float:
	var travel_ := motion_.x
	var run := absf(travel_) / motion_.y
	var pause_ := motion_.z
	var t := fposmod(seconds + motion_.w, 2.0 * (pause_ + run))
	if t < pause_:
		return 0.0
	t -= pause_
	if t < run:
		return roundf(travel_ * t / run)
	t -= run
	if t < pause_:
		return travel_
	t -= pause_
	return roundf(travel_ * (1.0 - t / run))


## Which part of its way it is on `seconds` after it was built: waiting at
## home, sliding out, waiting at the far end or sliding back. With no pause
## it never waits.
func leg_at(seconds: float) -> Leg:
	var run := absf(travel) / speed
	var t := fposmod(seconds + delay, cycle())
	if t < pause:
		return Leg.HOME
	if t < pause + run:
		return Leg.OUT
	if t < 2.0 * pause + run:
		return Leg.FAR
	return Leg.BACK


## The part of its way it is on now.
func leg() -> Leg:
	return leg_at(time())


## Whether `leg` is one it slides on.
static func rolls_on(leg_: Leg) -> bool:
	return leg_ == Leg.OUT or leg_ == Leg.BACK


## Jumps to where it is `seconds` after it was built, as if it had moved
## there (for tools: the level solver tries every moment).
func set_time(seconds: float) -> void:
	_ticks = roundi(seconds * Engine.physics_ticks_per_second)
	_place()
	moved = Vector2.ZERO


## Seconds since it was built (or set_time).
func time() -> float:
	return float(_ticks) / Engine.physics_ticks_per_second


## The home end of its way, in its parent's frame.
func home() -> Vector2:
	return _home if not Engine.is_editor_hint() else position


func _physics_process(_delta: float) -> void:
	_ticks += 1
	var before := position
	_place()
	moved = position - before
	if moved != Vector2.ZERO:
		# The rail stays put while the cart moves, and the wheels turn.
		queue_redraw()
		if is_instance_valid(_rail):
			_rail.queue_redraw()


func _place() -> void:
	position = _home + Vector2(offset_at(time()), 0.0)


## The cart's picture, whatever its style says.
func _update_art() -> void:
	super._update_art()
	if not is_node_ready():
		return
	_art_texture = ImageTexture.create_from_image(CartArt.render(Vector2i(size)))
	queue_redraw()


## The cart, then its wheels' hub marks, turned by how far it rolled.
func _draw() -> void:
	super._draw()
	var rolled := position.x - home().x
	for center in CartArt.wheel_centers(Vector2i(size)):
		draw_rect(Rect2(Vector2(CartArt.wheel_mark(center, rolled)), Vector2.ONE), CartArt.TOP)


func _update_rail() -> void:
	if not is_node_ready():
		return
	if not is_instance_valid(_rail):
		var stale := get_node_or_null(^"Rail")
		if stale != null:
			remove_child(stale)
			stale.queue_free()
		_rail = Node2D.new()
		_rail.name = "Rail"
		_rail.z_index = -1
		_rail.draw.connect(_draw_rail)
		add_child(_rail)
	_rail.queue_redraw()


## The rail from one end of the platform's way to the other, drawn in the
## platform's frame (it moves, the rail does not), and in the editor an
## outline where the platform turns back.
func _draw_rail() -> void:
	var from := home() - position
	var left := from.x + minf(0.0, travel) - STOP_SIZE.x
	var right := from.x + maxf(0.0, travel) + size.x + STOP_SIZE.x
	var y := from.y + size.y - RAIL_RISE
	_rail.draw_rect(Rect2(left, y, right - left, RAIL_THICKNESS), COLOR_RAIL)
	_rail.draw_rect(Rect2(left, y, right - left, 1.0), COLOR_RAIL_LIGHT)
	var stop_y := y + RAIL_THICKNESS / 2.0 - STOP_SIZE.y / 2.0
	_rail.draw_rect(Rect2(Vector2(left, stop_y), STOP_SIZE), COLOR_STOP)
	_rail.draw_rect(Rect2(Vector2(right - STOP_SIZE.x, stop_y), STOP_SIZE), COLOR_STOP)
	if Engine.is_editor_hint():
		_rail.draw_rect(Rect2(from + Vector2(travel, 0.0), size), COLOR_EDITOR_FAR, false, 1.0)

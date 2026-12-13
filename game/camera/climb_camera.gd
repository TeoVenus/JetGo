class_name ClimbCamera
extends Camera2D
## The camera on the climb. It frames the worker where he stands: after every
## landing it pans so his feet sit the tuning's view_below_feet above the
## bottom of the view, never past the bottom or the top of the climb. In
## flight it rises with him when his head nears the top of the view, so
## whatever he hits is on screen, and comes back down with him, never below
## the view he took off from. After a fail it holds still until the restart.
## For the ending, a scripted shot (pan_to) takes it off the climb.
##
## A launch kicks the view (kick): a recoil of a pixel or two against the
## flight, in the drawing offset only, like the quake's shake.
##
## The standing view is also a rule: its bottom edge is the fall line of the
## next jump. main.gd reads it from view_for(), the same function the camera
## frames with, and so do the level tools, so they always agree.

## How long a kick takes to step back to rest, s.
const KICK_TIME := 0.1

## The worker followed in flight.
var target: Player
## Top of the view at the bottom of the climb and at its top: the camera
## never goes past either. INF and -INF for no limit.
var lowest_top := INF
var highest_top := -INF

## Top of the standing view, eased from one landing to the next.
var _rest_top := 0.0
var _pan: Tween
## On a scripted shot (pan_to): the climb no longer moves the camera.
var _shot := false
var _tuning := Tuning.current()
## The kick now: its way, its size at the start (px), the time it has left,
## and the offset it adds now.
var _kick_way := Vector2.ZERO
var _kick_size := 0.0
var _kick_left := 0.0
var _kick := Vector2.ZERO


## The view that frames a worker standing with his feet at `feet_y`, between
## the climb's `lowest_top` and `highest_top` (view tops), on whole pixels.
static func view_for(feet_y: float, lowest: float, highest: float) -> Rect2:
	var top := roundf(feet_y + Tuning.current().view_below_feet - Level.SIZE.y)
	return Rect2(Vector2(0.0, clampf(top, highest, lowest)), Level.SIZE)


func _ready() -> void:
	# After the worker has moved, so the view never lags his flight a frame.
	process_physics_priority = 10


## Pans to the view whose top edge is at `top`, or jumps there `at_once`.
func frame(top: float, at_once := false) -> void:
	if _pan != null:
		_pan.kill()
	_shot = false
	if at_once:
		_rest_top = top
		position = Vector2(0.0, top)
		return
	# From what is on screen now: a flight may have lifted the view.
	_rest_top = position.y
	_pan = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pan.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_pan.tween_property(self, ^"_rest_top", top, _tuning.camera_pan_time)


## A scripted shot, for the ending: pans to show `view` over `seconds`, eased,
## on whole pixels, and holds it, off the climb, until the next frame(). The
## rules' view (view_for) never changes for it.
func pan_to(view: Rect2, seconds: float) -> void:
	if _pan != null:
		_pan.kill()
	_shot = true
	_pan = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pan.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_pan.tween_method(func(at: Vector2) -> void: position = at.round(), position,
			view.position, seconds)


## Kicks the view `size` px along `way` (a unit vector), then steps it back
## to rest over KICK_TIME, on whole pixels. Drawing only: the camera, the view
## and the fall line stay where they are.
func kick(way: Vector2, size: float) -> void:
	_kick_way = way.normalized()
	_kick_size = size
	_kick_left = KICK_TIME
	_set_kick(_kick_way * size)


## The kick's offset of the camera now, px.
func kick_offset() -> Vector2:
	return _kick


func _process(delta: float) -> void:
	if _kick_left <= 0.0:
		return
	_kick_left -= delta
	var size := ceilf(_kick_size * maxf(_kick_left, 0.0) / KICK_TIME)
	_set_kick(_kick_way * size)


## Adds the kick to the offset, so it never undoes a quake's shake.
func _set_kick(kick_now: Vector2) -> void:
	kick_now = kick_now.round()
	offset += kick_now - _kick
	_kick = kick_now


## Whether a scripted shot (pan_to) holds the camera.
func on_shot() -> bool:
	return _shot


func _physics_process(_delta: float) -> void:
	if _shot:
		return
	if target != null and target.state == Player.State.DEAD:
		return
	var top := _rest_top
	if target != null and target.state == Player.State.FLYING:
		var head := target.global_position.y - Player.SIZE.y / 2.0
		top = minf(top, head - _tuning.camera_top_margin)
	position = Vector2(0.0, roundf(maxf(top, highest_top)))

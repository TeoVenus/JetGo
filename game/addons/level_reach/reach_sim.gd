extends RefCounted
## A fast copy of the worker's flight for the level reach overlay (plugin.gd):
## the same launch, gravity, fans, collision box, bounce, electric-wall body
## and fall line as player.gd, stepped one physics frame at a time, but against plain
## rectangles instead of the physics engine, so it runs in the editor and on
## worker threads. The physics engine's contact margins are not copied, so a
## shot that grazes a platform's edge can end differently (about 1 shot in
## 160); tests/reach_sim_test.gd keeps it in line with the real flight, and
## the level solver stays the authority.

## What a platform is to the sim: its rectangle in the climb's frame, and
## whether touching it kills. A set piece (the reactor, see
## Reactor.preview_boxes) adds boxes that end a shot with their own `fail`
## when the collision box touches them (its pool), and boxes that are never
## stood on (its vessel): their top sheds the worker off to the side `shed`
## (-1 left, 1 right), as the vessel's sloped rim does. 0: a plain top.
class Box:
	var rect: Rect2
	var deadly: bool
	var fail: String
	var shed: float

	func _init(rect_: Rect2, deadly_: bool, fail_ := "", shed_ := 0.0) -> void:
		rect = rect_
		deadly = deadly_
		fail = fail_
		shed = shed_


## A fan's stream to the sim: its rectangle in the climb's frame and its push
## (px/s², see Fan.push).
class Wind:
	var rect: Rect2
	var push: Vector2

	func _init(rect_: Rect2, push_: Vector2) -> void:
		rect = rect_
		push = push_


const FPS := 60.0
const MAX_FRAMES := 900
## The normal a box that is never stood on pushes back with from its top,
## shedding to the right (mirrored to the left): the reactor rim's slope
## (Reactor.RIM_SLOPE_NORMAL).
const SHED_NORMAL := Vector2(0.6, -0.8)

## No hit, from _sweep.
const MISS := Vector3(INF, 0, 0)

var gravity: float
var base_thrust: float
var charge_time: float
var charge_start_rate: float
var charge_top_rate: float
var bounce_keep: float
var boxes: Array[Box] = []
var winds: Array[Wind] = []
## The boxes' rectangles, and the deadly ones' indices, read in the hot loop.
var _rects: Array[Rect2] = []
var _deadly: Array[int] = []


func _init(tuning: Tuning, boxes_: Array[Box], winds_: Array[Wind] = []) -> void:
	winds = winds_
	gravity = tuning.gravity
	base_thrust = tuning.base_thrust
	charge_time = tuning.charge_time
	charge_start_rate = tuning.charge_start_rate
	charge_top_rate = tuning.charge_top_rate
	bounce_keep = tuning.bounce_keep
	boxes = boxes_
	for i in boxes.size():
		_rects.append(boxes[i].rect)
		if boxes[i].deadly:
			_deadly.append(i)


## Hold frames that reach a full charge.
func full_frames() -> int:
	return ceili(charge_time * FPS)


## Flies one shot from `feet` (the standing worker's feet), held `frames`
## physics frames at `angle_deg` with the screen's `multiplier` and `bounds`,
## the view the jump leaves from (ClimbCamera.view_for: the fall line is its
## bottom). Returns {kind, box, x, bounced, path}: kind
## is "land" (box is the index landed on, x the feet's whole-pixel x), "fall",
## "wall", a box's own fail ("reactor"), "skid" (aimed into the ground) or
## "stuck". path holds the body's
## center every frame when `record` is set.
func fly(feet: Vector2, angle_deg: float, frames: int, multiplier: float, bounds: Rect2,
		record := false) -> Dictionary:
	var result := {"kind": "stuck", "box": -1, "x": 0.0, "bounced": false, "path": PackedVector2Array()}
	var charge := Player.charge_at(frames / FPS, charge_time)
	var speed := Player.launch_speed(Player.charge_power(charge, charge_start_rate, charge_top_rate),
			multiplier, base_thrust)
	var velocity := Vector2.from_angle(-deg_to_rad(angle_deg)) * speed
	if velocity.y >= 0.0:
		result.kind = "skid"
		return result
	var position := feet - Vector2(0, Player.SIZE.y / 2)
	var faces_left := velocity.x < 0.0
	var half := Player.SIZE / 2.0
	# The drawn body for the wall check, as player.gd _safe_from_walls.
	var hurt_half := Vector2((Player.HURT_BACK + Player.HURT_FRONT) / 2.0, half.y)
	var hurt_offset_right := Vector2((Player.HURT_FRONT - Player.HURT_BACK) / 2.0, 0.0)
	var hurt_offset_left := Vector2((Player.HURT_BACK + 1.0 - Player.HURT_FRONT + 1.0) / 2.0, 0.0)
	var outer := bounds.grow(Player.OUT_MARGIN)
	var dt := 1.0 / FPS
	var gravity_step := gravity * dt
	for frame in MAX_FRAMES:
		if record:
			result.path.append(position)
		# Summed first, as Fan.wind_at, so the float sums match the game.
		var push := Vector2.ZERO
		for wind in winds:
			if wind.rect.has_point(position):
				push += wind.push
		velocity += push * dt
		velocity.y += gravity_step
		var motion := velocity * dt
		if absf(motion.x) > 0.001:
			faces_left = motion.x < 0.0
		var hurt_center := position + (hurt_offset_left if faces_left else hurt_offset_right)
		var hurt_reach := Rect2(hurt_center - hurt_half, hurt_half * 2.0).expand(hurt_center + motion - hurt_half) \
				.expand(hurt_center + motion + hurt_half)
		var safe := 1.0
		for i in _deadly:
			if _rects[i].intersects(hurt_reach):
				safe = minf(safe, _sweep(hurt_center, hurt_half, motion, _rects[i]).x)
		# The collision box against every box, over the safe part of the move.
		var move := motion * safe
		var reach := Rect2(position - half, Player.SIZE).expand(position + move - half) \
				.expand(position + move + half)
		var first := MISS
		var first_box := -1
		for i in _rects.size():
			if _rects[i].intersects(reach):
				var hit := _sweep(position, half, move, _rects[i])
				if hit.x < first.x:
					first = hit
					first_box = i
		position += move * (first.x if first_box >= 0 else 1.0)
		if position.y > bounds.end.y or position.x < outer.position.x or position.x > outer.end.x:
			result.kind = "fall"
			return result
		if first_box >= 0:
			var normal := Vector2(first.y, first.z)
			var box := boxes[first_box]
			if box.deadly:
				result.kind = "wall"
				return result
			if box.fail:
				result.kind = box.fail
				return result
			var shed := normal.y <= Player.LANDING_NORMAL_Y and box.shed != 0.0
			if shed:
				normal = Vector2(SHED_NORMAL.x * box.shed, SHED_NORMAL.y)
			elif normal.y <= Player.LANDING_NORMAL_Y:
				result.kind = "land"
				result.box = first_box
				result.x = roundf(position.x)
				if record:
					result.path.append(position)
				return result
			if is_zero_approx(velocity.x) and absf(normal.x) > absf(normal.y):
				position.x += signf(normal.x)
				continue
			result.bounced = true
			if shed:
				velocity = Player.shed_velocity(velocity, normal, bounce_keep)
				# Slides off along the top: the sweep stops a resting
				# contact's whole move, where the real slope lets it go.
				position.x += velocity.x * dt
				continue
			velocity = velocity.bounce(normal) * bounce_keep
			velocity.y = maxf(velocity.y, 0.0)
		elif safe < 1.0:
			result.kind = "wall"
			return result
	return result


## When a box of half size `half` centered at `from` moving by `motion` first
## touches `rect`: Vector3(t (0 to 1 of the motion), the surface's normal
## pointing at the mover), or MISS if it does not this frame. Boxes already
## overlapping or only touching never count, as with the physics engine.
static func _sweep(from: Vector2, half: Vector2, motion: Vector2, rect: Rect2) -> Vector3:
	var lo := rect.position - half
	var hi := rect.end + half
	var t_enter := -INF
	var t_exit := INF
	var normal := Vector2.ZERO
	for axis in 2:
		var p := from[axis]
		var m := motion[axis]
		if is_zero_approx(m):
			if p <= lo[axis] or p >= hi[axis]:
				return MISS
			continue
		var t1 := (lo[axis] - p) / m
		var t2 := (hi[axis] - p) / m
		var n := Vector2.ZERO
		n[axis] = -signf(m)
		if t1 > t2:
			var swap := t1
			t1 = t2
			t2 = swap
		if t1 > t_enter:
			t_enter = t1
			normal = n
		t_exit = minf(t_exit, t2)
	if t_enter >= t_exit or t_enter < 0.0 or t_enter >= 1.0:
		return MISS
	return Vector3(t_enter, normal.x, normal.y)

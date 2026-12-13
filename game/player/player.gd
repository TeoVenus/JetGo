class_name Player
extends CharacterBody2D
## The jetpack worker (greybox). Aims the nozzle at the mouse cursor, charges
## while `jet` is held, launches on release, flies a deterministic arc and
## stops exactly where it lands. Hitting a platform's side or underside bounces
## it off and it falls; only deadly surfaces (the screen walls) and the
## reactor's pool kill, and the reactor's vessel is never stood on. A burst
## aimed level or into the ground skids along the platform top (the ground
## takes the downward push, more power skids farther) until it stops or runs
## off the edge and falls; once the charge has reached full it slams the
## worker into the floor (a fail). Holding past full, the faulty jetpack
## sputters: the power falls back the way it rose, so full power is a peak to
## time, never a free shot. After the grace window it warns (shaking,
## flashing light) and finally explodes. In flight, fans push him (Fan).
## It only reports what happened through signals; it never restarts levels
## or counts attempts (see CLAUDE.md, Architecture).

signal charge_started
signal launched(speed: float)
## Came to rest standing on `ground` (the platform under the feet).
signal landed(ground: Node)
## Touched down on a platform top from a flight, falling at `speed` px/s.
## Emitted just before landed.
signal touched_down(speed: float)
## Bounced off the side or underside of `platform`, hitting it at `speed`
## (px/s, the part of the velocity into the surface).
signal bounced(platform: Node, speed: float)
signal failed(kind: StringName)
## Came to rest near an edge and teeters over the drop (a near miss, only
## for show).
signal teetered
## The charge passed the grace window: the jetpack is about to explode.
signal overcharge_warned
## The launch angle changed, in whole degrees (see aim_angle_deg).
signal aim_changed(angle_deg: float)
## He reached the spot walk_to sent him to.
signal walked

enum State { IDLE, CHARGING, SKIDDING, FLYING, DEAD, WAITING, WALKING }

## The collision box, for standing on, landing on and bouncing off platforms:
## from his feet to the top of his hard hat as he stands, so a bump under a
## platform comes where his head is drawn. The body's position is its center.
const SIZE := Vector2(16, 48)
## How far the worker's drawn body reaches behind (the jetpack) and in front
## of (mask and hands) the feet column, in pixels, facing right, measured on
## his flight frames. Deadly surfaces (the electric walls) kill on contact
## with this body, not with the narrower collision box, so touching the fence
## always zaps.
const HURT_BACK := 18.0
const HURT_FRONT := 16.0

## The drawn body's box for the wall check (as wide facing either way), made
## once and shared by every worker.
static var _hurt_shape: RectangleShape2D
## Distance outside the level's sides that counts as a fall (the bottom edge
## itself is the fall line).
const OUT_MARGIN := 32.0
## A collision normal at least this much upward counts as landing on a top.
const LANDING_NORMAL_Y := -0.7
## Holds the worker, so set pieces (the reactor) can find him.
const GROUP := &"player"
## A body in this group is never stood on: touched from above it sheds the
## worker off down its slope (see shed_velocity; the reactor's vessel).
const NO_LANDING_GROUP := &"no_landing"
## Touching a body in this group is the reactor fail (the reactor's pool).
const REACTOR_POOL_GROUP := &"reactor_pool"

## The worker's animations (frames, speed, loop) live in the Sprite node's
## SpriteFrames, `sprites/worker_frames.tres`: open it in the editor's
## SpriteFrames panel to see and tune them. This script only picks which one
## plays (see _update_sprite). The vertical speed under which the curled-up
## "apex" frame shows instead of flying up or falling, in pixels a second.
const APEX_SPEED := 150.0
## The sprite pixel at the feet: centered on the bottom of the collision box
## (the Sprite node's offset is minus this).
const SPRITE_PIVOT := Vector2(24, 64)
## The jetpack's warning lamp in the deepest crouch frame (the over-charge
## warning only comes at full power), lit in the warning.
const SPRITE_LAMP := Rect2(13, 32, 2, 2)

const COLOR_LAMP_ON := Color("ff0044")
## Largest sideways shake of the greybox body, in pixels, just before it
## blows. Sideways only, so the feet stay on the platform top.
const WARNING_SHAKE := 4.0
## Blinks per second of the warning light, rising to the end of the warning.
const WARNING_BLINK_START := 6.0
const WARNING_BLINK_END := 20.0

var state: State = State.IDLE
## Seconds `jet` has been held in the current charge.
var charge_seconds := 0.0
## Launch angle in whole degrees counterclockwise from horizontal-right, aimed
## at the mouse cursor: 90 is straight up, 180 horizontal left, negative or
## above 180 points into the ground. Whole degrees, so the angle the HUD shows
## always reproduces the same flight.
var aim_angle_deg := 90.0
## Velocity at the moment of the last fail, pixels a second, for the
## presentation (a fall off the screen carries on with it). The body itself
## stops dead.
var fail_velocity := Vector2.ZERO
## Squash and stretch of the drawn body, set by the presentation (PlayerFx):
## positive is wider and shorter, negative taller and thinner. Drawing only:
## the collision box never changes. Not applied to the sprite (pixel art is
## never scaled); kept for the squash and stretch frames to come.
var visual_squash := 0.0:
	set(value):
		if value != visual_squash:
			visual_squash = value
			queue_redraw()

## How far the drawn worker sits below his body, in whole pixels: the
## landing dip, set by the presentation (PlayerFx) with the platform's, so
## his boots stay on its deck. Drawing only: the body never moves.
var visual_dip := 0.0

## `jet` state from input events this player received. Read from events rather
## than the global Input state so clicks handled by UI, or made in another
## window such as the tuning panel, never charge the jetpack.
var _jet_held := false
## A `jet` press made while ready to charge (see _ready_to_charge) is waiting
## for the next physics frame to start the charge. Presses made at any other
## time are ignored: holding through a landing or restart does nothing until
## the button is released and pressed again.
var _jet_press_pending := false
## Seconds the player has been standing still and idle since the last landing
## or reset.
var _standing_for := 0.0
## Seconds since `jet` was released during a charge. The launch waits until the
## release outlasts the tuning's debounce_time, so a worn mouse switch
## that briefly opens mid-hold does not cut the charge short.
var _released_for := 0.0
## The worker faces left (the sprite is mirrored). Kept while aiming or
## flying straight up or down.
var _faces_left := false
## Sideways jitter of the sprite in the over-charge warning, in pixels.
var _shake_x := 0.0
## Seconds spent in the over-charge warning, drives the blinking light.
var _warning_seconds := 0.0
## Seconds left teetering on the edge he stopped at (a near miss, only for
## show); 0 when not teetering.
var _teeter_left := 0.0
## Where walk_to is taking him (global x) and how fast, px/s.
var _walk_target_x := 0.0
var _walk_speed := 0.0
## The drop he teeters over is on his left.
var _teeter_drop_left := false
## The platform he stands on, from the last landing or reset: a moving one
## carries him (see _ride).
var _ground: Node = null
## He touched a top that sheds him (see shed_velocity) in the last frame of
## flight, so touching it again is the same slide, not a new bounce.
var _shedding := false

var _thrust_multiplier := 1.0
var _bounds := Rect2(Vector2.ZERO, Level.SIZE)
var _tuning := Tuning.current()

@onready var _sprite: AnimatedSprite2D = $Sprite


## Applies the gauge's multiplier and the view the next jump leaves from
## (`bounds`: its bottom edge is the fall line, its sides the screen walls).
## Called by the rules node, never computed here.
func configure(thrust_multiplier: float, bounds: Rect2) -> void:
	_thrust_multiplier = thrust_multiplier
	_bounds = bounds
	queue_redraw()


## Places the player standing with its feet at `feet_position`, ready to charge.
func reset(feet_position: Vector2) -> void:
	global_position = feet_position - Vector2(0, SIZE.y / 2)
	velocity = Vector2.ZERO
	charge_seconds = 0.0
	_released_for = 0.0
	_standing_for = 0.0
	_jet_press_pending = false
	_teeter_left = 0.0
	state = State.IDLE
	visible = true
	_ground = _ground_under()
	if is_node_ready():
		_sprite.play(&"idle")
	_update_aim()
	queue_redraw()


## Launches at once, as if `jet` had been held for `hold_seconds` and released
## with the nozzle at `angle_deg`. For tools (the level solver): play always
## goes through input. Holds past full fire the sputtered power (see
## charge_ratio).
func launch_now(hold_seconds: float, angle_deg: float) -> void:
	aim_angle_deg = angle_deg
	charge_seconds = hold_seconds
	_launch()


## Holds the player still and ignoring launches (e.g. while the camera pans
## to the next level) until the next reset. Input is still tracked, so a press
## held through the wait is ignored after the reset until pressed again.
func wait() -> void:
	velocity = Vector2.ZERO
	charge_seconds = 0.0
	_released_for = 0.0
	state = State.WAITING
	queue_redraw()


## Walks him along the ground to global x `x` at `speed` px/s, then holds
## him still again, as wait(). Only for the rules node's scripted moments
## (walking into the section exit elevator): play never walks him. Returns
## when he is there.
func walk_to(x: float, speed: float) -> void:
	if is_equal_approx(global_position.x, x):
		return
	_walk_target_x = x
	_walk_speed = speed
	_teeter_left = 0.0  # walking off the edge ends the near miss
	state = State.WALKING
	await walked


## How far into the over-charge warning the hold is: 0 until the grace window
## past full has passed, rising to 1 when the jetpack explodes.
func overcharge_warning_ratio() -> float:
	var past_full := charge_seconds - _tuning.charge_time - _tuning.grace_time
	var warning_length := _tuning.explode_time - _tuning.grace_time
	if past_full <= 0.0:
		return 0.0
	if warning_length <= 0.0:
		return 1.0
	return clampf(past_full / warning_length, 0.0, 1.0)


## How far the wait between a release and the launch (the tuning's
## debounce_time) has run, from 0 to 1. 0 while held or not charging.
func release_ratio() -> float:
	if state != State.CHARGING or _jet_held or _tuning.debounce_time <= 0.0:
		return 0.0
	return clampf(_released_for / _tuning.debounce_time, 0.0, 1.0)


## Whether the jetpack's warning lamp is lit right now: in the over-charge
## warning it blinks, faster as the blast nears. The charge meter flashes with
## it.
func warning_lamp_lit() -> bool:
	var warning := overcharge_warning_ratio() if state == State.CHARGING else 0.0
	if warning <= 0.0:
		return false
	var blink := lerpf(WARNING_BLINK_START, WARNING_BLINK_END, warning)
	return fmod(_warning_seconds * blink, 1.0) < 0.5


## Charge from 0 (empty) to 1 (full), linear in hold time: it rises to full
## over the tuning's charge_time, then the jetpack sputters and it falls back
## at the same speed, so a hold past full fires like one the same time short
## of full.
func charge_ratio() -> float:
	return charge_at(charge_seconds, _tuning.charge_time)


## The charge after holding `hold` seconds (see charge_ratio).
static func charge_at(hold: float, charge_time: float) -> float:
	var charge := hold / charge_time
	if charge > 1.0:
		charge = 2.0 - charge
	return clampf(charge, 0.0, 1.0)


## Whether the charge has reached full (and is now sputtering, if past it).
func charge_reached_full() -> bool:
	return charge_seconds >= _tuning.charge_time


## Launch power from 0 to 1 for the current charge (what the meter shows).
## A cubic from 0 to 1 whose fill speed starts at charge_start_rate and ends
## at charge_top_rate (1 = an even fill). With a fast top, low and medium
## power fill slowly while the last stretch rushes past, so a measured high
## burst is a skill shot.
func power_ratio() -> float:
	return charge_power(charge_ratio(), _tuning.charge_start_rate, _tuning.charge_top_rate)


## Cubic Hermite curve through (0, 0) and (1, 1) with slope `start_rate` at
## 0 and `top_rate` at 1. Monotonic for slopes from 0 to 3.
static func charge_power(charge: float, start_rate: float, top_rate: float) -> float:
	var x := clampf(charge, 0.0, 1.0)
	var a := start_rate + top_rate - 2.0
	var b := 3.0 - 2.0 * start_rate - top_rate
	return ((a * x + b) * x + start_rate) * x


## Launch speed for a burst of `power` (0 to 1, what the meter shows) with the
## gauge at `multiplier`. The multiplier scales how far and how high the jump
## goes, the way the gauge reads (x2.0 flies twice as far): distance grows
## with the square of the speed, so the speed grows with its square root.
static func launch_speed(power: float, multiplier: float, base_thrust: float) -> float:
	return power * sqrt(multiplier) * base_thrust


## Unit vector of the launch direction (see aim_angle_deg).
func launch_direction() -> Vector2:
	return Vector2.from_angle(-deg_to_rad(aim_angle_deg))


## Launch angle toward a point at `offset` from the nozzle, in whole degrees
## (see aim_angle_deg), limited to [min_deg, max_deg]. Angles run from -90
## (straight down, right side) to 270 (straight down, left side), so a range
## narrower than that clamps a cursor outside it to the nearer end.
static func aim_angle_toward(offset: Vector2, min_deg: float, max_deg: float) -> float:
	var angle := rad_to_deg(atan2(-offset.y, offset.x))
	# Below-left reads as past 180 so it clamps to max_deg, not min_deg.
	if angle < -90.0:
		angle += 360.0
	return clampf(roundf(angle), min_deg, max_deg)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action("jet") and not event.is_echo():
		_jet_held = event.is_pressed()
		# Only a fresh press while ready counts; the release drops it.
		_jet_press_pending = _jet_held and _ready_to_charge()


## Standing idle long enough after a landing or reset for a press to start a
## charge (the tuning's land_settle_time).
func _init() -> void:
	add_to_group(GROUP)


func _ready_to_charge() -> bool:
	return state == State.IDLE and _standing_for >= _tuning.land_settle_time


func _notification(what: int) -> void:
	# A release can be missed while the game window is unfocused.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_jet_held = false
		_jet_press_pending = false
	# Pausing drops a charge: the release is not seen while paused, so the
	# hold could not be told from a release on resume. Held through the
	# pause, the button does nothing until pressed again.
	elif what == NOTIFICATION_PAUSED:
		_jet_held = false
		_jet_press_pending = false
		if state == State.CHARGING:
			charge_seconds = 0.0
			_released_for = 0.0
			_warning_seconds = 0.0
			state = State.IDLE
			queue_redraw()


func _physics_process(delta: float) -> void:
	_ride()
	_simulate(delta)
	_update_sprite()


func _simulate(delta: float) -> void:
	if state in [State.IDLE, State.CHARGING] and move_and_collide(Vector2.DOWN, true) == null:
		_drop()
		return
	match state:
		State.IDLE:
			_update_aim()
			_standing_for += delta
			_teeter_left = maxf(_teeter_left - delta, 0.0)
			if _jet_press_pending:
				_jet_press_pending = false
				_teeter_left = 0.0
				charge_seconds = 0.0
				_released_for = 0.0
				_warning_seconds = 0.0
				state = State.CHARGING
				charge_started.emit()
		State.CHARGING:
			if _jet_held:
				# A re-press inside the debounce window continues the hold,
				# and the gap counts as held time.
				var was_warning := overcharge_warning_ratio() > 0.0
				charge_seconds += _released_for + delta
				_released_for = 0.0
				if charge_seconds >= _tuning.charge_time + _tuning.explode_time:
					_fail(&"explode")
					return
				if overcharge_warning_ratio() > 0.0:
					_warning_seconds += delta
					if not was_warning:
						overcharge_warned.emit()
				_update_aim()
			else:
				# Charge and aim stay as they were at the release.
				_released_for += delta
				if _released_for >= _tuning.debounce_time:
					_launch()
			queue_redraw()
		State.SKIDDING:
			_skid(delta)
		State.WALKING:
			_walk(delta)
		State.FLYING:
			_fly(delta)


## The ground under him is gone (a crumbling platform broke): he drops from
## where he stands, and a charge is lost without a launch. The fall is like
## any other: below the fall line it is a fail.
func _drop() -> void:
	velocity = Vector2.ZERO
	charge_seconds = 0.0
	_released_for = 0.0
	_warning_seconds = 0.0
	_jet_press_pending = false
	_teeter_left = 0.0
	_ground = null
	state = State.FLYING
	queue_redraw()


## Standing on a moving platform (or skidding along it), moves as far as it
## moved this frame. It moves first (MovingPlatform), so he is carried, never
## left behind. A launch carries none of its speed: the jump flies as from a
## still platform.
func _ride() -> void:
	if state == State.FLYING or state == State.DEAD or not is_instance_valid(_ground):
		return
	var mover := _ground as MovingPlatform
	if mover != null:
		global_position += mover.moved


## What he stands on, or null.
func _ground_under() -> Node:
	if not is_inside_tree():
		return null
	var ground := move_and_collide(Vector2.DOWN, true)
	return ground.get_collider() if ground else null


func _walk(delta: float) -> void:
	var step := _walk_speed * delta
	var left := _walk_target_x - global_position.x
	if absf(left) <= step:
		global_position.x = _walk_target_x
		velocity = Vector2.ZERO
		state = State.WAITING
		walked.emit()
		return
	# Velocity only faces the sprite; the walk moves him directly.
	velocity = Vector2(signf(left) * _walk_speed, 0.0)
	global_position.x += signf(left) * step


func _update_aim() -> void:
	var angle := aim_angle_toward(get_global_mouse_position() - global_position,
			_tuning.min_aim_angle_deg, _tuning.max_aim_angle_deg)
	if angle != aim_angle_deg:
		aim_angle_deg = angle
		queue_redraw()
		aim_changed.emit(aim_angle_deg)


func _launch() -> void:
	var full := charge_reached_full()
	var speed := launch_speed(power_ratio(), _thrust_multiplier, _tuning.base_thrust)
	velocity = launch_direction() * speed
	charge_seconds = 0.0
	_released_for = 0.0
	_shedding = false
	# Level or downward: the ground under the feet takes the vertical push.
	var into_ground := velocity.y >= 0.0
	state = State.SKIDDING if into_ground else State.FLYING
	if not into_ground:
		_sprite.play(&"launch")
	queue_redraw()
	launched.emit(speed)
	# Short of full the ground takes the burst and the worker skids; once the
	# charge has reached full it slams him into the floor and shoots him off the platform the way
	# the burst points (straight down: the way he faces). Toward a fence too
	# close to drop past, he ends in it.
	if into_ground and full:
		_update_sprite()  # faces the burst's way
		_fail(&"slam_fence" if _slam_meets_fence() else &"slam")


## Slides along the platform top with the burst's horizontal speed, slowed by
## the tuning's skid friction. Stops on the platform, or falls from the edge
## with no vertical speed (the ground took it).
func _skid(delta: float) -> void:
	velocity.y = 0.0
	velocity.x = move_toward(velocity.x, 0.0, _tuning.skid_friction * delta)
	if velocity.x == 0.0:
		# Whole pixels, like a landing, so the spot repeats exactly.
		_snap_to_pixels()
		_stand()
		return
	var motion := Vector2(velocity.x * delta, 0.0)
	var safe := _safe_from_walls(motion)
	var collision := move_and_collide(motion * safe)
	if collision:
		var kind := _fail_kind(collision)
		if kind:
			_fail(kind)
			return
		# Bounced back off a platform's side; keeps skidding the other way.
		var speed := absf(velocity.x)
		velocity.x *= -_tuning.bounce_keep
		bounced.emit(collision.get_collider(), speed)
	elif safe < 1.0:
		_fail(&"wall")
		return
	if not test_move(global_transform, Vector2.DOWN):
		state = State.FLYING


## A slam shoots the worker off the platform's edge the way he faces. True
## when a deadly wall stands past that edge closer than his drawn body
## needs to drop past it.
func _slam_meets_fence() -> bool:
	var ground := move_and_collide(Vector2.DOWN, true)
	var platform := ground.get_collider() as Platform if ground else null
	if platform == null:
		return false
	var direction := -1.0 if _faces_left else 1.0
	var edge := platform.global_position.x + (platform.size.x if direction > 0.0 else 0.0)
	var from := Vector2(edge, global_position.y)
	var reach := SIZE.x / 2.0 + HURT_FRONT + 1.0
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(direction * reach, 0.0))
	query.exclude = [get_rid()]
	var wall := get_world_2d().direct_space_state.intersect_ray(query).get("collider") as Platform
	return wall != null and wall.deadly


## Moves to whole pixels, so a resting spot reads cleanly and repeats exactly,
## keeping at least a pixel of the body over the ground: a worker who only
## just reached a platform's corner would otherwise be rounded off it and
## stand on nothing. `ground` is the collision with the platform underfoot
## (looked up when not given).
func _snap_to_pixels(ground: KinematicCollision2D = null) -> void:
	if ground == null:
		ground = move_and_collide(Vector2.DOWN, true)
	global_position = global_position.round()
	var shape_node := ground.get_collider_shape() as CollisionShape2D if ground else null
	if shape_node == null:
		return
	var top := shape_node.global_transform * shape_node.shape.get_rect()
	var half_width := SIZE.x / 2.0
	var left := maxf(global_position.x - half_width, top.position.x)
	var right := minf(global_position.x + half_width, top.end.x)
	if right - left < 1.0:
		global_position.x += signf(top.get_center().x - global_position.x) * ceilf(1.0 - (right - left))


func _stand() -> void:
	velocity = Vector2.ZERO
	_standing_for = 0.0
	_jet_press_pending = false
	state = State.IDLE
	queue_redraw()
	_start_teeter()
	_ground = _ground_under()
	landed.emit(_ground)


## A near miss: stopped with a drop within the tuning's teeter_edge_distance
## of his middle, he teeters over it for a moment (only for show). A platform
## that carries on past the edge is no drop.
func _start_teeter() -> void:
	var feet := global_position + Vector2(0, SIZE.y / 2)
	for side: float in [-1.0, 1.0]:
		var probe := feet + Vector2(side * _tuning.teeter_edge_distance, 0)
		var query := PhysicsRayQueryParameters2D.create(probe + Vector2(0, -1), probe + Vector2(0, 2))
		query.exclude = [get_rid()]
		if get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			_teeter_left = _tuning.teeter_time
			_teeter_drop_left = side < 0.0
			teetered.emit()
			return


func _fly(delta: float) -> void:
	# Fans push the flight while the middle of his body is in their stream.
	velocity += Fan.wind_at(global_position) * delta
	velocity.y += _tuning.gravity * delta
	var motion := velocity * delta
	var shedding := _shedding
	_shedding = false
	# A slide off a shedding top goes on with the rest of the frame's move,
	# once: without it, each frame would stop where it touches the slope.
	for _step in 2:
		# Stops where his body touches the fence (unless a platform is hit first).
		var safe := _safe_from_walls(motion)
		var collision := move_and_collide(motion * safe)
		# The screen's bottom edge is the fall line: once half the body is
		# below it, the worker is gone. Checked before the collision, so a
		# platform of the level below (still there, just off screen) can never
		# catch them, even one close enough to be touched in the frame the
		# line is crossed.
		var outer := _bounds.grow(OUT_MARGIN)
		if global_position.y > _bounds.end.y or global_position.x < outer.position.x \
				or global_position.x > outer.end.x:
			_fail(&"fall")
			return
		if collision == null:
			if safe < 1.0:
				_fail(&"wall")
			return
		var kind := _fail_kind(collision)
		if kind:
			_fail(kind)
			return
		var normal := collision.get_normal()
		if normal.y > LANDING_NORMAL_Y:
			_bounce(collision)
			return
		if not collision.get_collider().is_in_group(NO_LANDING_GROUP):
			# Stand exactly where it touched down, on whole pixels so the
			# landing spot reads cleanly and repeats exactly.
			_snap_to_pixels(collision)
			touched_down.emit(velocity.y)
			_stand()
			_sprite.play(&"land")
			return
		if not shedding:
			bounced.emit(collision.get_collider(), absf(velocity.dot(normal)))
		shedding = true
		_shedding = true
		velocity = shed_velocity(velocity, normal, _tuning.bounce_keep)
		motion = collision.get_remainder().slide(normal)


## Off a top that is never stood on (the reactor's rim, NO_LANDING_GROUP),
## whose surface has the upward `normal`: the speed into it is lost, the speed
## along it down its slope kept, and the speed up its slope turned around and
## shrunk to `keep` (the tuning's bounce_keep), as off a platform's side. So
## he never climbs it and slides off as fast as gravity takes him.
static func shed_velocity(speed: Vector2, normal: Vector2, keep: float) -> Vector2:
	var along := speed.slide(normal)
	# Down the slope is the way the normal leans.
	if along.x * normal.x < 0.0:
		along *= -keep
	return along


## Knocked back off a platform's side or underside: the speed into the
## surface turns around, both parts shrink to the tuning's bounce_keep, and
## any upward speed is lost, so the worker falls.
func _bounce(collision: KinematicCollision2D) -> void:
	var normal := collision.get_normal()
	if is_zero_approx(velocity.x) and absf(normal.x) > absf(normal.y):
		# Rising or falling straight along a side it is exactly flush with
		# (pixel-aligned platforms do this): step clear and keep going, or it
		# would bounce off that side every frame and hang in the air.
		global_position.x += signf(normal.x)
		return
	var speed := absf(velocity.dot(normal))
	velocity = velocity.bounce(normal) * _tuning.bounce_keep
	velocity.y = maxf(velocity.y, 0.0)
	bounced.emit(collision.get_collider(), speed)


## The share (0 to 1) of `motion` the worker can move before his drawn body
## touches a deadly wall; 1 when it never does.
func _safe_from_walls(motion: Vector2) -> float:
	# Facing the way he moves, like the sprite; straight up or down, the way
	# he faced last.
	var faces_left := motion.x < 0.0 if absf(motion.x) > 0.001 else _faces_left
	# Mirrored, the drawing sits one pixel over (see _update_sprite).
	var left := -(HURT_FRONT - 1.0) if faces_left else -HURT_BACK
	var right := HURT_BACK + 1.0 if faces_left else HURT_FRONT
	if _hurt_shape == null:
		_hurt_shape = RectangleShape2D.new()
		_hurt_shape.size = Vector2(HURT_BACK + HURT_FRONT, SIZE.y)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _hurt_shape
	query.transform = Transform2D(0.0, global_position + Vector2((left + right) / 2.0, 0.0))
	query.motion = motion
	# Deadly surfaces only, so the body-wide check never catches a platform.
	query.collision_mask = 1 << (Platform.HAZARD_LAYER - 1)
	return get_world_2d().direct_space_state.cast_motion(query)[0]


## The fail a touch of what `collision` hit is, empty when it is no fail:
## "wall" for a deadly platform, "reactor" for the reactor's pool.
static func _fail_kind(collision: KinematicCollision2D) -> StringName:
	var collider := collision.get_collider() as Node
	var platform := collider as Platform
	if platform != null and platform.deadly:
		return &"wall"
	if collider != null and collider.is_in_group(REACTOR_POOL_GROUP):
		return &"reactor"
	return &""


func _fail(kind: StringName) -> void:
	fail_velocity = velocity
	velocity = Vector2.ZERO
	state = State.DEAD
	# The fall and the slams go on with the worker's own sprite (PlayerFx
	# hides it when the slam ends in the fence); the others have their own.
	_sprite.visible = kind in [&"fall", &"slam", &"slam_fence"]
	queue_redraw()
	failed.emit(kind)


func _draw() -> void:
	if state == State.DEAD:
		return
	if warning_lamp_lit():
		# Flashing red light on the jetpack. Drawn over the sprite (it shows
		# behind this node's drawing), in the sprite's own pixels.
		draw_set_transform(_sprite.position, 0.0, _sprite.scale)
		draw_rect(Rect2(_sprite.offset + SPRITE_LAMP.position, SPRITE_LAMP.size), COLOR_LAMP_ON)
		draw_set_transform(Vector2.ZERO)


## Picks the Sprite's animation for the current state, faces it where the
## worker aims (standing) or moves (flying, skidding), and shakes it in the
## over-charge warning. Frames, speeds and loops come from the SpriteFrames;
## only the crouch frame is set here, from the charge power. Never scaled:
## squash and stretch come as drawn frames (docs/ART.md), so
## visual_squash is not applied.
func _update_sprite() -> void:
	if state == State.DEAD:
		return  # its visibility is set by the fail (see _fail)
	_sprite.visible = true
	var moving := state in [State.FLYING, State.SKIDDING, State.WALKING]
	var direction_x := velocity.x if moving else launch_direction().x
	if absf(direction_x) > 0.01:
		_faces_left = direction_x < 0.0
	if _teeter_left > 0.0 and state == State.IDLE:
		_faces_left = _teeter_drop_left  # leaning out over the drop
	_shake_x = 0.0
	var warning := overcharge_warning_ratio() if state == State.CHARGING else 0.0
	if warning > 0.0:
		# Shake the drawing only, never the physics body: the worker still
		# launches from exactly where it stands. Random jitter is presentation.
		var shake := roundf(WARNING_SHAKE * (0.5 + 0.5 * warning))
		_shake_x = roundf(randf_range(-shake, shake))
	# Mirrored, the sprite is shifted one pixel more so the pivot column lands
	# on the same screen column as when facing right.
	_sprite.scale.x = -1.0 if _faces_left else 1.0
	_sprite.position = Vector2((1.0 if _faces_left else 0.0) + _shake_x, SIZE.y / 2 + visual_dip)
	match state:
		State.CHARGING:
			# Deeper with power; the deepest while waiting out the release
			# debounce. The crouch's speed is 0, so it never advances itself.
			var count := _sprite.sprite_frames.get_frame_count(&"crouch")
			var frame := mini(floori(power_ratio() * count), count - 1)
			if release_ratio() > 0.0:
				frame = count - 1
			_sprite.animation = &"crouch"
			_sprite.frame = frame
		State.FLYING:
			# Springs out of the crouch (launch, started by _launch), flails
			# while rising, curls up at the top, then waves his arms falling.
			if _sprite.animation == &"launch" and _sprite.is_playing():
				return
			if velocity.y < -APEX_SPEED:
				_play(&"fly")
			elif velocity.y <= APEX_SPEED:
				_play(&"apex")
			else:
				_play(&"fall")
		State.SKIDDING:
			# Leans back with the boots dragging, facing the way he slides.
			_play(&"skid")
		State.WALKING:
			_play(&"walk")
		_:
			# Standing; a touchdown plays land (started by _fly) first, then a
			# near miss teeters before he steadies.
			if _sprite.animation == &"land" and _sprite.is_playing():
				return
			_play(&"teeter" if _teeter_left > 0.0 else &"idle")


## Plays `animation` unless it is already playing, so loops are not restarted.
func _play(animation: StringName) -> void:
	if _sprite.animation != animation or not _sprite.is_playing():
		_sprite.play(animation)

class_name Player
extends CharacterBody2D
## The jetpack worker (greybox). Aims the nozzle at the mouse cursor, charges
## while `jet` is held, launches on release, flies a deterministic arc and
## stops exactly where it lands. Hitting a platform's side or underside bounces
## it off and it falls; only deadly surfaces (the screen walls) kill. A burst
## aimed level or into the ground skids along the platform top (the ground
## takes the downward push) until it runs off the edge and falls. Holding past full charge still fires at full power
## within the grace window, then warns (shaking, flashing light) and finally
## explodes the jetpack.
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
## The charge passed the grace window: the jetpack is about to explode.
signal overcharge_warned
## The launch angle changed, in whole degrees (see aim_angle_deg).
signal aim_changed(angle_deg: float)

enum State { IDLE, CHARGING, SKIDDING, FLYING, DEAD, WAITING }

const SIZE := Vector2(24, 40)
## Distance outside the level's sides that counts as a fall (the bottom edge
## itself is the fall line).
const OUT_MARGIN := 32.0
## A collision normal at least this much upward counts as landing on a top.
const LANDING_NORMAL_Y := -0.7

## The worker, facing right, feet centered on the bottom row (docs/ART_BRIEF.md).
const WORKER_IDLE: Texture2D = preload("res://player/worker_idle.png")
## The crouch while charging: CROUCH_FRAMES frames left to right, each
## SPRITE_SIZE, deeper as the power builds.
const WORKER_CROUCH: Texture2D = preload("res://player/worker_crouch.png")
const CROUCH_FRAMES := 4
## The launch out of the crouch, LAUNCH_FRAMES frames of LAUNCH_FRAME_TIME
## seconds, ending in the full stretch, held LAUNCH_HOLD_TIME seconds.
const WORKER_LAUNCH: Texture2D = preload("res://player/worker_launch.png")
const LAUNCH_FRAMES := 3
const LAUNCH_FRAME_TIME := 0.05
const LAUNCH_HOLD_TIME := 0.1
## Flying after the launch: arms flailing, FLY_FRAMES frames of
## FLY_FRAME_TIME seconds, looping for the rest of the flight (the last is
## the stretch).
const WORKER_FLY: Texture2D = preload("res://player/worker_fly.png")
const FLY_FRAMES := 4
const FLY_FRAME_TIME := 0.15
## Curled up at the top of the arc, "uh-oh": shown while the vertical speed
## is within APEX_SPEED pixels a second of zero.
const WORKER_APEX: Texture2D = preload("res://player/worker_apex.png")
const APEX_SPEED := 150.0
## Falling: arms waving above the head, the hat bobbing, FALL_FRAMES frames of
## FALL_FRAME_TIME seconds, looping.
const WORKER_FALL: Texture2D = preload("res://player/worker_fall.png")
const FALL_FRAMES := 4
const FALL_FRAME_TIME := 0.12
## Touching down from a flight: squash, then rising back to the idle frame,
## LAND_FRAMES frames of LAND_FRAME_TIME seconds, once.
const WORKER_LAND: Texture2D = preload("res://player/worker_land.png")
const LAND_FRAMES := 2
const LAND_FRAME_TIME := 0.08
const SPRITE_SIZE := Vector2(48, 64)
## The sprite pixel at the feet: centered on the bottom of the collision box.
const SPRITE_PIVOT := Vector2(24, 64)
## The jetpack's warning lamp in the deepest crouch frame (the over-charge
## warning only comes at full power), lit in the warning.
const SPRITE_LAMP := Rect2(11, 32, 3, 2)
## Top of the charge meter above the body's center, clear of the hard hat.
const METER_Y := -38.0

const COLOR_DEAD := Color("e43b44")
const COLOR_NOZZLE := Color("feae34")
const COLOR_METER_BG := Color("262b44")
const COLOR_METER := Color("fee761")
const COLOR_METER_FULL := Color("e43b44")
const COLOR_LAMP_ON := Color("ff0044")
## Darker than the body but not the background color, so the blackened
## worker still reads.
const COLOR_SOOT := Color("3e2731")
const COLOR_BLAST := Color("feae34")
## Largest sideways shake of the greybox body, in pixels, just before it
## blows. Sideways only, so the feet stay on the platform top.
const WARNING_SHAKE := 4.0
## Blinks per second of the warning light, rising to the end of the warning.
const WARNING_BLINK_START := 6.0
const WARNING_BLINK_END := 20.0
## Radius of the greybox blast ring drawn on an explosion.
const BLAST_RADIUS := 28.0

var state: State = State.IDLE
## Seconds `jet` has been held in the current charge.
var charge_seconds := 0.0
## Launch angle in whole degrees counterclockwise from horizontal-right, aimed
## at the mouse cursor: 90 is straight up, 180 horizontal left, negative or
## above 180 points into the ground. Whole degrees, so the angle the HUD shows
## always reproduces the same flight.
var aim_angle_deg := 90.0
## Squash and stretch of the drawn body, set by the presentation (PlayerFx):
## positive is wider and shorter, negative taller and thinner. Drawing only:
## the collision box never changes. Not applied to the sprite (pixel art is
## never scaled); kept for the squash and stretch frames to come.
var visual_squash := 0.0:
	set(value):
		if value != visual_squash:
			visual_squash = value
			queue_redraw()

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
## Seconds since the last launch, for the launch frames.
var _flight_seconds := 0.0
## The worker is standing because he touched down from a flight (not a skid
## stopping or a restart), so the land frames play.
var _touched_down := false
## Kind of the last fail, for the greybox drawing of the dead player.
var _fail_kind: StringName
## Seconds spent in the over-charge warning, drives the blinking light.
var _warning_seconds := 0.0

var _thrust_multiplier := 1.0
var _bounds := Rect2(Vector2.ZERO, Level.SIZE)
var _tuning := Tuning.current()


## Applies the level's gauge values. Called by the rules node, never computed here.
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
	_touched_down = false
	_jet_press_pending = false
	state = State.IDLE
	_update_aim()
	queue_redraw()


## Launches at once, as if `jet` had been held for `hold_seconds` and released
## with the nozzle at `angle_deg`. For tools (the level solver): play always
## goes through input. Holds past the full charge fire at full power.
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


## Charge from 0 (empty) to 1 (full), linear in hold time.
func charge_ratio() -> float:
	return clampf(charge_seconds / _tuning.charge_time, 0.0, 1.0)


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
func _ready_to_charge() -> bool:
	return state == State.IDLE and _standing_for >= _tuning.land_settle_time


func _notification(what: int) -> void:
	# A release can be missed while the game window is unfocused.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_jet_held = false
		_jet_press_pending = false


func _physics_process(delta: float) -> void:
	match state:
		State.IDLE:
			_update_aim()
			_standing_for += delta
			if _touched_down and _standing_for < LAND_FRAMES * LAND_FRAME_TIME + delta:
				queue_redraw()
			if _jet_press_pending:
				_jet_press_pending = false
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
		State.FLYING:
			_flight_seconds += delta
			_fly(delta)
			queue_redraw()


func _update_aim() -> void:
	var angle := aim_angle_toward(get_global_mouse_position() - global_position,
			_tuning.min_aim_angle_deg, _tuning.max_aim_angle_deg)
	if angle != aim_angle_deg:
		aim_angle_deg = angle
		queue_redraw()
		aim_changed.emit(aim_angle_deg)


func _launch() -> void:
	var speed := power_ratio() * _thrust_multiplier * _tuning.base_thrust
	var held := charge_seconds
	velocity = launch_direction() * speed
	charge_seconds = 0.0
	_released_for = 0.0
	_flight_seconds = 0.0
	# Level or downward: the ground under the feet takes the vertical push.
	var into_ground := velocity.y >= 0.0
	state = State.SKIDDING if into_ground else State.FLYING
	queue_redraw()
	launched.emit(speed)
	# Only a tap into the ground is a nudge; a real charge slams the worker
	# into the floor.
	if into_ground and held > _tuning.ground_burst_safe_time:
		_fail(&"slam")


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
	var collision := move_and_collide(Vector2(velocity.x * delta, 0.0))
	if collision:
		if _is_deadly(collision):
			_fail(&"wall")
			return
		# Bounced back off a platform's side; keeps skidding the other way.
		var speed := absf(velocity.x)
		velocity.x *= -_tuning.bounce_keep
		bounced.emit(collision.get_collider(), speed)
	if not test_move(global_transform, Vector2.DOWN):
		state = State.FLYING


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
	_touched_down = false
	_jet_press_pending = false
	state = State.IDLE
	queue_redraw()
	var ground := move_and_collide(Vector2.DOWN, true)
	landed.emit(ground.get_collider() if ground else null)


func _fly(delta: float) -> void:
	velocity.y += _tuning.gravity * delta
	var collision := move_and_collide(velocity * delta)
	# The screen's bottom edge is the fall line: once half the body is below
	# it, the worker is gone. Checked before the collision, so a platform of
	# the level below (still there, just off screen) can never catch them,
	# even one close enough to be touched in the frame the line is crossed.
	var outer := _bounds.grow(OUT_MARGIN)
	if global_position.y > _bounds.end.y or global_position.x < outer.position.x \
			or global_position.x > outer.end.x:
		_fail(&"fall")
		return
	if collision:
		if _is_deadly(collision):
			_fail(&"wall")
		elif collision.get_normal().y <= LANDING_NORMAL_Y:
			# Stand exactly where it touched down, on whole pixels so the
			# landing spot reads cleanly and repeats exactly.
			_snap_to_pixels(collision)
			touched_down.emit(velocity.y)
			_stand()
			_touched_down = true
		else:
			_bounce(collision)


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


static func _is_deadly(collision: KinematicCollision2D) -> bool:
	var platform := collision.get_collider() as Platform
	return platform != null and platform.deadly


func _fail(kind: StringName) -> void:
	_fail_kind = kind
	velocity = Vector2.ZERO
	state = State.DEAD
	queue_redraw()
	failed.emit(kind)


func _draw() -> void:
	var body := Rect2(-SIZE / 2, SIZE)
	if state == State.DEAD and _fail_kind == &"explode":
		# Greybox blast until the explosion animation exists: a soot-black
		# worker in a blast ring.
		draw_rect(body, COLOR_SOOT)
		draw_rect(body.grow(-1.0), COLOR_DEAD, false, 2.0)
		draw_arc(Vector2.ZERO, BLAST_RADIUS, 0.0, TAU, 24, COLOR_BLAST, 4.0)
		return
	if state == State.DEAD:
		draw_rect(body, COLOR_DEAD)
	else:
		_draw_worker()
	if state == State.IDLE or state == State.CHARGING:
		# Greybox nozzle: a pointer from the body's center out past its edge.
		var tip := (launch_direction() * 40.0).round()
		draw_line(Vector2.ZERO, tip, COLOR_NOZZLE, 2.0)
	if state == State.CHARGING:
		var meter := Rect2(-16, METER_Y, 32, 6)
		draw_rect(meter, COLOR_METER_BG)
		var fill := meter
		# The meter shows launch power, so it reads what the jump will do.
		fill.size.x = roundf(meter.size.x * power_ratio())
		draw_rect(fill, COLOR_METER_FULL if charge_ratio() >= 1.0 else COLOR_METER)


## Draws the worker sprite with its feet on the bottom of the collision box,
## facing where he aims (standing) or flies, shaking and blinking the jetpack
## lamp in the over-charge warning. Never scaled: squash and stretch come as
## drawn frames (docs/ART_BRIEF.md), so visual_squash is not applied here.
func _draw_worker() -> void:
	var direction_x := velocity.x if state == State.FLYING else launch_direction().x
	if absf(direction_x) > 0.01:
		_faces_left = direction_x < 0.0
	var feet := Vector2(0, SIZE.y / 2)
	var warning := overcharge_warning_ratio() if state == State.CHARGING else 0.0
	if warning > 0.0:
		# Shake the drawing only, never the physics body: the worker still
		# launches from exactly where it stands. Random jitter is presentation.
		var shake := roundf(WARNING_SHAKE * (0.5 + 0.5 * warning))
		feet.x += roundf(randf_range(-shake, shake))
	# Mirrored, the texture is shifted one pixel more so the pivot column
	# lands on the same screen column as when facing right.
	draw_set_transform(feet, 0.0, Vector2(-1.0 if _faces_left else 1.0, 1.0))
	var origin := -SPRITE_PIVOT - Vector2(1.0 if _faces_left else 0.0, 0.0)
	var sheet := WORKER_IDLE
	var frame := 0
	match state:
		State.IDLE:
			if _touched_down and _standing_for < LAND_FRAMES * LAND_FRAME_TIME:
				sheet = WORKER_LAND
				frame = floori(_standing_for / LAND_FRAME_TIME)
		State.CHARGING:
			# Deeper with power; the deepest while waiting out the release debounce.
			sheet = WORKER_CROUCH
			frame = mini(floori(power_ratio() * CROUCH_FRAMES), CROUCH_FRAMES - 1)
			if release_ratio() > 0.0:
				frame = CROUCH_FRAMES - 1
		State.FLYING:
			# Springs up out of the crouch, holds the stretch, flails while
			# rising, curls up at the top, then waves his arms on the way down.
			var launch_time := (LAUNCH_FRAMES - 1) * LAUNCH_FRAME_TIME + LAUNCH_HOLD_TIME
			if _flight_seconds < launch_time:
				sheet = WORKER_LAUNCH
				frame = mini(floori(_flight_seconds / LAUNCH_FRAME_TIME), LAUNCH_FRAMES - 1)
			elif velocity.y < -APEX_SPEED:
				sheet = WORKER_FLY
				frame = floori((_flight_seconds - launch_time) / FLY_FRAME_TIME) % FLY_FRAMES
			elif velocity.y <= APEX_SPEED:
				sheet = WORKER_APEX
			else:
				sheet = WORKER_FALL
				frame = floori(_flight_seconds / FALL_FRAME_TIME) % FALL_FRAMES
	draw_texture_rect_region(sheet, Rect2(origin, SPRITE_SIZE),
			Rect2(Vector2(frame * SPRITE_SIZE.x, 0), SPRITE_SIZE))
	if warning > 0.0:
		# Flashing red light on the jetpack, blinking faster as it nears the blast.
		var blink := lerpf(WARNING_BLINK_START, WARNING_BLINK_END, warning)
		if fmod(_warning_seconds * blink, 1.0) < 0.5:
			draw_rect(Rect2(origin + SPRITE_LAMP.position, SPRITE_LAMP.size), COLOR_LAMP_ON)
	draw_set_transform(Vector2.ZERO)

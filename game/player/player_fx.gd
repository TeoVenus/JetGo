class_name PlayerFx
extends Node2D

## A slammed worker went off the platform's edge, blasted down (for the sound).
signal slam_dropped
## A slammed worker slid into an electric fence and is zapped (for the sound).
signal slam_zapped
## Greybox game feel for the worker. Presentation only (see CLAUDE.md,
## Architecture): it listens to the player's signals and reads its public
## state, and never changes gameplay.
## - Crouch: the body squashes as the charge builds, deepest in the wait
##   between release and launch (the debounce), so the jump gets a wind-up
##   without delaying the input.
## - Launch: a stretch and a small dust puff.
## - Smoke: puffs left along the flight from the nozzle, bigger while the
##   flame burns, hanging and fading (SmokeTrail): the arc just flown.
## - Thrust flame: burns from the launch while the worker climbs fast, from
##   big to small as the climb slows, and goes out just before the apex.
## - Flight: stretched by vertical speed, round at the top of the arc.
## - Landing: a squash and a dust puff, both sized by the landing speed.
## - Explosion fail: the over-charged jetpack blows up (skeleton flash, blast,
##   only the smouldering boots left standing, the hard hat dropping onto
##   them), facing the way the worker faced. Hidden again on the restart.
## - Wall fail: zapped on the electric fence (convulsions with arcs, skeleton
##   flashes, charred). After a short hit-stop he hops off it with the zap
##   playing on, catches fire (hunched over), then falls flailing on fire,
##   down to the first platform top below (in flames there) or off the
##   screen. Hidden again on the restart.
## - Fall fail: off the bottom of the screen, the worker keeps falling in his
##   falling pose with the speed he had and the game's gravity, out of view
##   before the restart.
## - Slam fail: a full-power burst into the floor. He is slammed into a deep
##   squat with a burst of dust, shoots off the platform the way he faces in
##   a skid, then his own jetpack blasts him head first down out of the
##   screen (the falling pose and the flame flipped upside down, pixel for
##   pixel). Toward a fence too close to drop past, he slides into it and
##   the wall fail plays from there.

## Crouch at full charge (0.1 = 10 % wider and 10 % shorter).
const CHARGE_SQUASH := 0.1
## Extra crouch reached at the end of the wait between release and launch.
const RELEASE_SQUASH := 0.12
## Stretch at the moment of launch, at a launch speed of LAUNCH_STRETCH_SPEED.
const LAUNCH_STRETCH := 0.3
const LAUNCH_STRETCH_SPEED := 600.0
## Most stretch in flight, reached at FLIGHT_STRETCH_SPEED vertical speed.
const FLIGHT_STRETCH := 0.18
const FLIGHT_STRETCH_SPEED := 600.0
## Squash on touchdown at LANDING_SQUASH_SPEED falling speed or more.
const LANDING_SQUASH := 0.35
const LANDING_SQUASH_SPEED := 600.0
## How fast the shape eases back toward its resting shape, per second.
const RECOVER_RATE := 14.0
## The landing dip: on touchdown the platform's drawing and the worker's sink
## this many pixels for DIP_TIME seconds, then spring back, so the deck gives
## a little under his boots. Drawing only, neither body moves.
const DIP := 1.0
const DIP_TIME := 0.1
## Grit off the ends of the platform landed on (Platform.shed_grit): none
## below GRIT_FROM of the landing's strength, then one speck an end, up to
## GRIT_MOST at the hardest landing.
const GRIT_FROM := 0.45
const GRIT_MOST := 2
## Distance between two smoke puffs along a flight, px.
const SMOKE_SPACING := 6.0
## The smoke starts this far down the flame from the nozzle, px.
const SMOKE_DOWN := 3.0

## The flame goes out once the worker climbs slower than this, in pixels a
## second: a little above Player.APEX_SPEED, so it is out just before the
## curled-up apex frame shows.
const FLAME_OUT_SPEED := 260.0
## Upward speeds at which the flame is drawn big and medium (smaller: small).
## The big flame, with its white core, only burns in strong launches.
const FLAME_BIG_SPEED := 600.0
const FLAME_MEDIUM_SPEED := 400.0
## Climbing speed at which the thrust counts as full strength (see
## thrust_strength), about a full straight-up launch at x1.0.
const FLAME_FULL_SPEED := 900.0
## thrust_strength while the flame burns, even when the climb is slow (the
## shortest burn of a weak shot).
const THRUST_MIN_STRENGTH := 0.05
## Shortest burn, in seconds, so even a nudge shows a puff of fire.
const FLAME_MIN_TIME := 0.1
## Where the flame's top-left pixel goes in each frame of the worker's
## animations, in the worker sprite's own pixels: its top row on the
## nozzle's bottom outline, columns 7-8 under the nozzle's two pixels (see
## art_source/player/thrust_flame.py). The flame is drawn over the sprite,
## so the fire comes straight out of the nozzle's mouth. No flame in
## animations not listed.
const FLAME_SPOTS := {
	&"launch": [Vector2(3, 49), Vector2(5, 43), Vector2(6, 39)],
	&"fly": [Vector2(6, 37), Vector2(6, 37), Vector2(6, 37), Vector2(6, 39)],
}

## Where the flame's top-left pixel goes in each frame of the "fall"
## animation, like FLAME_SPOTS. Only the slam burns it there, flipped.
const FALL_FLAME_SPOTS: Array[Vector2] = [Vector2(6, 44), Vector2(6, 44), Vector2(6, 43), Vector2(6, 43)]
## Height of the flame's frames, to place it flipped.
const FLAME_HEIGHT := 24.0

## Seconds the slammed worker stays squashed into the floor before he shoots
## off.
const SLAM_IMPACT_TIME := 0.15
## Speed he shoots along the platform top, pixels a second.
const SLAM_SLIDE_SPEED := 420.0
## Off the edge: his sideways speed kept, and the jetpack's downward push
## (pixels a second, and pixels a second squared, well above gravity).
const SLAM_DROP_KEEP := 0.25
const SLAM_BLAST_START_SPEED := 120.0
const SLAM_BLAST_ACCEL := 3600.0

## Dust particles per side for the smallest and the hardest puff.
const DUST_MIN := 3
const DUST_MAX := 8
const DUST_LIFETIME := 0.45
## Size of the launch puff for the weakest launch (0 to 1, as a landing
## strength). The ground takes the push, so even a nudge kicks up some dust.
const LAUNCH_DUST := 0.3
## Outward speed of the dust for the smallest and the hardest puff.
const DUST_SPEED_MIN := 60.0
const DUST_SPEED_MAX := 140.0
const COLOR_DUST := Color("c0cbdc")
const COLOR_DUST_FADE := Color("8b9bb4", 0.0)

## Seconds the zapped worker sticks to the fence before he drops (the zap
## plays on as he falls): a short hit-stop, so a fail never holds up play.
const ZAP_STICK_TIME := 0.25
## Upward speed he pops off the fence with, pixels a second (the cartoon death
## hop): a little more time on screen for the burning to show.
const ZAP_HOP_SPEED := 240.0
## Seconds of the hunched in-flames pose after the zap, as the fire catches,
## before the flailing fall loop.
const BURN_POSE_TIME := 0.3

## How far his lying body reaches out on each side of his feet, pixels (the
## lie clip in worker_zap.png, flames aside).
const LIE_REACH := 31.0

var _squash := 0.0
## The platform dipping under the worker, and how long its dip has left.
var _dip_platform: Platform
var _dip_left := 0.0
## Touched down this frame: the landing that follows dips its platform.
var _dip_pending := false
## How hard the last touchdown was, 0 to 1, for the grit.
var _landing_strength := 0.0
## Seconds left stuck to the fence; below 0 not stuck.
var _zap_stick := -1.0
## Seconds left in the in-flames pose before the fall loop; below 0 not
## waiting.
var _burn_wait := -1.0
## The zapped worker is in the air, off the fence (not stuck, not at rest).
var _zap_falling := false
## His vertical speed while in the air, pixels a second, down positive.
var _zap_fall_speed := 0.0
## The zapped worker came to rest on a platform top.
var _zap_landed := false
## His stagger clear of a wall as he collapses (see _collapse).
var _lie_shift: Tween
## The slam fail's phase (see _update_slam).
enum Slam { NONE, IMPACT, SLIDE, BLAST }
var _slam := Slam.NONE
var _slam_time := 0.0
## 1 sliding right, -1 left.
var _slam_direction := 1.0
## The platform edge he slides off, global x.
var _slam_edge_x := 0.0
## Toward a fence: the fence's face, global x, where the slide ends (NAN
## when he goes off the edge).
var _slam_fence_x := NAN
## Fallen off the screen: the sprite carries on down until the restart.
var _falling_off := false
## Speed of the falling sprite, pixels a second, down positive.
var _fall_velocity := Vector2.ZERO
## Where the sprite was at the fall, and how far it has fallen since.
var _fall_start := Vector2.ZERO
var _fall_offset := Vector2.ZERO
var _tuning := Tuning.current()
## Seconds since the launch while the flame burns; below 0 it is out.
var _burn_time := -1.0
var _dust_ramp := Gradient.new()
var _smoke: SmokeTrail
## Where the last puff was left; INF before the first puff of a flight.
var _smoke_last := Vector2.INF
## Where the smoke comes from, from the worker's middle: kept from the last
## frame the flame showed.
var _nozzle := Vector2.ZERO
var _was_dead := false

@onready var _player: Player = get_parent()
@onready var _sprite: AnimatedSprite2D = $"../Sprite"
## A child of the worker's sprite, so it mirrors with it.
@onready var _flame: AnimatedSprite2D = $"../Sprite/Flame"
## The explosion fail, feet on the worker's feet like the sprite.
@onready var _explosion: AnimatedSprite2D = $"../Explosion"
## The wall fail, feet on the worker's feet like the sprite.
@onready var _zap: AnimatedSprite2D = $"../Zap"
@onready var _zap_rest := _zap.position


func _ready() -> void:
	# The dust puffs are drawn behind the body.
	show_behind_parent = true
	_flame.visible = false
	_explosion.visible = false
	_zap.visible = false
	_zap.animation_finished.connect(_on_zap_finished)
	_dust_ramp.set_color(0, COLOR_DUST)
	_dust_ramp.set_color(1, COLOR_DUST_FADE)
	_smoke = SmokeTrail.new()
	_smoke.name = "Smoke"
	add_child(_smoke)
	_player.launched.connect(_on_launched)
	_player.touched_down.connect(_on_touched_down)
	_player.landed.connect(_on_landed)
	_player.failed.connect(_on_failed)


func _process(delta: float) -> void:
	var target := _resting_squash()
	_squash = lerpf(_squash, target, 1.0 - exp(-RECOVER_RATE * delta))
	if absf(_squash - target) < 0.01:
		_squash = target
	_player.visual_squash = _squash
	if _dip_left > 0.0:
		_dip_left -= delta
		if _dip_left <= 0.0:
			_end_dip()
	_update_flame(delta)
	_update_smoke()
	if _slam != Slam.NONE:
		if _player.state != Player.State.DEAD:
			_end_slam()  # restarted: the player places the sprite again
		else:
			_update_slam(delta)
	if _explosion.visible and _player.state != Player.State.DEAD:
		# Restarted: the worker is back in one piece.
		_explosion.visible = false
		_explosion.stop()
	if _falling_off:
		if _player.state != Player.State.DEAD:
			_falling_off = false  # restarted: the player places the sprite again
		else:
			_fall_off_screen(delta)
	if _zap.visible:
		if _player.state != Player.State.DEAD:
			_zap.visible = false
			_zap.stop()
			if _lie_shift != null:
				_lie_shift.kill()
		else:
			_update_zapped(delta)


## The shape the body eases toward in the player's current state.
func _resting_squash() -> float:
	match _player.state:
		Player.State.CHARGING:
			return CHARGE_SQUASH * _player.power_ratio() \
					+ RELEASE_SQUASH * _player.release_ratio()
		Player.State.FLYING:
			return -FLIGHT_STRETCH * clampf(absf(_player.velocity.y) / FLIGHT_STRETCH_SPEED, 0.0, 1.0)
	return 0.0


func _on_launched(speed: float) -> void:
	# He leaves the deck; it springs back on its own.
	_player.visual_dip = 0.0
	var strength := clampf(speed / LAUNCH_STRETCH_SPEED, 0.0, 1.0)
	# A burst into the ground skids instead of lifting off: no stretch.
	if _player.state == Player.State.FLYING:
		_squash = -LAUNCH_STRETCH * strength
	_burn_time = 0.0
	_puff(LAUNCH_DUST + (1.0 - LAUNCH_DUST) * 0.5 * strength)
	_smoke_last = Vector2.INF


func _on_failed(kind: StringName) -> void:
	_end_dip()
	match kind:
		&"explode":
			_show_fail(_explosion, &"explode")
		&"wall":
			_start_zap(0.0)
		&"slam":
			_start_slam(false)
		&"slam_fence":
			_start_slam(true)
		&"fall":
			_falling_off = true
			_fall_velocity = _player.fail_velocity
			_fall_start = _sprite.position
			_fall_offset = Vector2.ZERO


## The slam fail: squashed into the floor where he stands, facing the way he
## faced. `to_fence`: the edge he shoots toward has a fence too close to drop
## past, so he slides into it.
func _start_slam(to_fence: bool) -> void:
	_slam = Slam.IMPACT
	_slam_time = 0.0
	_slam_direction = -1.0 if _sprite.scale.x < 0.0 else 1.0
	_fall_start = _sprite.position
	_fall_offset = Vector2.ZERO
	_sprite.animation = &"land"
	_sprite.stop()  # the deepest squat, frame 0
	_puff(1.0)
	_slam_edge_x = _player.global_position.x
	var feet := _sprite.global_position
	var query := PhysicsRayQueryParameters2D.create(feet + Vector2(0, -1), feet + Vector2(0, 4))
	query.exclude = [_player.get_rid()]
	var ground := get_world_2d().direct_space_state.intersect_ray(query).get("collider") as Platform
	if ground != null:
		var left := ground.global_position.x
		_slam_edge_x = left + ground.size.x if _slam_direction > 0.0 else left
	_slam_fence_x = NAN
	if to_fence:
		var from := _player.global_position
		var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(_slam_direction * 200.0, 0.0))
		ray.exclude = [_player.get_rid()]
		var hit := get_world_2d().direct_space_state.intersect_ray(ray)
		var wall := hit.get("collider") as Platform
		if wall != null and wall.deadly:
			_slam_fence_x = hit["position"].x


## Squash, then the skid along the platform top, then off the edge and
## blasted down by the jetpack, out of the screen. All of it drawn on whole
## pixels.
func _update_slam(delta: float) -> void:
	_slam_time += delta
	match _slam:
		Slam.IMPACT:
			if _slam_time >= SLAM_IMPACT_TIME:
				_slam = Slam.SLIDE
				_sprite.play(&"skid")
		Slam.SLIDE:
			_fall_offset.x += _slam_direction * SLAM_SLIDE_SPEED * delta
			if not is_nan(_slam_fence_x):
				# Zapped as soon as his drawn front touches the fence, like
				# flying into it.
				var front := _player.global_position.x + _fall_offset.x + _slam_direction * Player.HURT_FRONT
				if (front - _slam_fence_x) * _slam_direction >= 0.0:
					_fall_offset.x -= (front - _slam_fence_x)
					_slam = Slam.NONE
					_sprite.visible = false
					_sprite.position = _fall_start
					_start_zap(roundf(_fall_offset.x))
					slam_zapped.emit()
					return
				_sprite.position = _fall_start + _fall_offset.round()
				return
			# Off once all of his boots are past the edge.
			var past := (_player.global_position.x + _fall_offset.x - _slam_edge_x) * _slam_direction
			if past > Player.SIZE.x / 2.0:
				_slam = Slam.BLAST
				_fall_velocity = Vector2(_slam_direction * SLAM_SLIDE_SPEED * SLAM_DROP_KEEP, SLAM_BLAST_START_SPEED)
				_sprite.flip_v = true
				_sprite.play(&"fall")
				_flame.flip_v = true
				_flame.visible = true
				_flame.play(&"big")
				slam_dropped.emit()
		Slam.BLAST:
			_fall_velocity.y += SLAM_BLAST_ACCEL * delta
			_fall_offset += _fall_velocity * delta
			# Upside down the nozzle points up: the flame, flipped too, blasts
			# up out of it.
			var spot := FALL_FLAME_SPOTS[mini(_sprite.frame, FALL_FLAME_SPOTS.size() - 1)]
			var canvas := _sprite.sprite_frames.get_frame_texture(&"fall", 0).get_height()
			_flame.position = _sprite.offset + Vector2(spot.x, canvas - spot.y - FLAME_HEIGHT)
	_sprite.position = _fall_start + _fall_offset.round()


func _end_slam() -> void:
	_slam = Slam.NONE
	_sprite.flip_v = false
	_flame.flip_v = false
	_flame.visible = false
	_flame.stop()


## The fall fail: the sprite goes on with the worker's speed and the game's
## gravity, drawn on whole pixels.
func _fall_off_screen(delta: float) -> void:
	_fall_velocity.y += _tuning.gravity * delta
	_fall_offset += _fall_velocity * delta
	_sprite.position = _fall_start + _fall_offset.round()


## The wall fail: zapped on the fence `shift_x` pixels from the worker's spot
## (a slam slides him there), stuck for the hit-stop, then dropping off it.
func _start_zap(shift_x: float) -> void:
	_zap.position = _zap_rest
	_zap_stick = ZAP_STICK_TIME
	_burn_wait = -1.0
	_zap_falling = false
	_zap_landed = false
	_show_fail(_zap, &"zap")
	_zap.position.x += shift_x


## Plays a fail animation on the worker's spot, mirrored like the sprite (one
## pixel over, so the feet stay on the same column), without the warning's
## shake.
func _show_fail(fail: AnimatedSprite2D, animation: StringName) -> void:
	var faces_left := _sprite.scale.x < 0.0
	fail.scale.x = -1.0 if faces_left else 1.0
	fail.position.x = 1.0 if faces_left else 0.0
	fail.visible = true
	fail.play(animation)


## Zapped and charred: he catches fire (hunched over in flames, then flailing
## once he is falling). Down on a platform, burnt out, he collapses and lies
## there in the flames.
func _on_zap_finished() -> void:
	if _player.state != Player.State.DEAD:
		return
	if _zap.animation == &"collapse":
		_zap.play(&"lie")
	elif _zap.animation == &"zap":
		if _zap_landed:
			_collapse()
		else:
			_zap.play(&"burn")
			_burn_wait = BURN_POSE_TIME


## The wall fail after the hit-stop: he hops off the fence and falls while the
## zap plays on, and switches to the flailing fall once the fire has caught.
func _update_zapped(delta: float) -> void:
	if _zap_stick >= 0.0:
		_zap_stick -= delta
		if _zap_stick < 0.0:
			_zap_falling = true
			_zap_fall_speed = -ZAP_HOP_SPEED
	if _burn_wait >= 0.0:
		_burn_wait -= delta
		if _burn_wait < 0.0:
			_zap.play(&"fall")
	if _zap_falling:
		_fall_burning(delta)


## Moves him with the game's gravity until his feet come down on a platform
## top (he stays there: the zap plays out, then he collapses) or forever below
## the screen.
func _fall_burning(delta: float) -> void:
	_zap_fall_speed += _tuning.gravity * delta
	var step := _zap_fall_speed * delta
	if step <= 0.0:
		_zap.position.y += step
		return
	var feet := _zap.global_position
	# From a pixel above the feet, so a platform he already stands on counts.
	var query := PhysicsRayQueryParameters2D.create(feet + Vector2(0, -1), feet + Vector2(0, step))
	query.exclude = [_player.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	var ground := hit.get("collider") as Platform
	if ground != null and not ground.deadly:
		_zap.global_position.y = roundf(hit["position"].y)
		_zap_falling = false
		_zap_landed = true
		_burn_wait = -1.0
		if _zap.animation != &"zap":
			_collapse()
	else:
		_zap.position.y += step


## Burnt out on a platform: he collapses face down. Where a wall (the fence
## that zapped him) is too close to lie down, he staggers away from it as he
## goes down, so he lies clear of it.
func _collapse() -> void:
	_zap.play(&"collapse")
	var feet := _zap.global_position + Vector2(0, -4)
	var shift := 0.0
	for side: float in [-1.0, 1.0]:
		var query := PhysicsRayQueryParameters2D.create(feet, feet + Vector2(side * LIE_REACH, 0))
		query.exclude = [_player.get_rid()]
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			shift -= side * (LIE_REACH - absf(hit["position"].x - feet.x))
	if shift != 0.0:
		var duration := _zap.sprite_frames.get_frame_count(&"collapse") / _zap.sprite_frames.get_animation_speed(&"collapse")
		_lie_shift = create_tween()
		_lie_shift.tween_property(_zap, "position:x", _zap.position.x + roundf(shift), duration)


func _on_touched_down(speed: float) -> void:
	var strength := clampf(speed / LANDING_SQUASH_SPEED, 0.0, 1.0)
	_squash = LANDING_SQUASH * strength
	_puff(strength)
	_dip_pending = true
	_landing_strength = strength


## After a touchdown: the platform he landed on dips under him (not an
## elevator's floor or anything else that is not a platform, nor a platform
## that cannot dip).
func _on_landed(ground: Node) -> void:
	if not _dip_pending:
		return
	_dip_pending = false
	_end_dip()
	var platform := ground as Platform
	if platform == null or not platform.can_dip():
		return
	if platform.sheds_grit():
		platform.shed_grit(grit_for(_landing_strength))
	_dip_platform = platform
	_dip_left = DIP_TIME
	platform.visual_dip = DIP
	_player.visual_dip = DIP


## Specks of grit off each end for a landing of `strength` (0 to 1): none
## on a light landing, a few on a hard one.
static func grit_for(strength: float) -> int:
	if strength < GRIT_FROM:
		return 0
	return 1 + roundi((GRIT_MOST - 1) * inverse_lerp(GRIT_FROM, 1.0, strength))


## Springs the platform and the worker back up.
func _end_dip() -> void:
	if is_instance_valid(_dip_platform):
		_dip_platform.visual_dip = 0.0
	_dip_platform = null
	_dip_left = 0.0
	_player.visual_dip = 0.0


## Kicks up dust from the platform top under the feet, out to both sides.
## `strength` from 0 (a light touch) to 1 (a hard hit) sets its size.
func _puff(strength: float) -> void:
	var feet := (_player.global_position + Vector2(0, Player.SIZE.y / 2)).round()
	for side: float in [-1.0, 1.0]:
		var dust := CPUParticles2D.new()
		# Stays where it was kicked up, not riding along with the worker.
		dust.top_level = true
		# Just outside the boots (the body box), so it is not hidden behind them.
		dust.global_position = feet + Vector2(side * (Player.SIZE.x / 2 + 2), -2)
		dust.one_shot = true
		dust.explosiveness = 1.0
		dust.amount = roundi(lerpf(DUST_MIN, DUST_MAX, strength))
		dust.lifetime = DUST_LIFETIME
		dust.lifetime_randomness = 0.4
		dust.direction = Vector2(side, -0.5)
		dust.spread = 25.0
		dust.initial_velocity_min = lerpf(DUST_SPEED_MIN, DUST_SPEED_MAX, strength) * 0.5
		dust.initial_velocity_max = lerpf(DUST_SPEED_MIN, DUST_SPEED_MAX, strength)
		dust.damping_min = 120.0
		dust.damping_max = 180.0
		dust.gravity = Vector2(0, 40)
		dust.scale_amount_min = 2.0
		dust.scale_amount_max = 4.0
		dust.color_ramp = _dust_ramp
		dust.finished.connect(dust.queue_free)
		add_child(dust)
		dust.emitting = true



## Leaves smoke along the flight: a puff every SMOKE_SPACING px the nozzle
## travels, so a fast frame leaves the same trail as slow ones. A restart
## after a fail clears the air.
func _update_smoke() -> void:
	var dead := _player.state == Player.State.DEAD
	if _was_dead and not dead:
		_smoke.clear()
	_was_dead = dead
	if _flame.visible:
		var texture := _flame.sprite_frames.get_frame_texture(_flame.animation, _flame.frame)
		var top := _flame.get_global_transform() * Vector2(texture.get_width() / 2.0, SMOKE_DOWN)
		_nozzle = top - _player.global_position
	if _player.state != Player.State.FLYING:
		_smoke_last = Vector2.INF
		return
	var at := _player.global_position + _nozzle
	if _smoke_last == Vector2.INF:
		_smoke_last = at
		_smoke.puff(at, _flame.visible)
		return
	var gap := _smoke_last.distance_to(at)
	while gap >= SMOKE_SPACING:
		_smoke_last = _smoke_last.move_toward(at, SMOKE_SPACING)
		gap -= SMOKE_SPACING
		_smoke.puff(_smoke_last, _flame.visible)


## The smoke trail, for the tests.
func smoke() -> SmokeTrail:
	return _smoke


## How strongly the thrust flame burns now: 0 when it is out, up to 1 in the
## fastest climb or the slam's blast down. For the thrust sound, so it
## follows the flame.
func thrust_strength() -> float:
	if _slam == Slam.BLAST:
		return 1.0
	if _burn_time < 0.0:
		return 0.0
	return clampf(-_player.velocity.y / FLAME_FULL_SPEED, THRUST_MIN_STRENGTH, 1.0)


## Burns the thrust flame while the worker climbs fast: sized by the climbing
## speed, placed under the nozzle of the current frame, out just before the
## apex (or on any landing, bounce or fail).
func _update_flame(delta: float) -> void:
	if _burn_time < 0.0:
		return
	_burn_time += delta
	var climb := -_player.velocity.y
	if _player.state != Player.State.FLYING \
			or (climb < FLAME_OUT_SPEED and _burn_time >= FLAME_MIN_TIME):
		_burn_time = -1.0
		_flame.visible = false
		_flame.stop()
		return
	var spots: Array = FLAME_SPOTS.get(_sprite.animation, [])
	_flame.visible = _sprite.frame < spots.size()
	if not _flame.visible:
		return
	_flame.position = _sprite.offset + spots[_sprite.frame]
	var size := &"small"
	if climb >= FLAME_BIG_SPEED:
		size = &"big"
	elif climb >= FLAME_MEDIUM_SPEED:
		size = &"medium"
	if _flame.animation != size or not _flame.is_playing():
		# Keep the flicker going across a size change.
		var frame := _flame.frame
		var progress := _flame.frame_progress
		_flame.play(size)
		_flame.set_frame_and_progress(frame, progress)

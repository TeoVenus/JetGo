class_name PlayerFx
extends Node2D
## Greybox game feel for the worker. Presentation only (see CLAUDE.md,
## Architecture): it listens to the player's signals and reads its public
## state, and never changes gameplay.
## - Crouch: the body squashes as the charge builds, deepest in the wait
##   between release and launch (the debounce), so the jump gets a wind-up
##   without delaying the input.
## - Launch: a stretch and a small dust puff.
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

var _squash := 0.0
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
	_player.launched.connect(_on_launched)
	_player.touched_down.connect(_on_touched_down)
	_player.failed.connect(_on_failed)


func _process(delta: float) -> void:
	var target := _resting_squash()
	_squash = lerpf(_squash, target, 1.0 - exp(-RECOVER_RATE * delta))
	if absf(_squash - target) < 0.01:
		_squash = target
	_player.visual_squash = _squash
	_update_flame(delta)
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
	var strength := clampf(speed / LAUNCH_STRETCH_SPEED, 0.0, 1.0)
	# A burst into the ground skids instead of lifting off: no stretch.
	if _player.state == Player.State.FLYING:
		_squash = -LAUNCH_STRETCH * strength
	_burn_time = 0.0
	_puff(LAUNCH_DUST + (1.0 - LAUNCH_DUST) * 0.5 * strength)


func _on_failed(kind: StringName) -> void:
	match kind:
		&"explode":
			_show_fail(_explosion, &"explode")
		&"wall":
			_zap.position = _zap_rest
			_zap_stick = ZAP_STICK_TIME
			_burn_wait = -1.0
			_zap_falling = false
			_zap_landed = false
			_show_fail(_zap, &"zap")
		&"fall":
			_falling_off = true
			_fall_velocity = _player.fail_velocity
			_fall_start = _sprite.position
			_fall_offset = Vector2.ZERO


## The fall fail: the sprite goes on with the worker's speed and the game's
## gravity, drawn on whole pixels.
func _fall_off_screen(delta: float) -> void:
	_fall_velocity.y += _tuning.gravity * delta
	_fall_offset += _fall_velocity * delta
	_sprite.position = _fall_start + _fall_offset.round()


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
## once he is falling).
func _on_zap_finished() -> void:
	if _zap.animation != &"zap" or _player.state != Player.State.DEAD:
		return
	_zap.play(&"burn")
	if not _zap_landed:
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
		if _burn_wait < 0.0 and not _zap_landed:
			_zap.play(&"fall")
	if _zap_falling:
		_fall_burning(delta)


## Moves him with the game's gravity until his feet come down on a platform
## top (he stays there, the zap playing out into the in-flames pose) or
## forever below the screen.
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
		if _zap.animation == &"fall":
			_zap.play(&"burn")
	else:
		_zap.position.y += step


func _on_touched_down(speed: float) -> void:
	var strength := clampf(speed / LANDING_SQUASH_SPEED, 0.0, 1.0)
	_squash = LANDING_SQUASH * strength
	_puff(strength)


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



## How strongly the thrust flame burns now: 0 when it is out, up to 1 in the
## fastest climb. For the thrust sound, so it follows the flame.
func thrust_strength() -> float:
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
	if _player.state != Player.State.FLYING 			or (climb < FLAME_OUT_SPEED and _burn_time >= FLAME_MIN_TIME):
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

extends Node2D
## Greybox game feel for the worker. Presentation only (see CLAUDE.md,
## Architecture): it listens to the player's signals and reads its public
## state, and never changes gameplay.
## - Crouch: the body squashes as the charge builds, deepest in the wait
##   between release and launch (the debounce), so the jump gets a wind-up
##   without delaying the input.
## - Launch: a stretch, a thrust flame and a small dust puff.
## - Flight: stretched by vertical speed, round at the top of the arc.
## - Landing: a squash and a dust puff, both sized by the landing speed.

## Crouch at full charge (0.1 = 10 % wider and 10 % shorter).
const CHARGE_SQUASH := 0.1
## Extra crouch reached at the end of the wait between release and launch.
const RELEASE_SQUASH := 0.12
## Stretch at the moment of launch, at a launch speed of LAUNCH_STRETCH_SPEED.
const LAUNCH_STRETCH := 0.3
const LAUNCH_STRETCH_SPEED := 300.0
## Most stretch in flight, reached at FLIGHT_STRETCH_SPEED vertical speed.
const FLIGHT_STRETCH := 0.18
const FLIGHT_STRETCH_SPEED := 300.0
## Squash on touchdown at LANDING_SQUASH_SPEED falling speed or more.
const LANDING_SQUASH := 0.35
const LANDING_SQUASH_SPEED := 300.0
## How fast the shape eases back toward its resting shape, per second.
const RECOVER_RATE := 14.0

## Seconds the thrust flame shows after a launch, shrinking away.
const FLAME_TIME := 0.18
## Flame length in pixels from the body's center at the moment of launch.
const FLAME_LENGTH := 16.0
const COLOR_FLAME_OUTER := Color("f77622")
const COLOR_FLAME_INNER := Color("fee761")

## Dust particles per side for the smallest and the hardest puff.
const DUST_MIN := 3
const DUST_MAX := 8
const DUST_LIFETIME := 0.45
## Size of the launch puff for the weakest launch (0 to 1, as a landing
## strength). The ground takes the push, so even a nudge kicks up some dust.
const LAUNCH_DUST := 0.3
## Outward speed of the dust for the smallest and the hardest puff.
const DUST_SPEED_MIN := 30.0
const DUST_SPEED_MAX := 70.0
const COLOR_DUST := Color("c0cbdc")
const COLOR_DUST_FADE := Color("8b9bb4", 0.0)

var _squash := 0.0
var _flame_left := 0.0
## Direction the flame points (opposite the launch).
var _flame_dir := Vector2.DOWN
var _dust_ramp := Gradient.new()

@onready var _player: Player = get_parent()
@onready var _tuning := Tuning.current()


func _ready() -> void:
	# Drawn behind the body, so the flame comes out from behind the jetpack.
	show_behind_parent = true
	_dust_ramp.set_color(0, COLOR_DUST)
	_dust_ramp.set_color(1, COLOR_DUST_FADE)
	_player.launched.connect(_on_launched)
	_player.touched_down.connect(_on_touched_down)


func _process(delta: float) -> void:
	var target := _resting_squash()
	_squash = lerpf(_squash, target, 1.0 - exp(-RECOVER_RATE * delta))
	if absf(_squash - target) < 0.01:
		_squash = target
	_player.visual_squash = _squash
	if _flame_left > 0.0:
		_flame_left = maxf(_flame_left - delta, 0.0)
		queue_redraw()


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
	_flame_dir = -_player.launch_direction()
	_flame_left = FLAME_TIME
	queue_redraw()
	_puff(LAUNCH_DUST + (1.0 - LAUNCH_DUST) * 0.5 * strength)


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
		# From the body's edges, so it is not hidden behind the worker.
		dust.global_position = feet + Vector2(side * (Player.SIZE.x / 2 - 1), -1)
		dust.one_shot = true
		dust.explosiveness = 1.0
		dust.amount = roundi(lerpf(DUST_MIN, DUST_MAX, strength))
		dust.lifetime = DUST_LIFETIME
		dust.lifetime_randomness = 0.4
		dust.direction = Vector2(side, -0.5)
		dust.spread = 25.0
		dust.initial_velocity_min = lerpf(DUST_SPEED_MIN, DUST_SPEED_MAX, strength) * 0.5
		dust.initial_velocity_max = lerpf(DUST_SPEED_MIN, DUST_SPEED_MAX, strength)
		dust.damping_min = 60.0
		dust.damping_max = 90.0
		dust.gravity = Vector2(0, 20)
		dust.scale_amount_min = 1.0
		dust.scale_amount_max = 2.0
		dust.color_ramp = _dust_ramp
		dust.finished.connect(dust.queue_free)
		add_child(dust)
		dust.emitting = true


func _draw() -> void:
	if _flame_left <= 0.0:
		return
	# Greybox thrust flame from the jetpack, shrinking as it dies out.
	var length := FLAME_LENGTH * _flame_left / FLAME_TIME
	var tip := (_flame_dir * length).round()
	draw_line(Vector2.ZERO, tip, COLOR_FLAME_OUTER, 3.0)
	draw_line(Vector2.ZERO, (tip * 0.6).round(), COLOR_FLAME_INNER, 1.0)

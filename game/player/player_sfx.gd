class_name PlayerSfx
extends Node
## The worker's own sounds: the charge loop, the launch, the landing and the
## fails. Presentation only (see CLAUDE.md, Architecture): it listens to the
## player's signals and reads its public state, and never changes gameplay.
## Random variant and pitch picks are presentation, so they never touch the
## flight. The charge, launch and landing play constantly, so they are mixed
## quietly as a second layer (see docs/AUDIO.md): each sound's level on the
## tuning's sound board (Audio) is the loudest it gets, read as it plays. The bonk can play several times in one fall, so it is
## the quietest of all. Fails are the punchline and play louder.
## - Charge: a looping diesel sputter whose pitch (and so its putt rate) climbs
##   with the meter's power, like an engine revving. Stops at the launch or a
##   fail.
## - Launch: the same engine opening its throttle. One of three strengths
##   (a blip, a part rev, a full rev), picked by the power at the release and
##   pitched so its first putt carries on from the charge loop.
## - Thrust: a rocket roar under the launch for as long as the thrust flame
##   burns (PlayerFx.thrust_strength): loud and high at a strong launch, its
##   level and pitch dropping as the climb slows (a "wroooom"), fading out
##   with the flame just before the apex.
## - Land: one of the variants, never the same twice in a row, with a little
##   random pitch, louder the harder the touchdown.
## - Bonk: a dry tok off a platform's side or underside, one of the variants
##   like the landing, quieter for softer hits.
## - Fall: the engine's last putt, a slide-whistle drop and a distant clank.
## - Explode: a big cartoon boom, the tank ringing, scrap tinks and the hard
##   hat's tok as it lands on the boots, timed to the explosion animation, so
##   it plays at its own pitch (no random jitter).
## - Wall: the electric jolt (a crack, a mains buzz surging with the
##   convulsions, sparks, then the fire catching) and, over it, the worker's
##   strained "nnnghhh... AHHh". Timed to the zap animation like the
##   explosion, so no jitter either.
## - Teeter: a comic wobble of the loose tank and a scuff of the boots when
##   he stops near an edge; a charge cuts it short.
## - Slam: a heavy thud into the deck and a gritty skid as he shoots off;
##   then the thrust roar follows the flame and the fall's plunge (or the
##   wall's zap) plays as he goes over the edge (or into the fence).

## Charge loop pitch at empty and at full power.
const CHARGE_PITCH_EMPTY := 0.85
const CHARGE_PITCH_FULL := 1.45
## Power below which the launch is the small blip, and below which it is the
## medium rev (above: the full rev). Set where the charge pitch sits halfway
## (in pitch ratio) between two launch sounds' base pitches, so the pitch shift
## that carries a launch on from the charge stays small.
const LAUNCH_SMALL_BELOW := 0.45
const LAUNCH_MEDIUM_BELOW := 0.875
## The charge loop pitch each launch sound starts at, as rendered: its first
## putt is a D2, F#2 or A2 where the charge loop's putt is a D2.
const LAUNCH_SMALL_BASE_PITCH := 1.0
const LAUNCH_MEDIUM_BASE_PITCH := 1.26
const LAUNCH_FULL_BASE_PITCH := 1.5
## How much quieter (dB) the weakest launch is than the strongest.
const LAUNCH_SOFT_DB := 6.0
## Thrust roar pitch at no and at full thrust strength.
const THRUST_PITCH_LOW := 0.7
const THRUST_PITCH_HIGH := 1.2
## How much quieter (dB) the roar is at no thrust than at full.
const THRUST_SOFT_DB := 12.0
## Seconds the roar takes to swell in at the launch and to die away after
## the flame goes out.
const THRUST_FADE_IN := 0.06
const THRUST_FADE_OUT := 0.15
## Falling speed (px/s) that counts as a full-strength landing for the sound.
const LAND_FULL_SPEED := 300.0
const LAND_SOFT_DB := 10.0
## Speed into the surface (px/s) that counts as a full-strength bonk.
const BONK_FULL_SPEED := 250.0
const BONK_SOFT_DB := 10.0
## Random pitch spread of the launch, landing, bonk and fails, as a ratio either way.
const PITCH_JITTER := 0.04

@export var launch_small: AudioStream
@export var launch_medium: AudioStream
@export var launch_full: AudioStream
@export var land_sounds: Array[AudioStream] = []
@export var bonk_sounds: Array[AudioStream] = []
@export var fall_sounds: Array[AudioStream] = []

var _last_land := -1
var _last_bonk := -1
var _last_fall := -1
## The meter's power on the last charging frame: the player has already
## emptied the charge when it reports the launch.
var _charge_power := 0.0
## Thrust roar: its fade (0 silent to 1 full) and the thrust strength it
## last followed, held while it fades out.
var _thrust_fade := 0.0
var _thrust_strength := 0.0

@onready var _player: Player = get_parent()
@onready var _fx: PlayerFx = $"../Fx"
@onready var _charge: AudioStreamPlayer = $Charge
@onready var _launch: AudioStreamPlayer = $Launch
@onready var _land: AudioStreamPlayer = $Land
@onready var _bonk: AudioStreamPlayer = $Bonk
@onready var _fail: AudioStreamPlayer = $Fail
@onready var _thrust: AudioStreamPlayer = $Thrust
@onready var _explode: AudioStreamPlayer = $Explode
@onready var _wall_zap: AudioStreamPlayer = $WallZap
@onready var _wall_voice: AudioStreamPlayer = $WallVoice
@onready var _teeter: AudioStreamPlayer = $Teeter
@onready var _slam: AudioStreamPlayer = $Slam
var _tuning := Tuning.current()


func _ready() -> void:
	_player.charge_started.connect(_on_charge_started)
	_player.launched.connect(_on_launched.unbind(1))
	_player.touched_down.connect(_on_touched_down)
	_player.bounced.connect(_on_bounced)
	_player.failed.connect(_on_failed)
	_player.teetered.connect(_on_teetered)
	_fx.slam_dropped.connect(_play_fall)
	_fx.slam_zapped.connect(_play_wall)


func _process(delta: float) -> void:
	_update_thrust(delta)
	_update_charge()


## Follows the thrust flame with the roar: plays while it burns, its level
## and pitch set by the thrust strength, and fades out once it is out.
func _update_thrust(delta: float) -> void:
	var strength := _fx.thrust_strength()
	if strength > 0.0:
		if not _thrust.playing:
			# From a random spot in the loop, so no two flights roar alike.
			_thrust_fade = 0.0
			_thrust.play(randf() * _thrust.stream.get_length())
		_thrust_fade = minf(_thrust_fade + delta / THRUST_FADE_IN, 1.0)
		_thrust_strength = strength
	elif _thrust.playing:
		_thrust_fade -= delta / THRUST_FADE_OUT
		if _thrust_fade <= 0.0:
			_thrust.stop()
			return
	else:
		return
	_thrust.pitch_scale = lerpf(THRUST_PITCH_LOW, THRUST_PITCH_HIGH, _thrust_strength)
	_thrust.volume_db = _tuning.thrust_volume - THRUST_SOFT_DB * (1.0 - _thrust_strength) \
			+ linear_to_db(_thrust_fade)


func _update_charge() -> void:
	if not _charge.playing:
		return
	if _player.state != Player.State.CHARGING:
		# A fail, a restart or a level clear ended the charge without a launch.
		_charge.stop()
		return
	_charge_power = _player.power_ratio()
	_charge.volume_db = _tuning.charge_volume
	_charge.pitch_scale = _charge_pitch(_charge_power)


func _charge_pitch(power: float) -> float:
	return lerpf(CHARGE_PITCH_EMPTY, CHARGE_PITCH_FULL, power)


func _on_charge_started() -> void:
	_charge_power = 0.0
	_teeter.stop()  # the charge cuts the teeter short
	_charge.pitch_scale = CHARGE_PITCH_EMPTY
	_charge.volume_db = _tuning.charge_volume
	_charge.play()


func _on_launched() -> void:
	_charge.stop()
	var base_pitch := LAUNCH_FULL_BASE_PITCH
	_launch.stream = launch_full
	if _charge_power < LAUNCH_SMALL_BELOW:
		base_pitch = LAUNCH_SMALL_BASE_PITCH
		_launch.stream = launch_small
	elif _charge_power < LAUNCH_MEDIUM_BELOW:
		base_pitch = LAUNCH_MEDIUM_BASE_PITCH
		_launch.stream = launch_medium
	_launch.volume_db = _tuning.launch_volume - LAUNCH_SOFT_DB * (1.0 - _charge_power)
	_launch.pitch_scale = _charge_pitch(_charge_power) / base_pitch * _jitter()
	_launch.play()


func _on_touched_down(speed: float) -> void:
	if land_sounds.is_empty():
		return
	var strength := clampf(speed / LAND_FULL_SPEED, 0.0, 1.0)
	_last_land = _next_variant(land_sounds.size(), _last_land)
	_land.stream = land_sounds[_last_land]
	_land.volume_db = _tuning.land_volume - LAND_SOFT_DB * (1.0 - strength)
	_land.pitch_scale = _jitter()
	_land.play()


func _on_bounced(_platform: Node, speed: float) -> void:
	if bonk_sounds.is_empty():
		return
	var strength := clampf(speed / BONK_FULL_SPEED, 0.0, 1.0)
	_last_bonk = _next_variant(bonk_sounds.size(), _last_bonk)
	_bonk.stream = bonk_sounds[_last_bonk]
	_bonk.volume_db = _tuning.bonk_volume - BONK_SOFT_DB * (1.0 - strength)
	_bonk.pitch_scale = _jitter()
	_bonk.play()


func _on_failed(kind: StringName) -> void:
	if kind == &"explode":
		_explode.volume_db = _tuning.explode_volume
		_explode.play()
		return
	if kind == &"wall":
		_play_wall()
		return
	if kind in [&"slam", &"slam_fence"]:
		# The thud and skid; the fall's plunge and the thrust roar (it
		# follows the flame) come as he is blasted off the edge, or the
		# wall's zap as he slides into a fence.
		_slam.volume_db = _tuning.slam_volume
		_slam.play()
		return
	if kind == &"fall":
		_play_fall()


func _on_teetered() -> void:
	_teeter.volume_db = _tuning.teeter_volume
	_teeter.pitch_scale = _jitter()
	_teeter.play()


func _play_wall() -> void:
	_wall_zap.volume_db = _tuning.wall_zap_volume
	_wall_voice.volume_db = _tuning.wall_voice_volume
	_wall_zap.play()
	_wall_voice.play()


func _play_fall() -> void:
	if fall_sounds.is_empty():
		return
	_last_fall = _next_variant(fall_sounds.size(), _last_fall)
	_fail.stream = fall_sounds[_last_fall]
	_fail.pitch_scale = _jitter()
	_fail.volume_db = _tuning.fall_volume
	_fail.play()


## A random variant index out of `count`, other than `last` (-1 for none).
static func _next_variant(count: int, last: int) -> int:
	if last < 0 or count == 1:
		return randi_range(0, count - 1)
	# Pick among the others: skip over the last one.
	var pick := randi_range(0, count - 2)
	return pick + 1 if pick >= last else pick


func _jitter() -> float:
	return randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER)

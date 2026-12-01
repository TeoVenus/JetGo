extends Node
## The worker's own sounds: the charge loop, the launch and the landing.
## Presentation only (see CLAUDE.md, Architecture): it listens to the player's
## signals and reads its public state, and never changes gameplay. Random
## variant and pitch picks are presentation, so they never touch the flight.
## These play constantly, so they are mixed quietly as a second layer (see
## docs/AUDIO.md): each player's volume_db sets the loudest it gets.
## - Charge: a looping sputter whose pitch (and so its putt rate) climbs with
##   the meter's power, like an engine revving. Stops at the launch or a fail.
## - Launch: louder and a touch lower the stronger the launch.
## - Land: one of the variants, never the same twice in a row, with a little
##   random pitch, louder the harder the touchdown.

## Charge loop pitch at empty and at full power.
const CHARGE_PITCH_EMPTY := 0.85
const CHARGE_PITCH_FULL := 1.45
## Launch speed (px/s) that counts as a full-strength launch for the sound.
const LAUNCH_FULL_SPEED := 300.0
## How much quieter (dB) the weakest launch is than the strongest, and its
## pitch relative to the strongest.
const LAUNCH_SOFT_DB := 8.0
const LAUNCH_SOFT_PITCH := 1.12
## Falling speed (px/s) that counts as a full-strength landing for the sound.
const LAND_FULL_SPEED := 300.0
const LAND_SOFT_DB := 10.0
## Random pitch spread of the launch and landing, as a ratio either way.
const PITCH_JITTER := 0.04

@export var land_sounds: Array[AudioStream] = []

var _last_land := -1

@onready var _player: Player = get_parent()
@onready var _charge: AudioStreamPlayer = $Charge
@onready var _launch: AudioStreamPlayer = $Launch
@onready var _land: AudioStreamPlayer = $Land
@onready var _launch_db := _launch.volume_db
@onready var _land_db := _land.volume_db


func _ready() -> void:
	_player.charge_started.connect(_on_charge_started)
	_player.launched.connect(_on_launched)
	_player.touched_down.connect(_on_touched_down)


func _process(_delta: float) -> void:
	if not _charge.playing:
		return
	if _player.state != Player.State.CHARGING:
		# A fail, a restart or a level clear ended the charge without a launch.
		_charge.stop()
		return
	_charge.pitch_scale = lerpf(CHARGE_PITCH_EMPTY, CHARGE_PITCH_FULL, _player.power_ratio())


func _on_charge_started() -> void:
	_charge.pitch_scale = CHARGE_PITCH_EMPTY
	_charge.play()


func _on_launched(speed: float) -> void:
	_charge.stop()
	var strength := clampf(speed / LAUNCH_FULL_SPEED, 0.0, 1.0)
	_launch.volume_db = _launch_db - LAUNCH_SOFT_DB * (1.0 - strength)
	_launch.pitch_scale = lerpf(LAUNCH_SOFT_PITCH, 1.0, strength) * _jitter()
	_launch.play()


func _on_touched_down(speed: float) -> void:
	if land_sounds.is_empty():
		return
	var strength := clampf(speed / LAND_FULL_SPEED, 0.0, 1.0)
	_land.stream = land_sounds[_next_land_variant()]
	_land.volume_db = _land_db - LAND_SOFT_DB * (1.0 - strength)
	_land.pitch_scale = _jitter()
	_land.play()


## A random land variant other than the last one played.
func _next_land_variant() -> int:
	var pick: int
	if _last_land < 0 or land_sounds.size() == 1:
		pick = randi_range(0, land_sounds.size() - 1)
	else:
		# Pick among the others: skip over the last one.
		pick = randi_range(0, land_sounds.size() - 2)
		if pick >= _last_land:
			pick += 1
	_last_land = pick
	return pick


func _jitter() -> float:
	return randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER)

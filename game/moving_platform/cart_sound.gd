class_name CartSound
extends Node
## A rail cart's sounds (docs/AUDIO.md, Rail cart), a child of its
## MovingPlatform. Presentation only: it reads the cart's way and never moves
## it.
## - Roll: a drive motor's whir and the wheels clicking over the rail
##   joints while the cart slides, fading in as it sets off and out as it
##   stops, a little higher for a faster cart.
## - Stop: a latch clack and the motor spinning down each time it reaches an
##   end of its rail (the moment it waits, or turns back when it never waits),
##   one of three close variants, never the same twice in a row.
## Both are machinery: louder the closer the worker is (MachinerySound),
## levels on the sound board (tuning, Audio), silent until the first input
## (AudioGate).

## The cart reached an end of its rail and clunked.
signal clunked

const ROLL: AudioStream = preload("res://moving_platform/sounds/cart_roll.wav")
const STOPS: Array[AudioStream] = [
	preload("res://moving_platform/sounds/cart_stop_1.wav"),
	preload("res://moving_platform/sounds/cart_stop_2.wav"),
	preload("res://moving_platform/sounds/cart_stop_3.wav"),
]
## Seconds the rumble takes to fade in as the cart sets off and out as it
## stops.
const FADE_IN := 0.08
const FADE_OUT := 0.12
## The cart speed (px/s) the rumble plays at its own pitch, and the pitch
## range for slower and faster carts.
const BASE_SPEED := 40.0
const PITCH_MIN := 0.85
const PITCH_MAX := 1.3

var _tuning := Tuning.current()
var _cart: MovingPlatform
var _roll: AudioStreamPlayer
var _stop: AudioStreamPlayer
var _player: Player
## The rumble's fade, 0 (silent) to 1.
var _fade := 0.0
var _leg := MovingPlatform.Leg.HOME
## The stop variant played last (-1 for none yet).
var _last_stop := -1


func _ready() -> void:
	_cart = get_parent() as MovingPlatform
	_roll = _add_player(&"Roll", ROLL)
	_stop = _add_player(&"Stop", STOPS[0])
	_roll.pitch_scale = clampf(_cart.speed / BASE_SPEED, PITCH_MIN, PITCH_MAX)
	_leg = _cart.leg()


## The rumble's player.
func rumble_player() -> AudioStreamPlayer:
	return _roll


## The clunk's player.
func clunk_player() -> AudioStreamPlayer:
	return _stop


## How far the worker's middle is from the cart; INF without a worker.
func worker_distance() -> float:
	if _player == null:
		_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
		if _player == null:
			return INF
	return MachinerySound.distance_to_rect(_player.global_position,
			Rect2(_cart.global_position, _cart.size))


# The cart moves first (its physics priority), so this reads where it is now.
func _physics_process(delta: float) -> void:
	var leg := _cart.leg()
	var left_rolling := leg != _leg and MovingPlatform.rolls_on(_leg)
	_leg = leg
	if not AudioGate.is_open:
		return
	var distance := worker_distance()
	if left_rolling:
		_last_stop = SoundVariants.next(STOPS.size(), _last_stop)
		var stop_level := MachinerySound.volume_db(distance, _tuning.cart_stop_volume)
		# Every cart of the section runs at once: one too far to be heard is
		# not started (on the web each start is a new browser audio node).
		if stop_level > MachinerySound.SILENT_DB:
			_stop.stream = STOPS[_last_stop]
			_stop.volume_db = stop_level
			_stop.play()
		clunked.emit()
	var rolling := MovingPlatform.rolls_on(leg)
	_fade = move_toward(_fade, 1.0 if rolling else 0.0,
			delta / (FADE_IN if rolling else FADE_OUT))
	var level := MachinerySound.volume_db(distance, _tuning.cart_roll_volume)
	if _fade <= 0.0 or level <= MachinerySound.SILENT_DB:
		if _roll.playing:
			_roll.stop()
		return
	if not _roll.playing:
		# From the loop's beginning: on the web a loop started partway restarts
		# from that point every time, playing only its tail (Godot's web
		# samples).
		_roll.play()
	_roll.volume_db = level + linear_to_db(_fade)


func _add_player(player_name: StringName, stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.bus = &"SFX"
	player.stream = stream
	add_child(player)
	return player

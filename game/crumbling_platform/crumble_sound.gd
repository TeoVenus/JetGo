class_name CrumbleSound
extends Node
## A crumbling platform's crack (docs/AUDIO.md, Crumbling platform), a child
## of its CrumblingPlatform: a gritty crack as the worker lands on it and its
## countdown starts, one of three close variants, never the same twice in a
## row. A cue, not machinery: the worker stands on it, so it plays at its
## level on the sound board (tuning, Audio). Silent until the first input
## (AudioGate). Presentation only: it never changes the platform.

const CRACKS: Array[AudioStream] = [
	preload("res://crumbling_platform/sounds/crack_1.wav"),
	preload("res://crumbling_platform/sounds/crack_2.wav"),
	preload("res://crumbling_platform/sounds/crack_3.wav"),
]

var _crack: AudioStreamPlayer
## The crack variant played last (-1 for none yet).
var _last_crack := -1


func _ready() -> void:
	_crack = AudioStreamPlayer.new()
	_crack.name = &"Crack"
	_crack.bus = &"SFX"
	_crack.stream = CRACKS[0]
	add_child(_crack)
	(get_parent() as CrumblingPlatform).cracked.connect(_on_cracked)


## The crack's player.
func crack_player() -> AudioStreamPlayer:
	return _crack


func _on_cracked() -> void:
	if not AudioGate.is_open:
		return
	_last_crack = SoundVariants.next(CRACKS.size(), _last_crack)
	_crack.stream = CRACKS[_last_crack]
	_crack.volume_db = Tuning.current().crumble_crack_volume
	_crack.play()

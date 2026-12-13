class_name CrumbleSound
extends Node
## A crumbling platform's break (docs/AUDIO.md, Crumbling platform), a child
## of its CrumblingPlatform: a heavy crunch and the rubble falling away below
## the moment it breaks, with or without the worker on it, one of three close
## variants, never the same twice in a row. A cue, not machinery: it plays at
## its level on the sound board (tuning, Audio) wherever the worker is. Silent
## until the first input (AudioGate). Presentation only: it never changes the
## platform.

const BREAKS: Array[AudioStream] = [
	preload("res://crumbling_platform/sounds/break_1.wav"),
	preload("res://crumbling_platform/sounds/break_2.wav"),
	preload("res://crumbling_platform/sounds/break_3.wav"),
]

var _break: AudioStreamPlayer
## The break variant played last (-1 for none yet).
var _last_break := -1


func _ready() -> void:
	_break = AudioStreamPlayer.new()
	_break.name = &"Break"
	_break.bus = &"SFX"
	_break.stream = BREAKS[0]
	add_child(_break)
	(get_parent() as CrumblingPlatform).broke.connect(_on_broke)


## The break's player.
func break_player() -> AudioStreamPlayer:
	return _break


func _on_broke() -> void:
	if not AudioGate.is_open:
		return
	_last_break = SoundVariants.next(BREAKS.size(), _last_break)
	_break.stream = BREAKS[_last_break]
	_break.volume_db = Tuning.current().crumble_break_volume
	_break.play()

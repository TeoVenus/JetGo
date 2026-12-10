class_name GameSfx
extends Node
## The sounds of the climb's moments (docs/AUDIO.md), a child of the rules
## node (main.gd). Presentation only (see CLAUDE.md, Architecture): it
## listens to the rules node's signals and never decides anything.
## - Checkpoint: a relay clack and the lamp's rising hum as a checkpoint
##   post lights up.
## - Level complete: the diesel revs and a shift whistle ("clocking out")
##   on landing on the section's top.

const CHECKPOINT: AudioStream = preload("res://platform/sounds/checkpoint.wav")
const LEVEL_COMPLETE: AudioStream = preload("res://shared/audio/sounds/level_complete.wav")

var _tuning := Tuning.current()
var _checkpoint: AudioStreamPlayer
var _level_complete: AudioStreamPlayer


func _ready() -> void:
	_checkpoint = _add_player(&"Checkpoint", CHECKPOINT)
	_level_complete = _add_player(&"LevelComplete", LEVEL_COMPLETE)
	var main := get_parent()
	main.checkpoint_reached.connect(_on_checkpoint_reached)
	main.section_completed.connect(_on_section_completed)


## The checkpoint's player.
func checkpoint_player() -> AudioStreamPlayer:
	return _checkpoint


## The level complete jingle's player.
func level_complete_player() -> AudioStreamPlayer:
	return _level_complete


func _on_checkpoint_reached() -> void:
	_checkpoint.volume_db = _tuning.checkpoint_volume
	_checkpoint.play()


func _on_section_completed() -> void:
	_level_complete.volume_db = _tuning.level_complete_volume
	_level_complete.play()


func _add_player(player_name: StringName, stream: AudioStream) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.name = player_name
	audio.bus = &"SFX"
	audio.stream = stream
	add_child(audio)
	return audio

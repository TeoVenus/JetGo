class_name GameSfx
extends Node
## The sounds of the climb's moments (docs/AUDIO.md), a child of the rules
## node (main.gd). Presentation only (see CLAUDE.md, Architecture): it
## listens to the rules node's signals and never decides anything.
## - Checkpoint: a relay clack and the lamp's rising hum as a checkpoint
##   post lights up.
## - Level complete: the diesel revs and a shift whistle ("clocking out")
##   on landing on the section's top.
## - Section title: the sting under the title card, a step higher for each
##   section going up, through chords of the score's key (docs/AUDIO.md,
##   Music). Like the card it comes with every arrival,
##   but only once audio is allowed (AudioGate): the first section's card at
##   the game's start shows before any input, so it has no sting.

const CHECKPOINT: AudioStream = preload("res://platform/sounds/checkpoint.wav")
const LEVEL_COMPLETE: AudioStream = preload("res://shared/audio/sounds/level_complete.wav")
const SECTION_TITLE: AudioStream = preload("res://ui/section_title/sounds/section_title.wav")
## How much higher the section sting plays in each section, bottom first
## (semitones): its D♭ major chord becomes E♭, F and G♭, all in the score's
## key, B♭ minor. Sections past the list keep its last step.
const SECTION_TITLE_SEMITONES: Array[float] = [0.0, 2.0, 4.0, 5.0]

var _tuning := Tuning.current()
var _checkpoint: AudioStreamPlayer
var _level_complete: AudioStreamPlayer
var _section_title: AudioStreamPlayer


func _ready() -> void:
	_checkpoint = _add_player(&"Checkpoint", CHECKPOINT)
	_level_complete = _add_player(&"LevelComplete", LEVEL_COMPLETE)
	_section_title = _add_player(&"SectionTitle", SECTION_TITLE)
	var main := get_parent()
	main.checkpoint_reached.connect(_on_checkpoint_reached)
	main.section_completed.connect(_on_section_completed)
	main.section_entered.connect(_on_section_entered)


## The checkpoint's player.
func checkpoint_player() -> AudioStreamPlayer:
	return _checkpoint


## The level complete jingle's player.
func level_complete_player() -> AudioStreamPlayer:
	return _level_complete


## The section sting's player.
func section_title_player() -> AudioStreamPlayer:
	return _section_title


func _on_checkpoint_reached() -> void:
	_checkpoint.volume_db = _tuning.checkpoint_volume
	_checkpoint.play()


func _on_section_completed() -> void:
	_level_complete.volume_db = _tuning.level_complete_volume
	_level_complete.play()


func _on_section_entered(index: int) -> void:
	if not AudioGate.is_open:
		return
	_section_title.volume_db = _tuning.section_title_volume
	var step := SECTION_TITLE_SEMITONES[mini(index, SECTION_TITLE_SEMITONES.size() - 1)]
	_section_title.pitch_scale = pow(2.0, step / 12.0)
	_section_title.play()


func _add_player(player_name: StringName, stream: AudioStream) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.name = player_name
	audio.bus = &"SFX"
	audio.stream = stream
	add_child(audio)
	return audio

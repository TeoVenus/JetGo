class_name GameMusic
extends Node
## The music of the climb (docs/AUDIO.md, Music), a child of the rules node
## (main.gd). Presentation only: it listens to the rules node's signals and
## never decides anything. Two layers, both under the ambience:
## - The bed: each section's slow, quiet loop (Section.music) for its whole
##   climb. Moving to another section crossfades to its bed; the same bed
##   carries on. Beds of the same length are layers of one song (cut from
##   the same stems, see art_source/audio/music/make_loop.py): the next one
##   starts where the last one is, so the song keeps its place and only
##   gains or loses a layer. A fail never touches the bed: retries keep the
##   music going. It comes and goes, so it never wears out: after its play
##   time it fades slowly out, keeps its place in the song while silent for
##   its rest time, then fades back in; a new section always brings it back.
## - Phrases: short pieces of the title theme's melody (`phrases`), heard
##   rarely: a moment after a checkpoint lights, after a section's title card,
##   or when none has played for a while (a random gap from the tuning). Never
##   the same one twice in a row, never two at once, never sooner than the
##   tuning's shortest gap after the last.
## When the climb ends (the ending) and back on the title everything fades out. Nothing plays before the first
## input (AudioGate).

## How long after a checkpoint lights a phrase comes (its clack and hum first).
const CHECKPOINT_PHRASE_DELAY := 1.5
## How long after a section starts a phrase comes (its title card first).
const SECTION_PHRASE_DELAY := 4.0
## The quietest a fade goes before it stops its player (linear).
const SILENT := 0.001

## Pieces of the title theme's melody, a few seconds each.
@export var phrases: Array[AudioStream] = []

var _tuning := Tuning.current()
## The two bed players a crossfade moves between, and the one wanted.
var _beds: Array[AudioStreamPlayer] = []
## Each bed's fade, 0 silent to 1 full.
var _bed_levels: Array[float] = [0.0, 0.0]
var _current := 0
## The bed the climb wants now: null for silence (on the title, or a section
## without one).
var _wanted_bed: AudioStream
## Whether the bed is heard now or resting, seconds until that turns, and
## whether it has rested since the section began (its fades are then slow).
var _bed_on := true
var _bed_turns_in := 0.0
var _bed_rested := false
var _phrase: AudioStreamPlayer
var _phrase_level := 0.0
var _last_phrase := -1
## Seconds until the next phrase, and since the last one.
var _phrase_in := 0.0
var _since_phrase := INF
var _playing := false


func _ready() -> void:
	for i in 2:
		_beds.append(_add_player("Bed%d" % (i + 1)))
	_phrase = _add_player("Phrase")
	var main := get_parent()
	main.section_entered.connect(_on_section_entered)
	main.checkpoint_reached.connect(_on_checkpoint_reached)
	main.play_stopped.connect(_on_play_stopped)
	# The climb is over: the ending brings its own music after a silence.
	main.climb_finished.connect(_on_play_stopped)
	AudioGate.opened.connect(_apply)
	_phrase_in = _random_gap()


## The bed player playing (or fading in) now.
func bed_player() -> AudioStreamPlayer:
	return _beds[_current]


## The bed player not wanted now (fading out, or idle).
func other_bed_player() -> AudioStreamPlayer:
	return _beds[1 - _current]


## Whether the bed is resting (silent, keeping its place in the song).
func bed_resting() -> bool:
	return not _bed_on


## The phrases' player.
func phrase_player() -> AudioStreamPlayer:
	return _phrase


## Seconds until the next phrase.
func phrase_in() -> float:
	return _phrase_in


func _physics_process(delta: float) -> void:
	if _playing and AudioGate.is_open and _tuning.music_bed_rest_time > 0.0:
		_bed_turns_in -= delta
		if _bed_turns_in <= 0.0:
			_bed_on = not _bed_on
			_bed_rested = true
			_bed_turns_in = _tuning.music_bed_play_time if _bed_on else _tuning.music_bed_rest_time
	var step := delta / maxf(_tuning.music_fade_time, 0.01)
	for i in _beds.size():
		var bed := _beds[i]
		if not bed.playing:
			continue
		var wanted := i == _current and _wanted_bed != null and bed.stream == _wanted_bed
		var bed_step := step
		if wanted and _bed_rested:
			bed_step = delta / maxf(_tuning.music_bed_rest_fade_time, 0.01)
		_bed_levels[i] = move_toward(_bed_levels[i], 1.0 if wanted and _bed_on else 0.0, bed_step)
		if _bed_levels[i] <= SILENT and not wanted:
			_bed_levels[i] = 0.0
			bed.stop()
		else:
			bed.volume_db = _tuning.section_music_volume + linear_to_db(maxf(_bed_levels[i], SILENT))
	if _phrase.playing:
		_phrase_level = move_toward(_phrase_level, 1.0 if _playing else 0.0, step)
		if _phrase_level <= SILENT:
			_phrase_level = 0.0
			_phrase.stop()
		else:
			_phrase.volume_db = _tuning.music_phrase_volume + linear_to_db(_phrase_level)
	if not _playing or not AudioGate.is_open:
		return
	_since_phrase += delta
	_phrase_in -= delta
	if _phrase_in <= 0.0:
		_play_phrase()


func _on_section_entered(index: int) -> void:
	_playing = true
	var sections: Array = get_parent().sections
	_wanted_bed = (sections[index] as Section).music
	_bed_on = true
	_bed_rested = false
	_bed_turns_in = _tuning.music_bed_play_time
	_apply()
	_phrase_soon(SECTION_PHRASE_DELAY)


func _on_checkpoint_reached() -> void:
	_phrase_soon(CHECKPOINT_PHRASE_DELAY)


func _on_play_stopped() -> void:
	_playing = false
	_wanted_bed = null


## Starts the wanted bed if it is not on, rising from silence while the
## other one fades out: where the other one is if they are layers of one song
## (the same length), else from its start.
func _apply() -> void:
	if not AudioGate.is_open or _wanted_bed == null:
		return
	var bed := _beds[_current]
	if bed.playing and bed.stream == _wanted_bed:
		return
	var from := 0.0
	if bed.playing:
		if is_equal_approx(bed.stream.get_length(), _wanted_bed.get_length()):
			from = bed.get_playback_position()
		_current = 1 - _current
		bed = _beds[_current]
	bed.stream = _wanted_bed
	_bed_levels[_current] = 0.0
	bed.volume_db = _tuning.section_music_volume + linear_to_db(SILENT)
	bed.play(from)


## Brings the next phrase forward to `seconds` from now, if the last one was
## long enough ago by then.
func _phrase_soon(seconds: float) -> void:
	if _since_phrase + seconds >= _tuning.music_phrase_min_gap:
		_phrase_in = minf(_phrase_in, seconds)


func _play_phrase() -> void:
	_phrase_in = _random_gap()
	if phrases.is_empty():
		return
	var index := randi_range(0, phrases.size() - 1)
	if phrases.size() > 1 and index == _last_phrase:
		index = (index + 1 + randi_range(0, phrases.size() - 2)) % phrases.size()
	_last_phrase = index
	_since_phrase = 0.0
	_phrase.stream = phrases[index]
	_phrase_level = 1.0
	_phrase.volume_db = _tuning.music_phrase_volume
	_phrase.play()


func _random_gap() -> float:
	return randf_range(_tuning.music_phrase_min_gap, _tuning.music_phrase_max_gap)


func _add_player(player_name: String) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.name = player_name
	audio.bus = &"Music"
	add_child(audio)
	return audio

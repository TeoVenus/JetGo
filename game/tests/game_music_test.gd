extends GdUnitTestSuite
## The climb's music (docs/AUDIO.md, Music) on the real game: each section's
## bed under the whole climb, crossfading between sections, untouched by
## fails, resting now and then, gone on the title; and the title theme's phrases now and then,
## sooner after a checkpoint or a new section, never the same twice in a row.
## Nothing plays before the first input (AudioGate). Stand-in sounds play the
## beds and phrases.

const MAIN_SCENE := preload("res://main.tscn")
const BED_A: AudioStream = preload("res://fan/sounds/fan_weak.wav")
## Another song: a different length (beds of one length are layers of one song).
const BED_B: AudioStream = preload("res://elevator/sounds/elevator_motor.wav")
const PHRASE_A: AudioStream = preload("res://platform/sounds/checkpoint.wav")
const PHRASE_B: AudioStream = preload("res://shared/audio/sounds/level_complete.wav")

var _main: Node
var _player: Player
var _music: GameMusic
var _tuning := Tuning.current()
var _saved_gaps := Vector2.ZERO
var _saved_rest := Vector3.ZERO


func before_test() -> void:
	AudioGate.is_open = false
	_saved_gaps = Vector2(_tuning.music_phrase_min_gap, _tuning.music_phrase_max_gap)
	_saved_rest = Vector3(_tuning.music_bed_play_time, _tuning.music_bed_rest_time,
			_tuning.music_bed_rest_fade_time)


func after_test() -> void:
	AudioGate.is_open = false
	_tuning.music_phrase_min_gap = _saved_gaps.x
	_tuning.music_phrase_max_gap = _saved_gaps.y
	_tuning.music_bed_play_time = _saved_rest.x
	_tuning.music_bed_rest_time = _saved_rest.y
	_tuning.music_bed_rest_fade_time = _saved_rest.z


## Starts the game straight into the climb with beds `beds` (one per section
## from the first, null for none) and `phrases`.
func _start(beds: Array, phrases: Array[AudioStream] = []) -> void:
	_main = auto_free(MAIN_SCENE.instantiate())
	_main.menus = false
	var sections: Array[Section] = []
	for i in _main.sections.size():
		var section := (_main.sections[i] as Section).duplicate() as Section
		section.music = beds[i] if i < beds.size() else null
		sections.append(section)
	_main.sections = sections
	_music = _main.get_node("Music")
	_music.phrases = phrases
	add_child(_main)
	_player = _main.get_node("Player")
	await _ticks(2)


func test_the_bed_waits_for_the_first_input_then_fades_in_on_the_music_bus() -> void:
	await _start([BED_A])
	await _ticks(10)
	assert_bool(_music.bed_player().playing).is_false()
	# The first input opens the gate (AudioGate's own test: tests/fan_sound_test.gd).
	AudioGate.is_open = true
	AudioGate.opened.emit()
	assert_bool(_music.bed_player().playing).is_true()
	assert_object(_music.bed_player().stream).is_same(BED_A)
	assert_str(_music.bed_player().bus).is_equal("Music")
	await _ticks(_frames(_tuning.music_fade_time) + 5)
	assert_float(_music.bed_player().volume_db).is_equal_approx(_tuning.section_music_volume, 0.01)


func test_a_fail_never_touches_the_bed() -> void:
	AudioGate.is_open = true
	await _start([BED_A])
	var bed := _music.bed_player()
	await _ticks(30)
	# Audio plays on the real clock, not the game's (the suite runs with
	# --fixed-fps, faster than real time): let the bed get well under way,
	# so a restart from its start would show.
	OS.delay_msec(100)
	var was_at := bed.get_playback_position()
	_player.failed.emit(&"fall")
	await _ticks(_frames(_tuning.restart_delay) + 30)
	assert_object(_music.bed_player()).is_same(bed)
	assert_bool(bed.playing).is_true()
	assert_float(bed.get_playback_position()).is_greater_equal(was_at)


func test_another_section_crossfades_to_its_bed() -> void:
	AudioGate.is_open = true
	await _start([BED_A, BED_B])
	var old := _music.bed_player()
	await _ticks(_frames(_tuning.music_fade_time) + 5)
	_main.enter_section(1)
	await _ticks(roundi(_frames(_tuning.music_fade_time) / 2.0))
	assert_object(_music.bed_player().stream).is_same(BED_B)
	assert_object(_music.other_bed_player()).is_same(old)
	assert_bool(old.playing).is_true()
	assert_float(old.volume_db).is_less(_tuning.section_music_volume)
	await _ticks(_frames(_tuning.music_fade_time))
	assert_bool(old.playing).is_false()
	assert_float(_music.bed_player().volume_db).is_equal_approx(_tuning.section_music_volume, 0.01)


func test_the_bed_rests_now_and_then_and_a_new_section_brings_it_back() -> void:
	_tuning.music_bed_play_time = 3.0
	_tuning.music_bed_rest_time = 2.0
	_tuning.music_bed_rest_fade_time = 0.5
	AudioGate.is_open = true
	await _start([BED_A, BED_A])
	var bed := _music.bed_player()
	await _ticks(_frames(_tuning.music_fade_time) + 5)
	assert_float(bed.volume_db).is_equal_approx(_tuning.section_music_volume, 0.01)
	# Its play time over, it fades out but keeps its place in the song.
	await _ticks(_frames(3.0 - _tuning.music_fade_time + 0.5) + 5)
	assert_bool(bed.playing).is_true()
	assert_float(bed.volume_db).is_less_equal(_tuning.section_music_volume - 50.0)
	# Its rest over, it fades back in.
	await _ticks(_frames(2.0 + 0.5) + 5)
	assert_object(_music.bed_player()).is_same(bed)
	assert_float(bed.volume_db).is_equal_approx(_tuning.section_music_volume, 0.01)
	# Resting again, a new section brings it straight back.
	await _ticks(_frames(3.0 + 0.5) + 5)
	assert_float(bed.volume_db).is_less_equal(_tuning.section_music_volume - 50.0)
	_main.enter_section(1)
	await _ticks(_frames(_tuning.music_fade_time) + 5)
	assert_float(_music.bed_player().volume_db).is_equal_approx(_tuning.section_music_volume, 0.01)


func test_a_bed_of_the_same_song_takes_over_where_the_last_one_is() -> void:
	AudioGate.is_open = true
	# Two layers of one song: different sounds of the same length.
	var layer_a := BED_A
	var layer_b: AudioStream = load("res://fan/sounds/fan_strong.wav")
	assert_float(layer_a.get_length()).is_equal_approx(layer_b.get_length(), 0.001)
	await _start([layer_a, layer_b])
	await _ticks(90)
	var was_at := _music.bed_player().get_playback_position()
	_main.enter_section(1)
	await _ticks(1)
	assert_object(_music.bed_player().stream).is_same(layer_b)
	assert_float(_music.bed_player().get_playback_position()).is_greater_equal(was_at)


func test_a_bed_of_another_song_starts_from_its_beginning() -> void:
	AudioGate.is_open = true
	await _start([BED_A, BED_B])
	await _ticks(90)
	_main.enter_section(1)
	await _ticks(1)
	assert_object(_music.bed_player().stream).is_same(BED_B)
	assert_float(_music.bed_player().get_playback_position()).is_less(0.5)


func test_the_same_bed_carries_on_into_the_next_section() -> void:
	AudioGate.is_open = true
	await _start([BED_A, BED_A])
	var bed := _music.bed_player()
	await _ticks(30)
	var was_at := bed.get_playback_position()
	_main.enter_section(1)
	await _ticks(5)
	assert_object(_music.bed_player()).is_same(bed)
	assert_float(bed.get_playback_position()).is_greater(was_at)


func test_a_section_without_a_bed_is_silent() -> void:
	AudioGate.is_open = true
	await _start([BED_A, null])
	var bed := _music.bed_player()
	_main.enter_section(1)
	await _ticks(_frames(_tuning.music_fade_time) + 5)
	assert_bool(bed.playing).is_false()
	assert_bool(_music.other_bed_player().playing).is_false()


func test_the_title_fades_the_music_out() -> void:
	AudioGate.is_open = true
	_tuning.music_phrase_min_gap = 5.0
	_tuning.music_phrase_max_gap = 600.0
	await _start([BED_A], [PHRASE_A])
	await _ticks(_frames(GameMusic.SECTION_PHRASE_DELAY) + 2)
	assert_bool(_music.phrase_player().playing).is_true()
	_main.show_title()
	await _ticks(_frames(_tuning.music_fade_time) + 5)
	assert_bool(_music.bed_player().playing).is_false()
	assert_bool(_music.phrase_player().playing).is_false()


func test_the_end_of_the_climb_fades_the_music_out() -> void:
	AudioGate.is_open = true
	_tuning.music_phrase_min_gap = 5.0
	_tuning.music_phrase_max_gap = 600.0
	await _start([BED_A], [PHRASE_A])
	await _ticks(_frames(GameMusic.SECTION_PHRASE_DELAY) + 2)
	assert_bool(_music.phrase_player().playing).is_true()
	# The ending brings its own music, after a silence.
	_main.climb_finished.emit()
	await _ticks(_frames(_tuning.music_fade_time) + 5)
	assert_bool(_music.bed_player().playing).is_false()
	assert_bool(_music.phrase_player().playing).is_false()


func test_a_phrase_comes_after_a_new_section_and_a_checkpoint_but_never_too_soon() -> void:
	AudioGate.is_open = true
	_tuning.music_phrase_min_gap = 5.0
	_tuning.music_phrase_max_gap = 600.0
	await _start([BED_A], [PHRASE_A])
	# The section's start (its title card first).
	await _ticks(_frames(GameMusic.SECTION_PHRASE_DELAY) - 5)
	assert_bool(_music.phrase_player().playing).is_false()
	await _ticks(7)
	assert_bool(_music.phrase_player().playing).is_true()
	# A checkpoint right after brings none: the last phrase was too recent.
	# The phrase plays on the real clock (the suite runs faster than real
	# time), so it is stopped here rather than waited out.
	_music.phrase_player().stop()
	_main.checkpoint_reached.emit()
	await _ticks(_frames(GameMusic.CHECKPOINT_PHRASE_DELAY) + 2)
	assert_bool(_music.phrase_player().playing).is_false()
	# Long enough after, a checkpoint brings one a moment later.
	await _ticks(_frames(_tuning.music_phrase_min_gap))
	_main.checkpoint_reached.emit()
	await _ticks(_frames(GameMusic.CHECKPOINT_PHRASE_DELAY) - 5)
	assert_bool(_music.phrase_player().playing).is_false()
	await _ticks(7)
	assert_bool(_music.phrase_player().playing).is_true()


func test_phrases_come_on_their_own_and_never_the_same_twice_in_a_row() -> void:
	AudioGate.is_open = true
	_tuning.music_phrase_min_gap = 5.0
	_tuning.music_phrase_max_gap = 5.0
	await _start([BED_A], [PHRASE_A, PHRASE_B])
	var heard: Array[AudioStream] = []
	for i in 4:
		await _until(_phrase_starting)
		heard.append(_music.phrase_player().stream)
		# Phrases play on the real clock (the suite runs faster than real
		# time): end each one here rather than wait it out.
		_music.phrase_player().stop()
	for i in range(1, heard.size()):
		assert_object(heard[i]).is_not_same(heard[i - 1])


func test_no_phrase_before_the_first_input() -> void:
	_tuning.music_phrase_min_gap = 5.0
	_tuning.music_phrase_max_gap = 5.0
	await _start([BED_A], [PHRASE_A])
	await _ticks(_frames(6.0))
	# None was ever loaded (a short one could have come and gone).
	assert_object(_music.phrase_player().stream).is_null()


## Whether a phrase has just begun.
func _phrase_starting() -> bool:
	return _music.phrase_player().playing and _music.phrase_player().get_playback_position() < 0.1


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Waits until `done` is true, failing after two minutes of game time.
func _until(done: Callable) -> void:
	for i in Engine.physics_ticks_per_second * 120:
		if done.call():
			return
		await get_tree().physics_frame
	fail("timed out")


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)

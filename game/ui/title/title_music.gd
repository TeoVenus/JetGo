class_name TitleMusic
extends AudioStreamPlayer
## The title theme (docs/AUDIO.md, Music), a child of the title screen.
## Presentation only: it fades in while the title is shown and out when the
## climb begins, and starts only from the first input on (browsers block
## audio until then, see AudioGate), so at the game's start the first click
## or key brings it in. Its level is read every frame from the tuning's sound
## board, so a change is heard at once.

const THEME: AudioStream = preload("res://ui/title/sounds/title_theme.ogg")
## The quietest the fade goes before it stops the player (linear).
const SILENT := 0.001

var _tuning := Tuning.current()
## Whether the title wants the music (it fades toward this).
var _wanted := false
## The fade, 0 silent to 1 full.
var _level := 0.0


func _ready() -> void:
	stream = THEME
	bus = &"Music"
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioGate.opened.connect(_on_gate_opened)


## Fades the theme in (from its start if it had stopped), once audio is allowed.
func fade_in() -> void:
	_wanted = true
	if AudioGate.is_open:
		_begin()


## Fades the theme out, then stops it.
func fade_out() -> void:
	_wanted = false


## The fade, 0 silent to 1 full (for tests).
func level() -> float:
	return _level


func _physics_process(delta: float) -> void:
	if not playing:
		return
	var step := delta / maxf(_tuning.music_fade_time, 0.01)
	_level = move_toward(_level, 1.0 if _wanted else 0.0, step)
	if _level <= SILENT and not _wanted:
		_level = 0.0
		stop()
		return
	volume_db = _tuning.title_theme_volume + linear_to_db(maxf(_level, SILENT))


func _begin() -> void:
	if playing:
		return
	_level = 0.0
	volume_db = _tuning.title_theme_volume + linear_to_db(SILENT)
	play()


func _on_gate_opened() -> void:
	if _wanted:
		_begin()

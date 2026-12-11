extends Node
## The player's settings (docs/GDD.md, UI): music and sound effects volume,
## mute and fullscreen. The volumes and mute are kept in `path` and applied
## to the audio buses (default_bus_layout.tres) at start and on every change;
## the levels of each sound stay on the tuning's sound board, these only turn
## a whole bus up or down. Fullscreen is the window's own state, never saved:
## a browser enters it only right after a click, so it is set from the menu.

## Emitted after any change, so a menu showing them can redraw.
signal changed

## Volume steps: 0 is silent, LEVELS full.
const LEVELS := 10
const MUSIC_BUS := &"Music"
const SFX_BUS := &"SFX"
const MASTER_BUS := &"Master"
const GROUP := "audio"
const MUSIC_KEY := "music"
const SFX_KEY := "sfx"
const MUTED_KEY := "muted"

## Where they are kept (tests point it elsewhere).
var path := "user://settings.cfg"
## Music bus level, 0 to LEVELS.
var music_level := LEVELS
## Sound effects bus level, 0 to LEVELS.
var sfx_level := LEVELS
## Every sound off.
var muted := false


func _ready() -> void:
	load_saved()


## Reads the saved settings (the defaults if none) and applies them.
func load_saved() -> void:
	var file := ConfigFile.new()
	if file.load(path) == OK:
		music_level = clampi(int(file.get_value(GROUP, MUSIC_KEY, LEVELS)), 0, LEVELS)
		sfx_level = clampi(int(file.get_value(GROUP, SFX_KEY, LEVELS)), 0, LEVELS)
		muted = bool(file.get_value(GROUP, MUTED_KEY, false))
	else:
		music_level = LEVELS
		sfx_level = LEVELS
		muted = false
	_apply()


func set_music_level(level: int) -> void:
	music_level = clampi(level, 0, LEVELS)
	_store()


func set_sfx_level(level: int) -> void:
	sfx_level = clampi(level, 0, LEVELS)
	_store()


func set_muted(on: bool) -> void:
	muted = on
	_store()


func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN \
			or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on
			else DisplayServer.WINDOW_MODE_WINDOWED)
	changed.emit()


## The bus volume for `level`: full at LEVELS, quieter on a squared curve so
## each step sounds about as big as the last.
func level_db(level: int) -> float:
	var share := clampf(float(level) / LEVELS, 0.0, 1.0)
	return linear_to_db(share * share)


func _store() -> void:
	_apply()
	var file := ConfigFile.new()
	file.set_value(GROUP, MUSIC_KEY, music_level)
	file.set_value(GROUP, SFX_KEY, sfx_level)
	file.set_value(GROUP, MUTED_KEY, muted)
	var error := file.save(path)
	if error != OK:
		push_warning("Could not save the settings to %s: %s" % [path, error_string(error)])


func _apply() -> void:
	_set_bus(MUSIC_BUS, music_level)
	_set_bus(SFX_BUS, sfx_level)
	var master := AudioServer.get_bus_index(MASTER_BUS)
	AudioServer.set_bus_mute(master, muted)
	changed.emit()


func _set_bus(bus_name: StringName, level: int) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, level == 0)
	AudioServer.set_bus_volume_db(bus, level_db(level) if level > 0 else 0.0)

class_name SettingsMenu
extends Control
## The settings page (docs/GDD.md, UI), opened from the title screen and the
## pause menu: the menu panel with a music and a sound effects volume slider,
## mute, fullscreen and Back. Each change goes to GameSettings at once (heard
## and kept); Back or Esc emits `closed` and the owner shows its own menu
## again. It covers the whole screen, taking every click.

## The player left the page (Back or Esc).
signal closed

const ACTIONS: Array[StringName] = [&"music", &"sfx", &"mute", &"fullscreen", &"back"]

var _menu: MenuPanel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_menu = MenuPanel.new()
	_menu.name = "Menu"
	add_child(_menu)
	_menu.chosen.connect(_on_chosen)
	_menu.cancelled.connect(close)
	_menu.level_changed.connect(_on_level_changed)
	visible = false


## Shows the page with the settings as they are, the first row lit.
func open() -> void:
	visible = true
	_menu.show_items(_items(), PackedInt32Array(),
			PackedInt32Array([GameSettings.music_level, GameSettings.sfx_level, -1, -1, -1]))
	_menu.position = ((Level.SIZE - _menu.size) / 2.0).round()
	_menu.grab_focus()


func close() -> void:
	if visible:
		visible = false
		closed.emit()


## The menu (for tests).
func menu() -> MenuPanel:
	return _menu


## What each row does: &"music", &"sfx", &"mute", &"fullscreen" or &"back".
func actions() -> Array[StringName]:
	return ACTIONS


func _items() -> PackedStringArray:
	return PackedStringArray([
		"MUSIC",
		"SOUNDS",
		"MUTE ON" if GameSettings.muted else "MUTE OFF",
		"FULLSCREEN ON" if GameSettings.is_fullscreen() else "FULLSCREEN OFF",
		"BACK",
	])


func _on_chosen(index: int) -> void:
	match ACTIONS[index]:
		&"mute":
			GameSettings.set_muted(not GameSettings.muted)
		&"fullscreen":
			GameSettings.set_fullscreen(not GameSettings.is_fullscreen())
		&"back":
			close()
			return
	_menu.set_item(index, _items()[index])


func _on_level_changed(index: int, level: int) -> void:
	match ACTIONS[index]:
		&"music":
			GameSettings.set_music_level(level)
		&"sfx":
			GameSettings.set_sfx_level(level)

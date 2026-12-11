class_name PauseMenu
extends Control
## The pause menu (docs/GDD.md, UI): Esc during the climb dims the screen and
## shows the menu panel with Resume, Settings and Quit to title; Esc again
## resumes (from the settings page, it goes back to the menu). The
## rules node (main.gd) pauses the game, opens it and acts on the choices.
## It runs while the game is paused (its CanvasLayer processes always) and
## covers the whole screen, taking every click. Opening it throws the big
## switch (docs/AUDIO.md, Pause).

signal resume_chosen
signal quit_chosen

const DIM := Color(0.0941, 0.0784, 0.1451, 0.6)
const ITEMS := ["RESUME", "SETTINGS", "QUIT TO TITLE"]
const ACTIONS: Array[StringName] = [&"resume", &"settings", &"quit"]
const PAUSE_SOUND: AudioStream = preload("res://ui/pause/sounds/pause.wav")

var _menu: MenuPanel
var _settings: SettingsMenu
var _sound: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = DIM
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_menu = MenuPanel.new()
	_menu.name = "Menu"
	add_child(_menu)
	_menu.show_items(PackedStringArray(ITEMS))
	_menu.position = ((Level.SIZE - _menu.size) / 2.0).round()
	_menu.chosen.connect(_on_chosen)
	_menu.cancelled.connect(resume_chosen.emit)
	_settings = SettingsMenu.new()
	_settings.name = "Settings"
	add_child(_settings)
	_settings.closed.connect(_on_settings_closed)
	_sound = AudioStreamPlayer.new()
	_sound.name = "PauseSound"
	_sound.bus = &"SFX"
	_sound.stream = PAUSE_SOUND
	add_child(_sound)
	visible = false


func open() -> void:
	visible = true
	_settings.visible = false
	_menu.visible = true
	_menu.show_items(PackedStringArray(ITEMS))
	_sound.volume_db = Tuning.current().pause_volume
	_sound.play()


func close() -> void:
	visible = false
	_settings.visible = false


## The menu (for tests).
func menu() -> MenuPanel:
	return _menu


## The settings page (for tests).
func settings() -> SettingsMenu:
	return _settings


## What each menu item does: &"resume", &"settings" or &"quit".
func actions() -> Array[StringName]:
	return ACTIONS


func _on_chosen(index: int) -> void:
	match ACTIONS[index]:
		&"resume":
			resume_chosen.emit()
		&"settings":
			_menu.visible = false
			_settings.open()
		&"quit":
			quit_chosen.emit()


func _on_settings_closed() -> void:
	_menu.visible = true
	_menu.show_items(PackedStringArray(ITEMS))
	_menu.selected = ACTIONS.find(&"settings")


## The pause sound's player (for tests).
func sound() -> AudioStreamPlayer:
	return _sound

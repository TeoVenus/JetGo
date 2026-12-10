class_name PauseMenu
extends Control
## The pause menu (docs/GDD.md, UI): Esc during the climb dims the screen and
## shows the menu panel with Resume and Quit to title; Esc again resumes. The
## rules node (main.gd) pauses the game, opens it and acts on the choices.
## It runs while the game is paused (its CanvasLayer processes always) and
## covers the whole screen, taking every click.

signal resume_chosen
signal quit_chosen

const DIM := Color(0.0941, 0.0784, 0.1451, 0.6)
const ITEMS := ["RESUME", "QUIT TO TITLE"]
const ACTIONS: Array[StringName] = [&"resume", &"quit"]

var _menu: MenuPanel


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
	_menu.chosen.connect(func(index: int) -> void:
		if ACTIONS[index] == &"resume":
			resume_chosen.emit()
		else:
			quit_chosen.emit())
	_menu.cancelled.connect(resume_chosen.emit)
	visible = false


func open() -> void:
	visible = true
	_menu.show_items(PackedStringArray(ITEMS))


func close() -> void:
	visible = false


## The menu (for tests).
func menu() -> MenuPanel:
	return _menu

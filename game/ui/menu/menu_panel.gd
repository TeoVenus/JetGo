@tool
class_name MenuPanel
extends Control
## A menu (docs/GDD.md, UI): the battered steel control panel with one push
## button per item, each a black glass window with a lamp beside it. The
## panel is stacked from three pieces of one drawing (sprites/, cut by
## art_source/ui/title_menu/build_panel.py): its top, one row per item and
## its bottom, so every menu (title, pause, later settings and sections) is
## the same panel with as many buttons as it needs.
##
## The selected button's lamp and words are lit (the gauge's yellow), the
## others unlit steel. The mouse selects the button under it and a click
## chooses it; the keyboard moves with up and down and chooses with Enter or
## Space. It takes every click and key it handles, so none reaches the
## jetpack. Presentation of a choice only: whoever owns the menu acts on
## `chosen`.

## The player chose item `index`.
signal chosen(index: int)
## The player backed out (Esc): the owner goes back a page or closes it.
signal cancelled

const TOP_TEXTURE: Texture2D = preload("res://ui/menu/sprites/menu_panel_top.png")
const ROW_TEXTURE: Texture2D = preload("res://ui/menu/sprites/menu_panel_row.png")
const BOTTOM_TEXTURE: Texture2D = preload("res://ui/menu/sprites/menu_panel_bottom.png")
const LAMP_LIT_TEXTURE: Texture2D = preload("res://ui/menu/sprites/menu_lamp_lit.png")
## The pieces' heights and the panel's width, pixels.
const TOP := 21
const ROW := 40
const BOTTOM := 19
const WIDTH := 175
## A row's black glass and its lamp, from the row's top-left corner.
const GLASS := Rect2(42, 5, 116, 26)
const LAMP := Vector2(19, 15)
## docs/ART.md, Color roles: Gauge and UI. Unlit words in steel; a line that
## is no button (a question) in the panel's dark.
const LIT := Color("fee761")
const UNLIT := Color("8b9bb4")
const INACTIVE := Color("5a6988")
const FONT := preload("res://shared/fonts/m6x11.ttf")
const FONT_SIZE := 16
## Height of a capital letter of m6x11 at 16 px, from its baseline up.
const CAP_HEIGHT := 11

## The buttons' words, top to bottom, upper case.
@export var items: PackedStringArray = PackedStringArray(["BUTTON"]):
	set(value):
		items = value
		selected = clampi(selected, 0, maxi(items.size() - 1, 0))
		_fit()
		queue_redraw()
## Items shown as plain lines, never chosen (a question above its answers).
@export var inactive: PackedInt32Array = PackedInt32Array():
	set(value):
		inactive = value
		queue_redraw()

## The lit button.
var selected := 0:
	set(value):
		selected = value
		queue_redraw()
## The button held down by the mouse, drawn pressed; -1 for none.
var _pressed := -1


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fit()


## Shows `new_items` (those in `new_inactive` as plain lines) with the first
## button lit, and takes the keyboard.
func show_items(new_items: PackedStringArray, new_inactive := PackedInt32Array()) -> void:
	inactive = new_inactive
	items = new_items
	_pressed = -1
	selected = _next_button(-1, 1)
	if is_inside_tree() and is_visible_in_tree():
		grab_focus()


## Whether item `index` can be chosen.
func is_button(index: int) -> bool:
	return index >= 0 and index < items.size() and not inactive.has(index)


## Row `index`'s black glass, in this control's coordinates.
func glass_rect(index: int) -> Rect2:
	return Rect2(GLASS.position + Vector2(0, TOP + ROW * index), GLASS.size)


## Chooses item `index`, as a click on it would.
func choose(index: int) -> void:
	if is_button(index):
		selected = index
		chosen.emit(index)


func _fit() -> void:
	custom_minimum_size = Vector2(WIDTH, TOP + ROW * items.size() + BOTTOM)
	size = custom_minimum_size


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse != null:
		var row := _row_at(mouse.position)
		if is_button(row) and (event is InputEventMouseMotion or event.is_pressed()):
			selected = row
		var button := event as InputEventMouseButton
		if button != null and button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_pressed = row if is_button(row) else -1
			else:
				var released_on := _pressed
				_pressed = -1
				if released_on >= 0 and released_on == row:
					choose(row)
			queue_redraw()
			accept_event()
		return
	if event.is_action_pressed(&"ui_down", true):
		selected = _next_button(selected, 1)
	elif event.is_action_pressed(&"ui_up", true):
		selected = _next_button(selected, -1)
	elif event.is_action_pressed(&"ui_accept"):
		choose(selected)
	elif event.is_action_pressed(&"ui_cancel"):
		cancelled.emit()
	elif not (event.is_action(&"ui_accept") or event.is_action(&"ui_up") or event.is_action(&"ui_down")
			or event.is_action(&"ui_cancel")):
		return
	accept_event()


## The next button from `from` going `step` (1 down, -1 up), wrapping
## around; `from` itself if there is no other.
func _next_button(from: int, step: int) -> int:
	for offset in range(1, items.size() + 1):
		var index := posmod(from + step * offset, items.size())
		if is_button(index):
			return index
	return from


## The row under `point`, or -1.
func _row_at(point: Vector2) -> int:
	if point.x < 0.0 or point.x >= WIDTH or point.y < TOP:
		return -1
	var row := floori((point.y - TOP) / ROW)
	return row if row < items.size() else -1


func _draw() -> void:
	draw_texture(TOP_TEXTURE, Vector2.ZERO)
	for index in items.size():
		draw_texture(ROW_TEXTURE, Vector2(0, TOP + ROW * index))
	draw_texture(BOTTOM_TEXTURE, Vector2(0, TOP + ROW * items.size()))
	for index in items.size():
		var lit := index == selected and is_button(index)
		if lit:
			draw_texture(LAMP_LIT_TEXTURE, LAMP + Vector2(0, TOP + ROW * index))
		var color := LIT if lit else (UNLIT if is_button(index) else INACTIVE)
		var glass := glass_rect(index)
		var text := items[index]
		# Every glyph's advance holds a blank column after it.
		var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x - 1.0
		var x := glass.position.x + roundf((glass.size.x - width) / 2.0)
		var baseline := glass.position.y + roundf((glass.size.y - CAP_HEIGHT) / 2.0) + CAP_HEIGHT
		if index == _pressed:
			baseline += 1.0
		draw_string(FONT, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)

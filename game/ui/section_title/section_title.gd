class_name SectionTitle
extends Control
## The section's name card (docs/GDD.md, UI and feel): when the worker enters a
## section, its number and name fade in at the top middle of the screen, stay
## a moment and fade out, so the player knows where in the factory he is.
## Presentation only: it shows what the rules node reports and never blocks
## play (clicks go through it).

## Pixels from the top of the screen to the top of the card, below the gauge
## panel and the status line.
const TOP := 56
## Margins inside the frame, set so the lit pixels of the text sit 10 px
## from the sides and 6 px from the top and bottom: m6x11 draws 2 px left of
## its box at 32 px and leaves room below for descenders the upper case never
## uses.
const MARGIN_LEFT := 12
const MARGIN_RIGHT := 10
const MARGIN_TOP := 8
const MARGIN_BOTTOM := 2
const FRAME_WIDTH := 2
## docs/ART.md, Color roles: Gauge and UI.
const LIT := Color("fee761")
const GLASS := Color("181425")
const PANEL := Color("3a4466")
## The heading font at its pixel sizes, multiples of 16 (docs/ART.md, Fonts).
const FONT := preload("res://shared/fonts/m6x11.ttf")
const NUMBER_SIZE := 16
const NAME_SIZE := 32

var _panel: PanelContainer
var _number: Label
var _name: Label
var _tween: Tween = null


func _ready() -> void:
	# Made here, not as member defaults, so a card freed without ever entering
	# the tree leaves no orphan nodes behind.
	_panel = PanelContainer.new()
	_number = Label.new()
	_name = Label.new()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = GLASS
	style.border_color = PANEL
	style.set_border_width_all(FRAME_WIDTH)
	style.content_margin_left = MARGIN_LEFT
	style.content_margin_right = MARGIN_RIGHT
	style.content_margin_top = MARGIN_TOP
	style.content_margin_bottom = MARGIN_BOTTOM
	_panel.add_theme_stylebox_override(&"panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override(&"separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(lines)
	for label: Label in [_number, _name]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_override(&"font", FONT)
		label.add_theme_color_override(&"font_color", LIT)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(label)
	_number.add_theme_font_size_override(&"font_size", NUMBER_SIZE)
	_name.add_theme_font_size_override(&"font_size", NAME_SIZE)


## The text on the card now: the number line and the name line.
func text() -> String:
	return "%s\n%s" % [_number.text, _name.text]


## Shows section `number` (1 for the first) called `title`: fades in, stays
## `hold` seconds and fades out, each fade `fade` seconds. A new card replaces
## one still showing.
func present(number: int, title: String, hold: float, fade: float) -> void:
	announce("SECTION %d" % number, title, hold, fade)


## Shows a card with `small` over `big` (both upper case), the same way:
## the section's name, or the ending's words at the surface. `centered`
## puts it in the middle of the screen instead of the top, clear of a worker
## standing high in the view.
func announce(small: String, big: String, hold: float, fade: float, centered := false) -> void:
	_number.text = small.to_upper()
	_name.text = big.to_upper()
	_panel.reset_size()
	# Whole pixels, centered on the screen.
	var screen := get_viewport_rect().size
	var top := roundi((screen.y - _panel.size.y) / 2.0) if centered else TOP
	_panel.position = Vector2(roundi((screen.x - _panel.size.x) / 2.0), top)
	queue_redraw()
	if _tween != null:
		_tween.kill()
	visible = true
	modulate.a = 0.0
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, ^"modulate:a", 1.0, fade)
	_tween.tween_interval(hold)
	_tween.tween_property(self, ^"modulate:a", 0.0, fade)
	_tween.tween_property(self, ^"visible", false, 0.0)


## A 1 px dark outline around the frame, so it stands off a back wall of the
## same steel.
func _draw() -> void:
	draw_rect(Rect2(_panel.position, _panel.size).grow(1), GLASS)

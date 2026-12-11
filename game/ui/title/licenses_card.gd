class_name LicensesCard
extends PanelContainer
## The licenses page's text (docs/GDD.md, UI), on the credits card's black
## glass: Godot Engine's license with the notice docs.godotengine.org asks
## for ("Complying with licenses"), then every third-party component the
## engine is built with, its copyright lines and license, then the full text
## of each of those licenses. All of it comes from the engine itself
## (Engine.get_license_text and friends), so it stays true when Godot is
## updated. It is long: the mouse wheel, the bar or `scroll_by` moves it.

const GLASS := Color("181425")
const PANEL := Color("3a4466")
## docs/ART.md, Color roles: steel words, a darker track and a steel grabber,
## lit while dragged.
const TEXT := Color("8b9bb4")
const TRACK := Color("262b44")
const GRABBER := Color("5a6988")
const LIT := Color("fee761")
const FONT := preload("res://shared/fonts/m6x11.ttf")
const FONT_SIZE := 16
const MARGIN := Vector2i(10, 6)
## Its width, and the whole lines of text it shows (none cut at the bottom).
const WIDTH := 560
const LINES := 16
## The scroll bar's width and its grabber's shortest length, pixels.
const BAR := 4
const GRABBER_MIN := 12
const GODOT_NOTICE := "This game uses Godot Engine, available under the following license:"

var _text: RichTextLabel


func _ready() -> void:
	custom_minimum_size = Vector2(WIDTH, LINES * FONT.get_height(FONT_SIZE) + 2 * MARGIN.y)
	var style := StyleBoxFlat.new()
	style.bg_color = GLASS
	style.border_color = PANEL
	style.set_border_width_all(2)
	style.content_margin_left = MARGIN.x
	style.content_margin_right = MARGIN.x - 4
	style.content_margin_top = MARGIN.y
	style.content_margin_bottom = MARGIN.y
	add_theme_stylebox_override(&"panel", style)
	_text = RichTextLabel.new()
	_text.name = "Text"
	_text.bbcode_enabled = false
	_text.scroll_active = true
	_text.selection_enabled = false
	_text.focus_mode = Control.FOCUS_NONE
	_text.add_theme_font_override(&"normal_font", FONT)
	_text.add_theme_font_size_override(&"normal_font_size", FONT_SIZE)
	_text.add_theme_color_override(&"default_color", TEXT)
	_text.add_theme_constant_override(&"line_separation", 0)
	add_child(_text)
	_style_bar(_text.get_v_scroll_bar())


## Fills in the text, once: it is long, so only when the page first opens.
func fill() -> void:
	if _text.text.is_empty():
		_text.text = text()
	_text.scroll_to_line(0)


## The whole text shown.
static func text() -> String:
	var lines := PackedStringArray([GODOT_NOTICE, "", Engine.get_license_text().strip_edges(), "",
			"Godot Engine is built with these third-party components:", ""])
	var licenses := PackedStringArray()
	for component: Dictionary in Engine.get_copyright_info():
		if component["name"] == "Godot Engine":
			continue
		lines.append(component["name"])
		for part: Dictionary in component["parts"]:
			for holder: String in part["copyright"]:
				lines.append("Copyright (c) " + holder)
			lines.append("License: " + part["license"])
			for license_name in String(part["license"]).replace(" or ", " and ").split(" and "):
				if not licenses.has(license_name):
					licenses.append(license_name)
		lines.append("")
	var texts := Engine.get_license_info()
	for license_name in licenses:
		if texts.has(license_name):
			lines.append_array(["License " + license_name + ":", "", String(texts[license_name]).strip_edges(), ""])
	return "\n".join(lines)


## The shown text's scroll position, pixels from its top.
func scroll_position() -> float:
	return _text.get_v_scroll_bar().value


## Scrolls by `lines` lines (negative: up).
func scroll_by(lines: int) -> void:
	var bar := _text.get_v_scroll_bar()
	bar.value += lines * FONT.get_height(FONT_SIZE)


func _style_bar(bar: VScrollBar) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = TRACK
	track.content_margin_left = BAR / 2.0
	track.content_margin_right = BAR / 2.0
	bar.add_theme_stylebox_override(&"scroll", track)
	bar.add_theme_stylebox_override(&"scroll_focus", track)
	for state in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		var grabber := StyleBoxFlat.new()
		grabber.bg_color = LIT if state == &"grabber_pressed" else GRABBER
		grabber.content_margin_top = GRABBER_MIN / 2.0
		grabber.content_margin_bottom = GRABBER_MIN / 2.0
		bar.add_theme_stylebox_override(state, grabber)

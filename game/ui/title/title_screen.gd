class_name TitleScreen
extends Control
## The title screen (docs/GDD.md, UI): over the live first screen of the
## climb, the logo and the menu: Continue (only with saved progress past the
## start, showing where it goes on: "4-3" is section 4, screen 3), New climb
## (asking first when it would lose that progress), Settings and Credits
## (with a Licenses page: Godot Engine's and its components'). It covers the
## whole screen and takes every click, so none reaches the jetpack. The rules
## node (main.gd) opens it, acts on the choices and closes it.

## The player chose to go on from the saved progress.
signal continue_chosen
## The player chose to climb from the bottom (confirmed if it loses progress).
signal new_climb_chosen

## The screen dimmed behind the title, so the logo and the menu read.
const DIM := Color(0.0941, 0.0784, 0.1451, 0.6)
## Pixels from the top of the screen to the logo and to the menu.
const LOGO_TOP := 24
const MENU_TOP := 154
## The credits card's look: the section name card's (docs/ART.md, UI).
const LIT := Color("fee761")
const GLASS := Color("181425")
const PANEL := Color("3a4466")
const FONT := preload("res://shared/fonts/m6x11.ttf")
const FONT_SIZE := 16
## The title logo (docs/ART.md, UI): "JETGO" in riveted steel letters
## (PixelLab, see art_source/ui/title_logo/title_logo.md).
const LOGO: Texture2D = preload("res://ui/title/sprites/title_logo.png")
const CREDITS: Array[String] = [
	"A GAME BY TEO VENUS",
	"ART MADE WITH PIXELLAB",
	"MUSIC MADE WITH SUNO",
	"CODE MADE WITH CLAUDE CODE",
	"FONT M6X11 BY DANIEL LINSSEN",
	"MADE WITH THE GODOT ENGINE",
]
const CREDITS_MARGIN := Vector2i(12, 8)
const CREDITS_LINE := 14
## The gap between a card and the menu below it.
const CARD_GAP := 6
## Lines the arrow keys scroll the licenses by.
const SCROLL_LINES := 3

enum Page { MAIN, CONFIRM, CREDITS, LICENSES }

var _page := Page.MAIN
## What each item of the menu does, one per item.
var _actions: Array[StringName] = []
## Where Continue goes on ("4-3"), empty when there is nothing to continue.
var _continue_label := ""
var _logo: TextureRect
var _menu: MenuPanel
var _credits: PanelContainer
var _licenses: LicensesCard
var _settings: SettingsMenu
var _music: TitleMusic


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = DIM
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_logo = TextureRect.new()
	_logo.name = "Logo"
	_logo.texture = LOGO
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	_logo.position = Vector2(roundf((Level.SIZE.x - LOGO.get_width()) / 2.0), LOGO_TOP)
	_credits = _make_credits()
	add_child(_credits)
	_licenses = LicensesCard.new()
	_licenses.name = "Licenses"
	_licenses.visible = false
	add_child(_licenses)
	_menu = MenuPanel.new()
	_menu.name = "Menu"
	add_child(_menu)
	_menu.chosen.connect(_on_chosen)
	_menu.cancelled.connect(_on_cancelled)
	_settings = SettingsMenu.new()
	_settings.name = "Settings"
	add_child(_settings)
	_settings.closed.connect(_on_settings_closed)
	_music = TitleMusic.new()
	_music.name = "Music"
	add_child(_music)
	visible = false


## Shows the title with its main page; `continue_label` is where Continue goes
## on ("4-3"), empty for no Continue.
func open(continue_label: String) -> void:
	_continue_label = continue_label
	visible = true
	_show_page(Page.MAIN)
	_music.fade_in()


func close() -> void:
	visible = false
	_settings.visible = false
	_music.fade_out()


## The title theme's player (for tests).
func music() -> TitleMusic:
	return _music


## The menu (for tests).
func menu() -> MenuPanel:
	return _menu


## The settings page (for tests).
func settings() -> SettingsMenu:
	return _settings


## The licenses card (for tests).
func licenses() -> LicensesCard:
	return _licenses


## What each menu item does on the page shown: &"continue", &"new_climb",
## &"settings", &"credits", &"licenses", &"start_over", &"back" or &"" for a
## plain line.
func actions() -> Array[StringName]:
	return _actions


func _show_page(page: Page) -> void:
	_page = page
	var items := PackedStringArray()
	var inactive := PackedInt32Array()
	_actions.clear()
	match page:
		Page.MAIN:
			if not _continue_label.is_empty():
				_add(items, "CONTINUE  " + _continue_label, &"continue")
			_add(items, "NEW CLIMB", &"new_climb")
			_add(items, "SETTINGS", &"settings")
			_add(items, "CREDITS", &"credits")
		Page.CONFIRM:
			inactive.append(items.size())
			_add(items, "LOSE %s?" % _continue_label, &"")
			_add(items, "START OVER", &"start_over")
			_add(items, "BACK", &"back")
		Page.CREDITS:
			_add(items, "LICENSES", &"licenses")
			_add(items, "BACK", &"back")
		Page.LICENSES:
			_add(items, "BACK", &"back")
	_credits.visible = page == Page.CREDITS
	_licenses.visible = page == Page.LICENSES
	_menu.show_items(items, inactive)
	var card: Control = _credits if _credits.visible else (_licenses if _licenses.visible else null)
	_logo.visible = card == null
	var top: int
	if card == null:
		# Never closer to the bottom of the screen than to the logo.
		var logo_bottom := LOGO_TOP + LOGO.get_height()
		top = mini(MENU_TOP, logo_bottom + roundi((Level.SIZE.y - logo_bottom - _menu.size.y) / 2.0))
	else:
		# The card over the menu, the two in the middle of the screen.
		card.reset_size()
		var card_top := roundi((Level.SIZE.y - card.size.y - CARD_GAP - _menu.size.y) / 2.0)
		card.position = Vector2(roundf((Level.SIZE.x - card.size.x) / 2.0), card_top)
		top = card_top + int(card.size.y) + CARD_GAP
	_menu.position = Vector2(roundf((Level.SIZE.x - _menu.size.x) / 2.0), top)
	if is_visible_in_tree():
		_menu.grab_focus()


func _add(items: PackedStringArray, text: String, action: StringName) -> void:
	items.append(text)
	_actions.append(action)


func _on_chosen(index: int) -> void:
	match _actions[index]:
		&"continue":
			continue_chosen.emit()
		&"new_climb":
			if _continue_label.is_empty():
				new_climb_chosen.emit()
			else:
				_show_page(Page.CONFIRM)
		&"start_over":
			new_climb_chosen.emit()
		&"settings":
			_logo.visible = false
			_menu.visible = false
			_settings.open()
		&"credits":
			_show_page(Page.CREDITS)
		&"licenses":
			_licenses.fill()
			_show_page(Page.LICENSES)
		&"back":
			_on_cancelled()


func _on_settings_closed() -> void:
	_menu.visible = true
	_show_page(Page.MAIN)
	_menu.selected = _actions.find(&"settings")


## Back a page: from the licenses to the credits, from any other to the main
## page.
func _on_cancelled() -> void:
	if _page == Page.LICENSES:
		_show_page(Page.CREDITS)
		_menu.selected = _actions.find(&"licenses")
	elif _page != Page.MAIN:
		_show_page(Page.MAIN)


## Up and down scroll the licenses (the menu below has only Back).
func _input(event: InputEvent) -> void:
	if not visible or _page != Page.LICENSES:
		return
	if event.is_action_pressed(&"ui_down", true):
		_licenses.scroll_by(SCROLL_LINES)
	elif event.is_action_pressed(&"ui_up", true):
		_licenses.scroll_by(-SCROLL_LINES)
	else:
		return
	get_viewport().set_input_as_handled()


## The credits on black glass in a steel frame, like the section name card.
func _make_credits() -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Credits"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = GLASS
	style.border_color = PANEL
	style.set_border_width_all(2)
	style.content_margin_left = CREDITS_MARGIN.x
	style.content_margin_right = CREDITS_MARGIN.x
	style.content_margin_top = CREDITS_MARGIN.y
	style.content_margin_bottom = CREDITS_MARGIN.y - 2
	card.add_theme_stylebox_override(&"panel", style)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override(&"separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(lines)
	for text in CREDITS:
		var label := Label.new()
		label.text = text
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_override(&"font", FONT)
		label.add_theme_font_size_override(&"font_size", FONT_SIZE)
		label.add_theme_color_override(&"font_color", LIT)
		label.add_theme_constant_override(&"line_spacing", 0)
		label.custom_minimum_size.y = CREDITS_LINE
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(label)
	card.visible = false
	return card

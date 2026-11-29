extends Node
## Debug-only live tuning panel, toggled with F1. Opens a separate native window
## next to the game with a slider for every value in the tuning file, plus the
## current level's gauge values. Changes apply to the running game immediately.
## Save writes the tuning values back to the tuning file; Revert reloads it.
## Sliders are built from the export range hints, so a new @export_range in
## tuning.gd shows up here on its own.
## The window cannot take keyboard focus, so the game keeps its input. The
## player reads `jet` from its own window's input events, so clicks in this
## window never charge the jetpack.

const WINDOW_TITLE := "JetJetGoGo Tuning"
const WINDOW_SIZE := Vector2i(420, 440)
## Gap to the right of the game window, in screen pixels.
const WINDOW_MARGIN := 8
const LABEL_WIDTH := 150.0
const VALUE_WIDTH := 88.0

# Endesga 32 colors for the panel's status text and headings.
const COLOR_HEADING := Color("feae34")
const COLOR_SAVED := Color("63c74d")
const COLOR_DIRTY := Color("f77622")
const COLOR_ERROR := Color("e43b44")
const COLOR_TRACK := Color("3a4466")
const COLOR_TRACK_FILL := Color("8b9bb4")

var _tuning: Tuning
var _window: Window
var _status: Label
## The window is placed next to the game on first open only; after that it
## stays where the user dragged it.
var _placed := false
## Each one updates its control from the current values. All run after every
## change and on open, so Revert and level restarts stay in sync.
var _refreshers: Array[Callable] = []


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	# Works while the game is paused too.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tuning = Tuning.current()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_tuning_panel"):
		get_viewport().set_input_as_handled()
		_toggle()


func _process(_delta: float) -> void:
	# Level values change when the level restarts or is swapped; keep them current.
	if _window != null and _window.visible:
		_refresh_all()


func _toggle() -> void:
	if _window == null:
		_build_window()
	if _window.visible:
		_window.hide()
	else:
		if not _placed:
			_place_window()
			_placed = true
		_refresh_all()
		_window.show()


# --- Window ------------------------------------------------------------------

func _build_window() -> void:
	_window = Window.new()
	# Native and focus flags can only change while hidden.
	_window.visible = false
	_window.title = WINDOW_TITLE
	_window.force_native = true
	_window.unfocusable = true
	_window.transient = true
	_window.size = WINDOW_SIZE
	_window.min_size = Vector2i(320, 240)
	_window.close_requested.connect(_window.hide)
	add_child(_window)

	var background := PanelContainer.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window.add_child(background)

	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	background.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	margin.add_child(layout)

	var toolbar := HBoxContainer.new()
	layout.add_child(toolbar)
	_status = Label.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(_status)
	toolbar.add_child(_make_button("Restart level", _restart_level))
	toolbar.add_child(_make_button("Revert", _revert))
	toolbar.add_child(_make_button("Save", _save))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	# Room on the right so values do not touch the scrollbar.
	var padding := MarginContainer.new()
	padding.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	padding.add_theme_constant_override("margin_right", 12)
	scroll.add_child(padding)
	var page := VBoxContainer.new()
	padding.add_child(page)

	_build_tuning_rows(page)
	_build_level_rows(page)

	var hint := Label.new()
	hint.text = "F1 hides this panel. Level values are for trying out:\nset them in the level scene to keep them."
	hint.modulate = Color(1.0, 1.0, 1.0, 0.6)
	layout.add_child(hint)

	_set_dirty(false)


## Puts the window just right of the game window, kept on the game's screen.
## If there is no room, the game window moves left to make some, unless it is
## embedded in the editor.
func _place_window() -> void:
	var game_window := get_tree().root
	var screen := DisplayServer.screen_get_usable_rect(game_window.current_screen)
	var size := Vector2i(WINDOW_SIZE.x, mini(WINDOW_SIZE.y, screen.size.y - 40))
	var overflow := game_window.position.x + game_window.size.x + WINDOW_MARGIN + size.x \
			- screen.end.x
	if (overflow > 0 and game_window.mode == Window.MODE_WINDOWED
			and not OS.has_feature("embedded_in_editor")):
		game_window.position.x = maxi(screen.position.x, game_window.position.x - overflow)
	var position := game_window.position + Vector2i(game_window.size.x + WINDOW_MARGIN, 0)
	position.x = clampi(position.x, screen.position.x, screen.end.x - size.x)
	position.y = clampi(position.y, screen.position.y, screen.end.y - size.y)
	_window.size = size
	_window.position = position


func _make_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_pressed)
	return button


# --- Rows --------------------------------------------------------------------

## A slider row for every range-hinted script property of the tuning file,
## under a heading per @export_group.
func _build_tuning_rows(page: VBoxContainer) -> void:
	# Headings are added lazily, so groups without sliders (such as the
	# engine's own "Resource" group) never show up.
	var pending_heading := ""
	for property in _tuning.get_property_list():
		if property.usage & PROPERTY_USAGE_GROUP:
			pending_heading = property.name
		elif (property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE
				and property.hint == PROPERTY_HINT_RANGE
				and property.type in [TYPE_FLOAT, TYPE_INT]):
			if not pending_heading.is_empty():
				_add_heading(page, pending_heading)
				pending_heading = ""
			var property_name: StringName = property.name
			_add_slider_row(page, property_name.capitalize(), property.hint_string,
					func() -> Variant: return _tuning.get(property_name),
					func(value: float) -> void:
						_tuning.set(property_name, value)
						_tuning.emit_changed()
						_set_dirty(true))


## Slider rows for the active level's gauge values. Rows look the level up on
## every read, so they follow restarts and level changes.
func _build_level_rows(page: VBoxContainer) -> void:
	_add_heading(page, "Current level (not saved)")
	# A throwaway instance, only to read the exported property list.
	var probe := Level.new()
	var properties := probe.get_property_list()
	probe.free()
	for property in properties:
		if not (property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE
				and property.hint == PROPERTY_HINT_RANGE):
			continue
		var property_name: StringName = property.name
		_add_slider_row(page, property_name.capitalize(), property.hint_string,
				func() -> Variant:
					var level := _current_level()
					return null if level == null else level.get(property_name),
				func(value: float) -> void:
					var level := _current_level()
					if level != null:
						level.set(property_name, value))


func _add_heading(page: VBoxContainer, text: String) -> void:
	if page.get_child_count() > 0:
		page.add_child(HSeparator.new())
	var heading := Label.new()
	heading.text = text
	heading.add_theme_color_override("font_color", COLOR_HEADING)
	page.add_child(heading)


## `read` returns the current value, or null when there is nothing to edit
## (the row is then disabled). `write` receives the new value.
func _add_slider_row(page: VBoxContainer, label_text: String, hint_string: String,
		read: Callable, write: Callable) -> void:
	var hint := hint_string.split(",")
	var prefix := ""
	var suffix := ""
	for part in hint:
		if part.begins_with("prefix:"):
			prefix = part.trim_prefix("prefix:")
		elif part.begins_with("suffix:"):
			var unit := part.trim_prefix("suffix:")
			# Degrees sit right against the number; other units get a space.
			suffix = unit if unit == "°" else " " + unit
	var slider := HSlider.new()
	slider.min_value = float(hint[0])
	slider.max_value = float(hint[1])
	slider.step = float(hint[2]) if hint.size() > 2 and hint[2].is_valid_float() else 0.01
	slider.focus_mode = Control.FOCUS_NONE
	# Scrolling the page over a slider must not change it.
	slider.scrollable = false
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The default theme's track is nearly invisible; draw a clear track with
	# the filled part highlighted so values can be read at a glance.
	slider.add_theme_stylebox_override("slider", _track_style(COLOR_TRACK))
	slider.add_theme_stylebox_override("grabber_area", _track_style(COLOR_TRACK_FILL))
	slider.add_theme_stylebox_override("grabber_area_highlight", _track_style(COLOR_TRACK_FILL))

	var value_label := Label.new()
	value_label.custom_minimum_size.x = VALUE_WIDTH
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var value_format := "%%.%df" % step_decimals(slider.step)

	# Round through the step's decimal text: the slider's own value carries
	# float noise (0.12000000000000001) that would end up in the saved file.
	slider.value_changed.connect(func(value: float) -> void:
		write.call((value_format % value).to_float())
		_refresh_all())
	_refreshers.append(func() -> void:
		var value: Variant = read.call()
		slider.editable = value != null
		if value != null and not is_equal_approx(slider.value, value):
			slider.set_value_no_signal(value)
		value_label.text = "-" if value == null else prefix + (value_format % slider.value) + suffix)

	var row := HBoxContainer.new()
	var label := Label.new()
	# The unit is shown with the value, so "Launch Angle Deg" reads "Launch Angle".
	label.text = label_text.trim_suffix(" Deg")
	label.custom_minimum_size.x = LABEL_WIDTH
	row.add_child(label)
	row.add_child(slider)
	row.add_child(value_label)
	page.add_child(row)


func _track_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(2)
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


# --- Values ------------------------------------------------------------------

func _current_level() -> Level:
	return get_tree().get_first_node_in_group(Level.GROUP) as Level


func _refresh_all() -> void:
	for refresh in _refreshers:
		refresh.call()


func _set_dirty(dirty: bool) -> void:
	_status.text = "Unsaved changes" if dirty else "Saved"
	_status.add_theme_color_override("font_color", COLOR_DIRTY if dirty else COLOR_SAVED)
	_window.title = WINDOW_TITLE + (" *" if dirty else "")


func _save() -> void:
	var original := FileAccess.get_file_as_string(Tuning.PATH)
	var error := ResourceSaver.save(_tuning, Tuning.PATH)
	if error == OK:
		error = _restore_uids(original)
	if error != OK:
		_status.text = "Save failed: %s" % error_string(error)
		_status.add_theme_color_override("font_color", COLOR_ERROR)
		return
	print("Tuning saved to %s" % Tuning.PATH)
	_set_dirty(false)


## Only the editor's ResourceSaver writes UIDs; the running game's leaves them
## out. Copies the file's own UID and its script's UID from the previous file
## text back into the header, so saving from the game changes only the values.
func _restore_uids(original: String) -> Error:
	var uid_of_path: Dictionary[String, String] = {}
	var ext_uid := RegEx.create_from_string('^\\[ext_resource .*uid="([^"]+)" path="([^"]+)"')
	for line in original.split("\n"):
		var found := ext_uid.search(line)
		if found:
			uid_of_path[found.get_string(2)] = found.get_string(1)
	var main_uid := RegEx.create_from_string('^\\[gd_resource .*uid="([^"]+)"').search(original)

	var lines := FileAccess.get_file_as_string(Tuning.PATH).split("\n")
	var ext_path := RegEx.create_from_string('^\\[ext_resource .*path="([^"]+)"')
	for i in lines.size():
		var line := lines[i]
		if i == 0 and main_uid and line.begins_with("[gd_resource") and "uid=" not in line:
			lines[i] = line.trim_suffix("]") + ' uid="%s"]' % main_uid.get_string(1)
			continue
		var found := ext_path.search(line)
		if found and "uid=" not in line and uid_of_path.has(found.get_string(1)):
			lines[i] = line.replace(' path="', ' uid="%s" path="' % uid_of_path[found.get_string(1)])

	var file := FileAccess.open(Tuning.PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines))
	return OK


## Reloads the tuning file into the live resource, dropping unsaved changes.
func _revert() -> void:
	ResourceLoader.load(Tuning.PATH, "", ResourceLoader.CACHE_MODE_REPLACE_DEEP)
	_tuning.emit_changed()
	print("Tuning reverted to %s" % Tuning.PATH)
	_set_dirty(false)
	_refresh_all()


func _restart_level() -> void:
	get_tree().reload_current_scene()

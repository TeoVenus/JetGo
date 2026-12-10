@tool
class_name ControlsHint
extends Node2D
## The controls hint on the first screen (docs/GDD.md, UI and feel): a small
## card above the start that tells a new player the one control, lettered
## like the section name card. It fades in when the screen is built and fades
## out for good at the worker's first launch. Presentation only: it listens to
## the player's `launched` signal and never takes a click (it is no Control).
## The pixel measures: docs/ART.md, UI.

## The text, one line each; MOUSE marks where the mouse icon goes.
const LINES: Array[String] = ["HOLD # TO CHARGE", "RELEASE TO LAUNCH", "AIM WITH THE CURSOR"]
const MOUSE := "#"
## Pixels from one line's top to the next.
const LINE_HEIGHT := 14
## Lit pixels of the text from the glass's edges.
const MARGIN_X := 8
const MARGIN_Y := 6
const FRAME_WIDTH := 2
## Height of a capital letter of m6x11 at 16 px, from its baseline up.
const CAP_HEIGHT := 11
## docs/ART.md, Color roles: Gauge and UI.
const LIT := Color("fee761")
const GLASS := Color("181425")
const PANEL := Color("3a4466")
const FONT := preload("res://shared/fonts/m6x11.ttf")
const FONT_SIZE := 16
## The mouse icon, drawn pixel by pixel in the font's 2 px strokes: its body
## and the pressed left button lit (#), the rest glass (.). As tall as a
## capital letter.
const MOUSE_ICON: Array[String] = [
	".#######.",
	"######.##",
	"######.##",
	"######.##",
	"#########",
	"##.....##",
	"##.....##",
	"##.....##",
	"##.....##",
	"##.....##",
	".#######.",
]

var _tween: Tween = null
var _gone := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	modulate.a = 0.0
	# Under the title screen it waits for the climb to begin.
	var main := get_tree().get_first_node_in_group(&"main")
	if main != null and not main.is_playing():
		main.play_started.connect(_show, CONNECT_ONE_SHOT)
	else:
		_show()
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player != null:
		player.launched.connect(_on_launched.unbind(1), CONNECT_ONE_SHOT)


## The card's glass and frame, from this node's position.
func rect() -> Rect2:
	var width := 0.0
	for line in LINES:
		width = maxf(width, _line_width(line))
	var inner := Vector2(width + 2 * MARGIN_X, LINES.size() * LINE_HEIGHT - (LINE_HEIGHT - CAP_HEIGHT)
			+ 2 * MARGIN_Y)
	return Rect2(Vector2.ZERO, inner).grow(FRAME_WIDTH)


## Whether the hint has gone for good (after the first launch).
func gone() -> bool:
	return _gone


func _show() -> void:
	if not _gone:
		_fade(1.0, Tuning.current().controls_hint_fade_time)


func _on_launched() -> void:
	_gone = true
	await _fade(0.0, Tuning.current().controls_hint_fade_time)
	visible = false


func _fade(alpha: float, time: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, ^"modulate:a", alpha, time)
	await _tween.finished


func _draw() -> void:
	var box := rect()
	# A 1 px dark outline, the frame, the glass.
	draw_rect(box.grow(1), GLASS)
	draw_rect(box, PANEL)
	draw_rect(box.grow(-FRAME_WIDTH), GLASS)
	var inner_width := box.size.x - 2 * FRAME_WIDTH
	for index in LINES.size():
		var line := LINES[index]
		var top := MARGIN_Y + index * LINE_HEIGHT
		var x := roundf((inner_width - _line_width(line)) / 2.0)
		var parts := line.split(MOUSE)
		for part_index in parts.size():
			var part := parts[part_index]
			draw_string(FONT, Vector2(x, top + CAP_HEIGHT), part,
					HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, LIT)
			x += FONT.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
			if part_index < parts.size() - 1:
				_draw_mouse(Vector2(x, top))
				x += MOUSE_ICON[0].length() + 1


func _draw_mouse(at: Vector2) -> void:
	for y in MOUSE_ICON.size():
		for x in MOUSE_ICON[y].length():
			if MOUSE_ICON[y][x] != ".":
				draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), LIT)


## Width of the lit pixels of `line`: every glyph's advance holds a blank
## column after it, and the icon gets one too, so it sits as far from the
## words as a letter.
func _line_width(line: String) -> float:
	var width := 0.0
	var parts := line.split(MOUSE)
	for part in parts:
		width += FONT.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	return width + (parts.size() - 1) * (MOUSE_ICON[0].length() + 1) - 1

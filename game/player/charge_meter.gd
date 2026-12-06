extends Node2D
## The charge meter: a small 80s panel gauge above the worker's head, shown
## while charging. Presentation only (see CLAUDE.md, Architecture): it reads
## the player's public state and never changes gameplay.
##
## The housing is a PixelLab drawing (art_source/player/charge_meter.md); the
## fill is drawn here pixel by pixel. It shows launch power, so it reads what
## the jump will do: yellow while charging, red at full, flashing brighter red
## with the jetpack's lamp in the over-charge warning.

const HOUSING := preload("res://player/sprites/charge_meter.png")
## Top-left of the housing from the body's center: centered, its bottom clear
## of the hard hat.
const HOUSING_POSITION := Vector2(-20, -44)
## The dark window the fill runs in, in housing pixels. Its bottom row is the
## fill's shade.
const WINDOW := Rect2i(4, 4, 32, 4)
## Tick marks at 1/4, 1/2 and 3/4 of the window, in housing pixels, drawn
## over the fill so they stay readable.
const TICKS := Rect2i(11, 6, 2, 1)
const TICK_SPACING := 8
const TICK_COUNT := 3

const COLOR_TICK := Color("5a6988")
const COLOR_CHARGING := Color("fee761")
const COLOR_CHARGING_SHADE := Color("feae34")
const COLOR_FULL := Color("e43b44")
const COLOR_FULL_SHADE := Color("a22633")
const COLOR_WARNING := Color("ff0044")

@onready var _player := get_parent() as Player


func _ready() -> void:
	position = HOUSING_POSITION


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _player.state != Player.State.CHARGING:
		return
	draw_texture(HOUSING, Vector2.ZERO)
	var width := roundi(WINDOW.size.x * _player.power_ratio())
	if width > 0:
		var color := COLOR_CHARGING
		var shade := COLOR_CHARGING_SHADE
		if _player.charge_reached_full():
			color = COLOR_WARNING if _player.warning_lamp_lit() else COLOR_FULL
			shade = COLOR_FULL_SHADE
		var fill := Rect2(WINDOW.position, Vector2(width, WINDOW.size.y - 1))
		draw_rect(fill, color)
		draw_rect(Rect2(fill.position.x, fill.end.y, width, 1), shade)
	for i in TICK_COUNT:
		draw_rect(Rect2(TICKS.position + Vector2i(i * TICK_SPACING, 0), TICKS.size), COLOR_TICK)

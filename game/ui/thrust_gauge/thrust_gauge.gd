class_name ThrustGauge
extends Node2D
## The thrust gauge in the HUD's top-left corner: an 80s control panel with
## mechanical counters (docs/ART.md, UI). The level's thrust multiplier is
## printed on two big number drums; the aimed nozzle angle shows on a round
## dial with a sprung needle and on an odometer of three small drums.
## Presentation only (see CLAUDE.md, Architecture): the rules node sets the
## values and it shows them, at rest always the true numbers.
##
## A new multiplier rolls the drums to it like an odometer, through every
## number between, ticking as each passes, then they overrun a little, drop
## back into the detent with a clunk and settle. While the gauge is hidden
## (title, ending) a change shows at once. The needle swings after the aim
## on a spring and settles on it; the angle's drums turn with it.
##
## The housing is a PixelLab drawing finished by art_source/ui/thrust_gauge.py
## (art_source/ui/thrust_gauge.md); the drums and the needle are drawn here,
## the digits in the shapes of a 7-segment display, printed on the drums.

const HOUSING := preload("res://ui/thrust_gauge/sprites/thrust_gauge.png")
const TICK_SOUND: AudioStream = preload("res://ui/thrust_gauge/sounds/gauge_tick.wav")
const CLUNK_SOUND: AudioStream = preload("res://ui/thrust_gauge/sounds/gauge_clunk.wav")

## The segments of a 7-segment digit, a to g (top, top right, bottom right,
## bottom, bottom left, top left, middle), as rects on the big 12x21 digit:
## bold 3 px strokes whose ends overlap, so the corners are filled (open
## corners read as broken dashes), the most readable thing on screen.
const BIG_SEGMENTS: Array[Rect2i] = [
	Rect2i(0, 0, 12, 3), Rect2i(9, 0, 3, 12), Rect2i(9, 9, 3, 12), Rect2i(0, 18, 12, 3),
	Rect2i(0, 9, 3, 12), Rect2i(0, 0, 3, 12), Rect2i(0, 9, 12, 3),
]
const BIG_SIZE := Vector2i(12, 21)
## The same on the small 6x11 digit of the angle (and the checkpoint posts):
## 2 px strokes whose ends overlap, so the corners are filled. With 1 px
## strokes and open corners the small digits read as broken dashes.
const SMALL_SEGMENTS: Array[Rect2i] = [
	Rect2i(0, 0, 6, 2), Rect2i(4, 0, 2, 6), Rect2i(4, 4, 2, 7), Rect2i(0, 9, 6, 2),
	Rect2i(0, 4, 2, 7), Rect2i(0, 0, 2, 6), Rect2i(0, 4, 6, 2),
]
const SMALL_SIZE := Vector2i(6, 11)
## Lit segments of 0-9 (bits a to g, a lowest) and the minus sign.
const DIGIT_SEGMENTS: Array[int] = [
	0b0111111, 0b0000110, 0b1011011, 0b1001111, 0b1100110,
	0b1101101, 0b1111101, 0b0000111, 0b1111111, 0b1101111,
]
const MINUS := 0b1000000

## The multiplier's readout, in housing pixels (thrust_gauge.py,
## THRUST_WINDOW): the "x", the top-left corners of the ones and the tenths
## drum, and the point between them.
const THRUST_X := Vector2i(9, 29)
## The "x", 7x7 with 3 px strokes, as bold as the digits ("#" lit).
const THRUST_X_GLYPH: Array[String] = [
	"##...##",
	"###.###",
	".#####.",
	"..###..",
	".#####.",
	"###.###",
	"##...##",
]
const THRUST_DRUMS: Array[Vector2i] = [Vector2i(18, 14), Vector2i(37, 14)]
const BIG_DRUM := Vector2i(14, 23)
const THRUST_POINT := Rect2i(33, 33, 3, 3)
## The angle's drums (thrust_gauge.py, ANGLE_WINDOW): hundreds, tens, ones.
const ANGLE_DRUMS: Array[Vector2i] = [Vector2i(62, 14), Vector2i(71, 14), Vector2i(80, 14)]
const SMALL_DRUM := Vector2i(8, 23)
## Rows from one number to the next around a drum: the big drums show one
## number at a time, the small ones the edges of their neighbors too.
const BIG_PITCH := 23
const SMALL_PITCH := 12
## The dial's pivot (thrust_gauge.py, DIAL_CENTER), the needle's length and
## its counterweight's.
const DIAL_CENTER := Vector2i(110, 20)
const NEEDLE_LENGTH := 12
const NEEDLE_TAIL := 4

## How far the multiplier's drums overrun the new number before they drop
## back into the detent, and the times of the drop and the settle after it.
const OVERRUN := 0.3
const DROP_TIME := 0.06
const SETTLE_TIME := 0.08
const SETTLE_BOUNCE := 0.08
## The needle's spring: its natural frequency (Hz) and damping ratio, a
## little under 1 so it overshoots a touch. Settles in about 0.15 s.
const NEEDLE_HZ := 7.0
const NEEDLE_DAMPING := 0.7

## docs/ART.md, Color roles: amber printed on dark steel drums that turn
## away into shadow at their top and bottom; the needle amber with a steel
## counterweight on a brass hub.
const COLOR_LIT := Color("fee761")
const COLOR_DIM := Color("c28569")
const COLOR_DARK := Color("733e39")
const COLOR_DARKEST := Color("3e2731")
const COLOR_DRUM := Color("262b44")
const COLOR_DRUM_EDGE := Color("181425")
const COLOR_NEEDLE_TAIL := Color("5a6988")
const COLOR_HUB := Color("feae34")
const COLOR_PIVOT := Color("733e39")

## A drum's rows, top to bottom, as bands of one shade: [first row, rows,
## drum color, digit color]. The big drums show one number, its top and
## bottom rows in shadow as the drum turns away; the small ones show their
## number lit and the edges of the next ones fading into the dark.
const BIG_BANDS: Array = [
	[0, 1, COLOR_DRUM_EDGE, COLOR_DARK], [1, 1, COLOR_DRUM, COLOR_DIM],
	[2, 19, COLOR_DRUM, COLOR_LIT],
	[21, 1, COLOR_DRUM, COLOR_DIM], [22, 1, COLOR_DRUM_EDGE, COLOR_DARK],
]
const SMALL_BANDS: Array = [
	[0, 2, COLOR_DRUM_EDGE, COLOR_DARKEST], [2, 2, COLOR_DRUM, COLOR_DARK],
	[4, 2, COLOR_DRUM, COLOR_DIM], [6, 11, COLOR_DRUM, COLOR_LIT],
	[17, 2, COLOR_DRUM, COLOR_DIM], [19, 2, COLOR_DRUM, COLOR_DARK],
	[21, 2, COLOR_DRUM_EDGE, COLOR_DARKEST],
]

## The level's thrust multiplier, shown with one decimal.
var multiplier := 1.0:
	set(value):
		if value == multiplier:
			return
		multiplier = value
		if is_inside_tree() and is_visible_in_tree():
			_roll()
		else:
			_snap_thrust()
## The aimed nozzle angle in whole degrees, counterclockwise from
## horizontal-right.
var angle_deg := 90:
	set(value):
		if value == angle_deg:
			return
		angle_deg = value
		if is_inside_tree() and is_visible_in_tree():
			set_process(true)
		else:
			_snap_angle()

## The multiplier on the drums, in tenths, between numbers while they roll.
var _tenths := 10.0:
	set(value):
		if _ticking and floorf(value) != floorf(_tenths):
			_tick.play()
		_tenths = value
		queue_redraw()
## The angle the needle and the angle's drums show, and the needle's speed.
var _angle := 90.0
var _angle_speed := 0.0
var _tween: Tween
## Whether the drums are still spinning toward the number (they tick as
## each number passes), not overrunning or settling.
var _ticking := false
var _tick: AudioStreamPlayer
var _clunk: AudioStreamPlayer


func _ready() -> void:
	_tick = _player("TickSound", TICK_SOUND)
	_tick.max_polyphony = 3
	_clunk = _player("ClunkSound", CLUNK_SOUND)
	_snap_thrust()
	_snap_angle()


func _player(player_name: String, stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.bus = &"SFX"
	player.stream = stream
	add_child(player)
	return player


## The multiplier the drums show, in tenths (12.0 for x1.2): a whole number
## at rest.
func shown_tenths() -> float:
	return _tenths


## The angle the needle and the angle's drums show.
func shown_angle() -> float:
	return _angle


## Whether the multiplier's drums are rolling to a new number.
func is_rolling() -> bool:
	return _tween != null and _tween.is_running()


## Whether the needle is still swinging to the aim.
func is_swinging() -> bool:
	return is_processing()


## The sound players (for tests): a tick as each number passes, the clunk as
## the drums drop into place.
func tick_sound() -> AudioStreamPlayer:
	return _tick


func clunk_sound() -> AudioStreamPlayer:
	return _clunk


func _target_tenths() -> float:
	return float(clampi(roundi(multiplier * 10.0), 0, 99))


## Shows the multiplier at once, the drums at rest.
func _snap_thrust() -> void:
	if _tween != null:
		_tween.kill()
	_ticking = false
	_tenths = _target_tenths()


## Rolls the drums from the number they show to the multiplier: they spin
## through every number between, ticking, overrun it a little, drop back
## with a clunk and settle.
func _roll() -> void:
	if _tween != null:
		_tween.kill()
	var target := _target_tenths()
	var from := _tenths
	if is_equal_approx(from, target):
		_snap_thrust()
		return
	var direction := signf(target - from)
	var tuning := Tuning.current()
	_tick.volume_db = tuning.gauge_tick_volume
	_clunk.volume_db = tuning.gauge_clunk_volume
	_ticking = true
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, ^"_tenths", target + direction * OVERRUN, tuning.gauge_roll_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void: _ticking = false)
	_tween.tween_property(self, ^"_tenths", target, DROP_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_clunk.play)
	_tween.tween_property(self, ^"_tenths", target - direction * SETTLE_BOUNCE, SETTLE_TIME / 2.0) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, ^"_tenths", target, SETTLE_TIME / 2.0) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_snap_thrust)


## Shows the angle at once, the needle still.
func _snap_angle() -> void:
	_angle = float(angle_deg)
	_angle_speed = 0.0
	set_process(false)
	queue_redraw()


## Swings the needle after the aim on its spring, until it rests on it.
func _process(delta: float) -> void:
	var omega := TAU * NEEDLE_HZ
	# Small steps, so the spring stays stable at any frame rate.
	var steps := ceili(delta / 0.004)
	var step := delta / steps
	for _step in steps:
		var pull := omega * omega * (float(angle_deg) - _angle) \
				- 2.0 * NEEDLE_DAMPING * omega * _angle_speed
		_angle_speed += pull * step
		_angle += _angle_speed * step
	if absf(float(angle_deg) - _angle) < 0.05 and absf(_angle_speed) < 2.0:
		_snap_angle()
	queue_redraw()


func _draw() -> void:
	draw_texture(HOUSING, Vector2.ZERO)
	_draw_thrust()
	_draw_angle()


func _draw_thrust() -> void:
	for y in THRUST_X_GLYPH.size():
		for x in THRUST_X_GLYPH[y].length():
			if THRUST_X_GLYPH[y][x] == "#":
				draw_rect(Rect2(THRUST_X + Vector2i(x, y), Vector2.ONE), COLOR_LIT)
	_draw_drum(THRUST_DRUMS[0], BIG_DRUM, _odometer(_tenths, 1), BIG_PITCH, BIG_BANDS,
			BIG_SEGMENTS, BIG_SIZE, _digit)
	_draw_drum(THRUST_DRUMS[1], BIG_DRUM, _odometer(_tenths, 0), BIG_PITCH, BIG_BANDS,
			BIG_SEGMENTS, BIG_SIZE, _digit)
	draw_rect(Rect2(THRUST_POINT), COLOR_LIT)


## The angle's odometer ("090", "-45") and the needle.
func _draw_angle() -> void:
	var magnitude := absf(_angle)
	# The hundreds drum carries a minus before its 0, and turns to it as the
	# needle passes below 0 degrees.
	var hundreds := _odometer(magnitude, 2)
	if _angle < 0.0:
		hundreds = -minf(magnitude, 1.0)
	_draw_drum(ANGLE_DRUMS[0], SMALL_DRUM, hundreds, SMALL_PITCH, SMALL_BANDS,
			SMALL_SEGMENTS, SMALL_SIZE, _sign_or_digit)
	_draw_drum(ANGLE_DRUMS[1], SMALL_DRUM, _odometer(magnitude, 1), SMALL_PITCH, SMALL_BANDS,
			SMALL_SEGMENTS, SMALL_SIZE, _digit)
	_draw_drum(ANGLE_DRUMS[2], SMALL_DRUM, _odometer(magnitude, 0), SMALL_PITCH, SMALL_BANDS,
			SMALL_SEGMENTS, SMALL_SIZE, _digit)
	_draw_needle()


## Where the drum of place `place` (0 ones, 1 tens...) of an odometer
## showing `value` stands: its number, between two while it turns. Like a
## real odometer, a drum turns only while every drum right of it goes from
## 9 to 0.
static func _odometer(value: float, place: int) -> float:
	var unit := pow(10.0, place)
	var turn := floorf(value / unit)
	var below := value - turn * unit
	if below > unit - 1.0:
		turn += below - (unit - 1.0)
	return turn


static func _digit(number: int) -> int:
	return DIGIT_SEGMENTS[posmod(number, 10)]


## The hundreds drum: a minus before its 0.
static func _sign_or_digit(number: int) -> int:
	return MINUS if number < 0 else _digit(number)


## A drum at `at` turned to `turn`: the number there facing out and the
## next one coming up from below as it grows. Each band of rows is shaded as
## the drum turns away; digits are clipped to the drum.
func _draw_drum(at: Vector2i, size: Vector2i, turn: float, pitch: int, bands: Array,
		segments: Array[Rect2i], glyph: Vector2i, symbol: Callable) -> void:
	var number := floori(turn)
	var turned := turn - number
	var top := floori((size.y - glyph.y) / 2.0)
	var left := floori((size.x - glyph.x) / 2.0)
	for band: Array in bands:
		var first: int = band[0]
		var rows: int = band[1]
		draw_rect(Rect2(at.x, at.y + first, size.x, rows), band[2])
		for step in range(-1, 3):
			var lit: int = symbol.call(number + step)
			var glyph_top := top + roundi((step - turned) * pitch)
			for s in segments.size():
				if (lit & (1 << s)) == 0:
					continue
				var rect := segments[s]
				var y0 := maxi(glyph_top + rect.position.y, first)
				var y1 := mini(glyph_top + rect.end.y, first + rows)
				if y1 > y0:
					draw_rect(Rect2(at.x + left + rect.position.x, at.y + y0, rect.size.x, y1 - y0),
							band[3])


## The needle from the dial's pivot the way the nozzle aims, its
## counterweight behind, on a brass hub.
func _draw_needle() -> void:
	var direction := Vector2.from_angle(-deg_to_rad(_angle))
	_line(direction, -NEEDLE_TAIL, -1, COLOR_NEEDLE_TAIL)
	_line(direction, 0, NEEDLE_LENGTH, COLOR_LIT)
	for offset: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		draw_rect(Rect2(DIAL_CENTER + offset, Vector2.ONE), COLOR_HUB)
	draw_rect(Rect2(DIAL_CENTER, Vector2.ONE), COLOR_PIVOT)


## The pixels along `direction` from `from` to `to` pixels out of the pivot.
func _line(direction: Vector2, from: int, to: int, color: Color) -> void:
	var samples := (to - from) * 3
	for i in samples + 1:
		var distance := lerpf(from, to, float(i) / samples)
		draw_rect(Rect2(Vector2(DIAL_CENTER) + (direction * distance).round(), Vector2.ONE), color)

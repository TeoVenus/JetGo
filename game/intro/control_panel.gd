class_name ControlPanel
extends Sprite2D
## The reactor's instrument panel on screen 1's wall (docs/ART.md, What the
## quake breaks), its six indicator lamps drawn over the sprite. Presentation
## only: the opening (intro.gd) sets its mood.
##
## CALM, under the title: one lamp lit at a time, stepping along the row.
## HAYWIRE, as the quake hits: lamps flicker on and off at random, fast.
## DARK, while the power is out: every lamp off. ALARM, on the emergency
## power and from then on: the whole row blinking together. Amber and yellow
## only: red means a hazard (docs/ART.md, Color roles).

enum Mood { CALM, HAYWIRE, DARK, ALARM }

## Each lamp's top left on the sprite (2x2 px, in its socket).
const LAMPS: Array[Vector2i] = [Vector2i(9, 28), Vector2i(18, 28), Vector2i(27, 28),
		Vector2i(36, 28), Vector2i(44, 28), Vector2i(53, 28)]
const LAMP_SIZE := Vector2(2, 2)
const AMBER := Color("feae34")
const YELLOW := Color("fee761")
## Seconds a lamp stays lit in the calm chase, between two flickers when
## haywire, and per half blink in the alarm.
const CHASE_STEP := 0.4
const FLICKER_STEP := 0.06
const BLINK_STEP := 0.5

var mood := Mood.ALARM:
	set(value):
		mood = value
		_clock = 0.0
		_step = 0
		_roll()
		queue_redraw()

var _clock := 0.0
var _step := 0
var _lit: Array[bool] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	centered = false
	_lit.resize(LAMPS.size())
	_roll()


func _process(delta: float) -> void:
	var step_time: float = {Mood.CALM: CHASE_STEP, Mood.HAYWIRE: FLICKER_STEP,
			Mood.DARK: INF, Mood.ALARM: BLINK_STEP}[mood]
	_clock += delta
	if _clock < step_time:
		return
	_clock -= step_time
	_step += 1
	_roll()
	queue_redraw()


## Which lamps are lit for the current step of the mood.
func _roll() -> void:
	for i in _lit.size():
		match mood:
			Mood.CALM:
				_lit[i] = i == _step % _lit.size()
			Mood.HAYWIRE:
				_lit[i] = _rng.randf() < 0.5
			Mood.DARK:
				_lit[i] = false
			Mood.ALARM:
				_lit[i] = _step % 2 == 0


func _draw() -> void:
	for i in LAMPS.size():
		if not _lit[i]:
			continue
		var color := YELLOW if mood == Mood.HAYWIRE and i % 2 == 0 else AMBER
		draw_rect(Rect2(Vector2(LAMPS[i]), LAMP_SIZE), color)

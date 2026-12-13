class_name Grit
extends Node2D
## Grit shaken off a platform (docs/ART.md, Effects): 1 px specks that slip
## off its ends and fall out of view. Presentation only: drawn in the world
## behind the platforms and in front of the wall, so a speck never covers a
## platform top, in the platform's own material colors.

## The game's gravity on a speck, px/s².
const GRAVITY := 420.0
## How long a speck falls before it is gone, s: past the bottom of any view.
const LIFETIME := 1.2
## Behind the platforms, the lamps' fixtures and the jetpack smoke.
const Z := -3

## The specks: [where, velocity, color, age].
var _specks: Array[Array] = []


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = Z
	z_as_relative = false


## Drops a speck at `at` with `velocity` px/s.
func drop(at: Vector2, velocity: Vector2, color: Color) -> void:
	_specks.append([at, velocity, color, 0.0])
	queue_redraw()


## How many specks are falling now.
func count() -> int:
	return _specks.size()


## Where each speck is now, oldest first.
func spots() -> Array[Vector2]:
	var at: Array[Vector2] = []
	for speck in _specks:
		at.append(speck[0])
	return at


func _process(delta: float) -> void:
	if _specks.is_empty():
		return
	for speck in _specks:
		speck[1] += Vector2(0.0, GRAVITY * delta)
		speck[0] += speck[1] * delta
		speck[3] += delta
	_specks = _specks.filter(func(speck: Array) -> bool: return speck[3] < LIFETIME)
	queue_redraw()


func _draw() -> void:
	for speck in _specks:
		var at: Vector2 = speck[0]
		draw_rect(Rect2(at.floor(), Vector2.ONE), speck[2])

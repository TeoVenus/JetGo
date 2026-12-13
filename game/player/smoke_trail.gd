class_name SmokeTrail
extends Node2D
## The jetpack's smoke along a flight (docs/ART.md, Effects): puffs left in
## the air where the nozzle passed, hanging there, drifting up a little and
## shrinking away, so the arc just flown stays on screen for a moment.
## Presentation only. Drawn in the world, never riding along with the worker,
## as whole-pixel shapes in palette colors, never a blend: each puff steps
## from a lit grey down to the wall's dark steel as it shrinks.

## How long a puff hangs, s.
const LIFETIME := 1.4
## How far a puff rises over its life, px.
const RISE := 4.0
## Width of a puff as it starts: one in the flame, and one after it, px.
const BIG := 6
const SMALL := 4
## Its colors, newest first, and the share of its life each lasts: lit for a
## moment by the flame, then the wall's steel, darker as it thins
## (docs/ART.md, Color roles: never a platform top).
const COLORS: Array[Color] = [Color("8b9bb4"), Color("5a6988"), Color("3a4466")]
const COLOR_ENDS: Array[float] = [0.1, 0.45, 1.0]
## Behind the worker, the platforms and the lamps' fixtures; in front of the
## light, the structure and the wall.
const Z := -2

## The puffs: [where it started, its starting width, its age in s].
var _puffs: Array[Array] = []


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = Z
	z_as_relative = false


## Leaves a puff at `at`, `big` while the flame burns.
func puff(at: Vector2, big: bool) -> void:
	_puffs.append([at.round(), BIG if big else SMALL, 0.0])
	queue_redraw()


## Clears the air at once.
func clear() -> void:
	_puffs.clear()
	queue_redraw()


## How many puffs hang now.
func count() -> int:
	return _puffs.size()


## Where each puff is now (its middle), oldest first.
func spots() -> Array[Vector2]:
	var at: Array[Vector2] = []
	for puff_ in _puffs:
		at.append(_spot(puff_))
	return at


func _process(delta: float) -> void:
	if _puffs.is_empty():
		return
	for puff_ in _puffs:
		puff_[2] += delta
	_puffs = _puffs.filter(func(puff_: Array) -> bool: return puff_[2] < LIFETIME)
	queue_redraw()


func _draw() -> void:
	for puff_ in _puffs:
		var life: float = puff_[2] / LIFETIME
		var width := ceili(puff_[1] * (1.0 - life))
		if width <= 0:
			continue
		var color := COLORS[-1]
		for i in COLORS.size():
			if life < COLOR_ENDS[i]:
				color = COLORS[i]
				break
		var corner := _spot(puff_) - Vector2(floori(width / 2.0), floori(width / 2.0))
		if width < 3:
			draw_rect(Rect2(corner, Vector2(width, width)), color)
			continue
		# A soft blob, not a box: the top and bottom rows a pixel shorter at
		# each end.
		draw_rect(Rect2(corner + Vector2(1, 0), Vector2(width - 2, 1)), color)
		draw_rect(Rect2(corner + Vector2(0, 1), Vector2(width, width - 2)), color)
		draw_rect(Rect2(corner + Vector2(1, width - 1), Vector2(width - 2, 1)), color)


func _spot(puff_: Array) -> Vector2:
	var at: Vector2 = puff_[0]
	return at - Vector2(0.0, floorf(RISE * puff_[2] / LIFETIME))

class_name SkyBirds
extends Node2D
## The far birds in the yard's sky (ending/sprites/sky_bird.png, one wingbeat
## of FLAPS frames per row, a row per size, nearest first): once the yard comes
## into view they flap and drift slowly away, a size smaller every
## SIZE_SECONDS, until they are gone. Each child Sprite2D is a bird, its
## frame in the scene its size at the start. Presentation only.

## Wingbeats, frames a second.
const FLAP_FPS := 6.0
## Frames in a wingbeat (a row of the sheet).
const FLAPS := 4
## How fast they drift, px a second: slowly, since they fly away from us
## more than across; each bird a little faster than the one before it.
const DRIFT := Vector2(1.5, -1.0)
const DRIFT_SPREAD := 0.3
## Seconds at a size before the next smaller one; past the smallest, gone.
const SIZE_SECONDS := 4.5

## Seconds since they set off; below 0 until the yard comes into view.
var _time := -1.0
var _birds: Array[Sprite2D] = []
var _starts: Array[Vector2] = []
var _sizes: Array[int] = []


func _ready() -> void:
	for child in get_children():
		if child is Sprite2D:
			var bird := child as Sprite2D
			_birds.append(bird)
			_starts.append(bird.position)
			_sizes.append(floori(float(bird.frame) / FLAPS))
	($OnScreen as VisibleOnScreenNotifier2D).screen_entered.connect(_set_off, CONNECT_ONE_SHOT)


func _set_off() -> void:
	_time = 0.0


func _process(delta: float) -> void:
	if _time < 0.0:
		return
	_time += delta
	for i in _birds.size():
		var bird := _birds[i]
		var size := _sizes[i] + int(_time / SIZE_SECONDS)
		if size >= bird.vframes:
			bird.visible = false
			continue
		var flap := int(_time * FLAP_FPS + i * 1.5) % FLAPS
		bird.frame = size * FLAPS + flap
		bird.position = (_starts[i] + DRIFT * (1.0 + DRIFT_SPREAD * i) * _time).round()

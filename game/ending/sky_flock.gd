class_name SkyFlock
extends Node2D
## Far birds wheeling slowly over the yard all through the ending, like crows
## over the ruins (ending/sprites/sky_bird.png, as SkyBirds: one wingbeat of
## FLAPS frames per row, a row per size, nearest first). Each child Sprite2D is
## a bird circling the spot it stands on in the scene, its frame there giving
## its size: a flat ellipse (we see the circle from the side), each bird with
## its own size of circle, speed and way round. They glide, and now and then
## beat their wings a few times. Presentation only.

## Wingbeats, frames a second, and how many in a burst.
const FLAP_FPS := 6.0
const FLAPS := 4
const BEATS := 2
## Seconds between bursts of wingbeats, for the first bird; each next one a
## little longer, so they never flap together.
const GLIDE_SECONDS := 3.5
const GLIDE_SPREAD := 0.9
## The circles: half their width, px, and how flat they are (height over
## width); seconds for a whole circle. Each bird's from these and its place
## in the flock, so the flock looks the same every time.
const RADIUS := 26.0
const RADIUS_SPREAD := 9.0
const FLATNESS := 0.3
const PERIOD := 16.0
const PERIOD_SPREAD := 2.5

var _time := 0.0
var _birds: Array[Sprite2D] = []
var _centres: Array[Vector2] = []
var _rows: Array[int] = []


func _ready() -> void:
	for child in get_children():
		if child is Sprite2D:
			var bird := child as Sprite2D
			_birds.append(bird)
			_centres.append(bird.position)
			_rows.append(floori(float(bird.frame) / FLAPS))
	_place()


func _process(delta: float) -> void:
	_time += delta
	_place()


func _place() -> void:
	for i in _birds.size():
		var bird := _birds[i]
		var radius := RADIUS + RADIUS_SPREAD * (i % 3)
		var period := PERIOD + PERIOD_SPREAD * i
		var way := 1.0 if i % 2 == 0 else -1.0
		var angle := way * TAU * _time / period + i * 1.7
		bird.position = (_centres[i] + Vector2(cos(angle) * radius,
				sin(angle) * radius * FLATNESS)).round()
		# Facing where it flies: along the circle's near half to one side,
		# back along the far half.
		bird.flip_h = -sin(angle) * way < 0.0
		bird.frame = _rows[i] * FLAPS + _flap(i)


## The frame in the wingbeat: gliding (0), or a burst of BEATS wingbeats at
## the start of every glide.
func _flap(i: int) -> int:
	var every := GLIDE_SECONDS + GLIDE_SPREAD * i
	var since := fmod(_time + i * 1.3, every)
	var beat_frames := since * FLAP_FPS
	if beat_frames >= BEATS * FLAPS:
		return 0
	return int(beat_frames) % FLAPS

@tool
class_name Reactor
extends Node2D
## The live reactor on Reactor Core screen 1: a big vessel sunk into the
## floor left of the start platform, its open top glowing. The node's
## position is the art's top-left corner. Its bodies are gameplay (see
## Player): the Vessel sheds the worker off and is never stood on, and
## falling into the Pool is the reactor fail. Everything else here is
## presentation and decides no rules:
## - The pool's light ripples out from the core: the glow colors cycled,
##   pixel for pixel, inside the opening only.
## - A hum that grows as the worker comes near, silent until the first input.
## - The reactor fail: he plunges on into the water and sinks, with a splash,
##   the pool flares, and his hard hat bobs up and floats on the surface
##   until the restart.
## Art and measures: docs/ART.md and art_source/reactor/reactor.md.

const TEXTURE: Texture2D = preload("res://reactor/sprites/reactor.png")
## The worker's idle frame: the hard hat that floats up is cut from it (the
## same crop the explosion uses, art_source/player/worker_explode.py).
const WORKER_IDLE: Texture2D = preload("res://player/sprites/worker_idle.png")
const HAT_REGION := Rect2(15, 16, 20, 10)

## The reactor glow colors, darkest first (docs/ART.md, color roles).
const GLOW: Array[Color] = [Color("124e89"), Color("0099db"), Color("2ce8f5")]
## The splash's brightest drops.
const SPLASH_WHITE := Color("ffffff")

## The pool opening in the art, an ellipse: only glow pixels inside it
## ripple (the control box's screen lower down keeps still).
const POOL_CENTER := Vector2(98, 50)
const POOL_RADII := Vector2(58, 37)
## Where the rings start from: the core at the bottom of the pool.
const CORE := Vector2(98, 62)
## One ripple cycle: frames and seconds per frame.
const RIPPLE_FRAMES := 8
const RIPPLE_FRAME_TIME := 0.12
## Distance between two rings, in pool radii, and the share of it that is
## lit one step brighter.
const RING_SPACING := 0.5
const RING_WIDTH := 0.3

## The distance (from the worker's middle to the pool's middle) where the
## hum is loudest (tuning, Audio: under every gameplay sound) and where it
## dies out.
const HUM_NEAR := 60.0
const HUM_FAR := 420.0
## Quieter than this is off.
const HUM_SILENT_DB := -60.0

## Where the worker goes under: a line across the middle of the water, in
## the art's pixels. The splash rises from it.
const WATERLINE_Y := 56.0
## How far in from the opening's sides he stays as he plunges, so he never
## draws over the rim.
const POOL_MARGIN := 14.0
## His speed down into the water (px/s), at least, and how fast the water
## slows him once he is under it.
const PLUNGE_MIN_SPEED := 160.0
const SINK_SPEED := 110.0
## How fast he slides toward the middle of the opening, px/s.
const PLUNGE_SLIDE_SPEED := 120.0
## The splash: drops, their speeds (px/s) and gravity.
const SPLASH_DROPS := 30
const SPLASH_UP := Vector2(150.0, 280.0)
const SPLASH_SIDE := 80.0
const SPLASH_GRAVITY := 700.0
## Seconds the pool flares bright after the splash, flickering.
const FLARE_TIME := 0.7
const FLARE_FLICKER := 0.06
## The hard hat: seconds after the worker's hands go under it surfaces, how
## fast it rises, how deep it floats (rows under the waterline) and its bob.
const HAT_DELAY := 0.15
const HAT_RISE_SPEED := 40.0
const HAT_FLOAT_DEPTH := 3.0
const HAT_BOB_PERIOD := 0.9

## The reactor's shapes for the reach overlay's flight preview
## (addons/level_reach/reach_sim.gd), which flies against rectangles, in the
## art's pixels: the pool's opening (the Pool body), and each half of the rim
## (the Vessel body) as two steps down its slope, the left ones shedding the
## worker off to the left, the right ones to the right. The right slope
## pushes back with RIM_SLOPE_NORMAL (mirrored on the left).
const PREVIEW_POOL := Rect2(42, 20, 113, 220)
const PREVIEW_RIMS_LEFT: Array[Rect2] = [Rect2(0, 46, 21, 194), Rect2(21, 30, 21, 210)]
const PREVIEW_RIMS_RIGHT: Array[Rect2] = [Rect2(155, 30, 21, 210), Rect2(176, 46, 20, 194)]
const RIM_SLOPE_NORMAL := Vector2(0.6, -0.8)

enum Plunge { NONE, FALLING, SINKING }


## One drop of the splash.
class Drop:
	var position: Vector2
	var velocity: Vector2
	var color: Color
	var size: Vector2

	func _init(at: Vector2, speed: Vector2, drop_color: Color, drop_size: Vector2) -> void:
		position = at
		velocity = speed
		color = drop_color
		size = drop_size


## The ripple's frames, then the same frames flared one step brighter.
var _frames: Array[ImageTexture] = []
var _frame := 0
var _player: Player

var _plunge := Plunge.NONE
## The worker's feet in this node's pixels, his speed, the frame he plunges
## in and which way he faces.
var _feet := Vector2.ZERO
var _speed := 0.0
var _worker_frame: Texture2D
var _faces_left := false
## Seconds since the splash, and since he was all under; negative before.
var _since_splash := -1.0
var _since_under := -1.0
var _drops: Array[Drop] = []

@onready var _hum: AudioStreamPlayer = $Hum
@onready var _plunge_sound: AudioStreamPlayer = $PlungeSound


func _ready() -> void:
	_build_frames()
	if Engine.is_editor_hint():
		return
	_hum.volume_db = HUM_SILENT_DB
	_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if _player != null:
		_player.failed.connect(_on_player_failed)
	if AudioGate.is_open:
		_hum.play()
	else:
		AudioGate.opened.connect(_hum.play)


func _exit_tree() -> void:
	# Out of play (its section left): never started by the gate after this.
	if not Engine.is_editor_hint() and AudioGate.opened.is_connected(_hum.play):
		AudioGate.opened.disconnect(_hum.play)


func _process(delta: float) -> void:
	var frame := int(Time.get_ticks_msec() / (RIPPLE_FRAME_TIME * 1000.0)) % RIPPLE_FRAMES
	if _flared():
		frame += RIPPLE_FRAMES
	if frame != _frame:
		_frame = frame
		queue_redraw()
	if Engine.is_editor_hint():
		return
	_update_hum()
	if _plunge != Plunge.NONE:
		_update_plunge(delta)


## The shapes for the reach overlay's flight preview, in the parent's (the
## level's) pixels: [{rect, fail, shed}] (see ReachSim.Box), the pool first.
func preview_boxes() -> Array[Dictionary]:
	var boxes: Array[Dictionary] = [
			{"rect": Rect2(PREVIEW_POOL.position + position, PREVIEW_POOL.size),
			"fail": "reactor", "shed": 0.0}]
	for rim in PREVIEW_RIMS_LEFT:
		boxes.append({"rect": Rect2(rim.position + position, rim.size), "fail": "", "shed": -1.0})
	for rim in PREVIEW_RIMS_RIGHT:
		boxes.append({"rect": Rect2(rim.position + position, rim.size), "fail": "", "shed": 1.0})
	return boxes


## The pool's middle in global coordinates, where the hum comes from.
func pool_center() -> Vector2:
	return to_global(POOL_CENTER)


## The hum's loudness for the worker's middle `distance` px from the pool's
## middle: `loud_db` within HUM_NEAR, fading out at HUM_FAR.
static func hum_volume_db(distance: float, loud_db: float) -> float:
	var closeness := clampf((HUM_FAR - distance) / (HUM_FAR - HUM_NEAR), 0.0, 1.0)
	if closeness <= 0.0:
		return HUM_SILENT_DB
	return maxf(loud_db + linear_to_db(closeness * closeness), HUM_SILENT_DB)


func _update_hum() -> void:
	if _player == null:
		return
	_hum.volume_db = hum_volume_db(_player.global_position.distance_to(pool_center()),
			Tuning.current().reactor_hum_volume)


func _on_player_failed(kind: StringName) -> void:
	if kind != &"reactor":
		return
	var sprite := _player.get_node(^"Sprite") as AnimatedSprite2D
	_worker_frame = sprite.sprite_frames.get_frame_texture(&"fall", 0)
	_faces_left = sprite.scale.x < 0.0
	_feet = to_local(_player.global_position + Vector2(0.0, Player.SIZE.y / 2.0)).round()
	_speed = maxf(_player.fail_velocity.y, PLUNGE_MIN_SPEED)
	_since_splash = -1.0
	_since_under = -1.0
	_drops.clear()
	_plunge = Plunge.FALLING


func _update_plunge(delta: float) -> void:
	if _player.state != Player.State.DEAD:
		# Restarted: the pool is calm again.
		_plunge = Plunge.NONE
		_drops.clear()
		_since_splash = -1.0
		_since_under = -1.0
		queue_redraw()
		return
	var left := POOL_CENTER.x - POOL_RADII.x + POOL_MARGIN
	var right := POOL_CENTER.x + POOL_RADII.x - POOL_MARGIN
	_feet.x = move_toward(_feet.x, clampf(_feet.x, left, right), PLUNGE_SLIDE_SPEED * delta)
	_feet.y += (_speed if _plunge == Plunge.FALLING else SINK_SPEED) * delta
	if _plunge == Plunge.FALLING and _feet.y >= WATERLINE_Y:
		_plunge = Plunge.SINKING
		_splash()
	if _since_splash >= 0.0:
		_since_splash += delta
	if _since_under >= 0.0:
		_since_under += delta
	elif _feet.y - Player.SPRITE_PIVOT.y >= WATERLINE_Y:
		_since_under = 0.0
	for drop in _drops:
		drop.velocity.y += SPLASH_GRAVITY * delta
		drop.position += drop.velocity * delta
	# A drop is gone once it falls back into the water.
	_drops = _drops.filter(func(drop: Drop) -> bool:
		return drop.position.y <= WATERLINE_Y or drop.velocity.y < 0.0)
	queue_redraw()


func _splash() -> void:
	_since_splash = 0.0
	_plunge_sound.volume_db = Tuning.current().reactor_plunge_volume
	_plunge_sound.play()
	# Random drops: presentation only, never gameplay (CLAUDE.md).
	var colors: Array[Color] = [GLOW[1], GLOW[2], GLOW[2], SPLASH_WHITE]
	for i in SPLASH_DROPS:
		var velocity := Vector2(randf_range(-SPLASH_SIDE, SPLASH_SIDE),
				-randf_range(SPLASH_UP.x, SPLASH_UP.y))
		# Every third drop is a big one.
		var size := Vector2(2, 2) if i % 3 == 0 else Vector2.ONE
		_drops.append(Drop.new(Vector2(_feet.x + randf_range(-6.0, 6.0), WATERLINE_Y),
				velocity, colors[i % colors.size()], size))


func _flared() -> bool:
	if _since_splash < 0.0 or _since_splash > FLARE_TIME:
		return false
	# Flickers, steady at first, then on less and less as it dies down.
	var step := int(_since_splash / FLARE_FLICKER)
	return step % 2 == 0 or _since_splash < FLARE_TIME * 0.4


func _draw() -> void:
	if _frames.is_empty():
		return
	draw_texture(_frames[_frame], Vector2.ZERO)
	if _plunge == Plunge.NONE:
		return
	_draw_worker()
	_draw_hat()
	for drop in _drops:
		draw_rect(Rect2(drop.position.round(), drop.size), drop.color)


## The worker in his falling pose, cut off at the waterline as he goes under.
func _draw_worker() -> void:
	var size := _worker_frame.get_size()
	var top := _feet.y - Player.SPRITE_PIVOT.y
	var rows := minf(size.y, WATERLINE_Y - top)
	if rows <= 0.0:
		return
	var x := _feet.x - Player.SPRITE_PIVOT.x
	var source := Rect2(0.0, 0.0, size.x, rows)
	if _faces_left:
		# Mirrored around the feet column, one pixel over like the sprite.
		draw_set_transform(Vector2(_feet.x * 2.0 + 1.0, 0.0), 0.0, Vector2(-1.0, 1.0))
	draw_texture_rect_region(_worker_frame, Rect2(Vector2(x, top).round(), source.size), source)
	draw_set_transform(Vector2.ZERO)


## The hard hat coming up from where he went under, then floating with a bob.
func _draw_hat() -> void:
	var surfaced := _since_under - HAT_DELAY
	if _since_under < 0.0 or surfaced < 0.0:
		return
	var float_top := WATERLINE_Y + HAT_FLOAT_DEPTH - HAT_REGION.size.y
	var top := maxf(WATERLINE_Y + 2.0 - surfaced * HAT_RISE_SPEED, float_top)
	if top <= float_top:
		top += roundf(sin(surfaced * TAU / HAT_BOB_PERIOD))
	var rows := minf(HAT_REGION.size.y, WATERLINE_Y + HAT_FLOAT_DEPTH - top)
	if rows <= 0.0:
		return
	var at := Vector2(_feet.x - HAT_REGION.size.x / 2.0, top).round()
	var source := Rect2(HAT_REGION.position, Vector2(HAT_REGION.size.x, rows))
	draw_texture_rect_region(WORKER_IDLE, Rect2(at, source.size), source)


## The ripple frames: in each, the glow pixels on a ring one step brighter,
## the rings moving out from the core. Then the same frames flared: the
## pool's darkest blue lit up too, so the rings and the core still read.
func _build_frames() -> void:
	_frames.clear()
	var source := TEXTURE.get_image()
	if source.is_compressed():
		source.decompress()
	var glow_steps := {}
	for step in GLOW.size():
		glow_steps[GLOW[step].to_rgba32()] = step
	var pool: Array[Vector2i] = []
	var steps: PackedInt32Array = []
	var rings: PackedFloat32Array = []
	for y in source.get_height():
		for x in source.get_width():
			var offset := (Vector2(x, y) - POOL_CENTER) / POOL_RADII
			if offset.length_squared() > 1.0:
				continue
			var step: int = glow_steps.get(source.get_pixel(x, y).to_rgba32(), -1)
			if step < 0:
				continue
			pool.append(Vector2i(x, y))
			steps.append(step)
			rings.append(((Vector2(x, y) - CORE) / POOL_RADII).length() / RING_SPACING)
	for flare in 2:
		for f in RIPPLE_FRAMES:
			var image := source.duplicate() as Image
			for i in pool.size():
				var lit := fposmod(rings[i] - float(f) / RIPPLE_FRAMES, 1.0) < RING_WIDTH
				var step := steps[i] + int(lit)
				if flare == 1 and steps[i] == 0:
					step += 1
				step = mini(step, GLOW.size() - 1)
				image.set_pixelv(pool[i], GLOW[step])
			_frames.append(ImageTexture.create_from_image(image))

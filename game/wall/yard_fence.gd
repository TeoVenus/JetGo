@tool
class_name YardFence
extends Wall
## Screen 7's right screen wall: below the dock floor the hall's coil column
## like every wall, above it, out in the yard, the plant's live perimeter
## fence (docs/ART.md, Electrified screen walls; art_source/wall/fence.md).
## It kills like any wall until the climb is over: then open() cuts its power
## (the arcs and red clamps die), the coil column goes like the other walls,
## and the fence, a gate seen edge-on, swings open away from the viewer so
## the worker walks out into the yard (main.gd).

signal opened

const FENCE: Texture2D = preload("res://wall/sprites/fence_right.png")
## The fence's arcs: ARC_FRAMES frames of FENCE_ARC_WIDTH, the fence's right
## edge on theirs, sparks reaching into the room.
const FENCE_ARCS: Texture2D = preload("res://wall/sprites/fence_arcs_right.png")
const FENCE_ARC_WIDTH := 20
## The dead fence, then the gate swinging open (frames left to right).
const GATE: Texture2D = preload("res://wall/sprites/fence_gate_right.png")
const GATE_FRAMES := 9
## Where the fence sits in a gate frame, from the frame's left.
const GATE_FENCE_X := 4
## Seconds between the power going off and the gate starting to swing, and
## the swing's frames a second.
const POWER_OFF_PAUSE := 0.4
const GATE_FPS := 10.0
## Where the high voltage sign is bolted on the post, from the fence's top
## left: between two insulators.
const SIGN_AT := Vector2(4, 89)

## Where the dock floor's top crosses the wall, px down from its top: the
## fence stands on it, the coil column runs on below it.
@export var ground_y := 148:
	set(value):
		ground_y = value
		queue_redraw()

var _open := false
var _gate: Sprite2D


## Cuts the power and swings the gate open; `opened` comes when the way is
## clear. Nothing on this wall kills any more.
func open() -> void:
	if _open:
		return
	_open = true
	deadly = false
	for child in get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).set_deferred(&"disabled", true)
	set_process(false)
	_gate = Sprite2D.new()
	_gate.name = "Gate"
	_gate.texture = GATE
	_gate.hframes = GATE_FRAMES
	_gate.centered = false
	_gate.position = Vector2(-GATE_FENCE_X, ground_y - FENCE.get_height())
	add_child(_gate)
	queue_redraw()
	var swing := create_tween()
	swing.tween_interval(POWER_OFF_PAUSE)
	swing.tween_property(_gate, ^"frame", GATE_FRAMES - 1, (GATE_FRAMES - 1) / GATE_FPS)
	swing.tween_callback(opened.emit)


## Whether open() has been called.
func is_open() -> bool:
	return _open


func _draw() -> void:
	if _open:
		return
	var fence_top := ground_y - FENCE.get_height()
	_draw_tiled(COLUMN_RIGHT, 0, 0.0, size.x, ground_y)
	draw_texture(FENCE, Vector2(0, fence_top))
	draw_texture(SIGN_HIGH_VOLTAGE, Vector2(0, fence_top) + SIGN_AT)
	_draw_tiled(ARCS_RIGHT, _arc_frame * ARC_SIZE.x, size.x - ARC_SIZE.x, ARC_SIZE.x, ground_y)
	var height := FENCE.get_height()
	draw_texture_rect_region(FENCE_ARCS,
			Rect2(size.x - FENCE_ARC_WIDTH, fence_top, FENCE_ARC_WIDTH, height),
			Rect2(_arc_frame * FENCE_ARC_WIDTH, 0, FENCE_ARC_WIDTH, height))

@tool
class_name Elevator
extends Node2D
## The section elevator (see docs/GDD.md, Between sections): a cabin on the
## top platform of a section. When the worker lands there, the rules node
## (main.gd) walks him in, closes the doors and sends the cabin up, then moves
## on to the next section, where another cabin comes up beside the start
## platform and he walks out onto it, so the ride is one climb. Presentation
## only: it never collides and decides nothing.
##
## The node's position is the middle of the cabin's floor, level with the
## platform's top. The elevator sits a layer back, in front of the background
## and behind the platforms and the worker, its cable behind the cabin. Only
## while it holds the worker (he stands inside as the doors move) does the
## cabin come forward, its frame and doors (the Front child, one z step up)
## in front of him, so the doors shut and open on him.
## Greybox look: plain steel in background and platform values.

## The cabin, outside, and the door opening in its front.
const SIZE := Vector2(56, 64)
const OPENING := Vector2(40, 52)
## The floor slab under the cabin, below its floor line.
const FLOOR_DEPTH := 4.0

const COLOR_INSIDE := Color("181425")
const COLOR_FRAME := Color("5a6988")
const COLOR_FRAME_LIGHT := Color("8b9bb4")
const COLOR_DOOR := Color("3a4466")
const COLOR_DOOR_LINE := Color("262b44")
const COLOR_CABLE := Color("3a4466")
## How far the cable reaches from where the cabin stops: past any view.
const CABLE_LENGTH := 800.0
## The cabin's layer, behind the platforms and the worker, and its layer
## while it holds him.
const BACK_Z := -2
const HOLD_Z := 0
## The cable's layer, fixed (it does not follow the cabin): behind the cabin.
const CABLE_Z := -4

## How far the doors are open: 1 open, 0 shut.
@export_range(0.0, 1.0, 0.01) var doors_open := 1.0:
	set(value):
		doors_open = value
		if is_node_ready():
			_front.queue_redraw()
## Whether the cable also runs down from where the cabin stops, out of the
## bottom of the view: for a cabin that comes up from below.
@export var cable_below := false:
	set(value):
		cable_below = value
		if is_node_ready():
			_cable.queue_redraw()

@onready var _front: Node2D = $Front
## The cable stays where it hangs while the cabin moves along it.
var _cable := Node2D.new()
var _floor := Node2D.new()


func _ready() -> void:
	z_index = BACK_Z
	_front.draw.connect(_draw_front)
	_cable.name = "Cable"
	_cable.top_level = true
	_cable.z_as_relative = false
	_cable.z_index = CABLE_Z
	_cable.draw.connect(_draw_cable)
	add_child(_cable)
	_cable.global_position = global_position
	_floor.name = "Floor"
	_floor.z_index = -1
	_floor.draw.connect(_draw_floor)
	add_child(_floor)


## Brings the cabin forward so its doors move in front of the worker inside
## (true), or sends it back behind him (false).
func hold_worker(holding: bool) -> void:
	z_index = HOLD_Z if holding else BACK_Z


## Whether the cabin is forward, holding the worker.
func holds_worker() -> bool:
	return z_index == HOLD_Z


## Where the worker stands inside, global x: the middle of the door.
func door_x() -> float:
	return global_position.x


## Slides the doors shut over `seconds`.
func close_doors(seconds: float) -> void:
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, ^"doors_open", 0.0, seconds)
	await tween.finished


## Slides the doors open over `seconds`.
func open_doors(seconds: float) -> void:
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, ^"doors_open", 1.0, seconds)
	await tween.finished


## Brings the cabin up to where it stands from `distance` pixels below, over
## `seconds`, slowing to a stop.
func arrive(distance: float, seconds: float) -> void:
	var floor_y := position.y
	position.y += distance
	hold_worker(false)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, ^"position:y", floor_y, seconds) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tween.finished


## Pulls the cabin up `distance` pixels over `seconds`, slow at first.
func rise(distance: float, seconds: float) -> void:
	hold_worker(false)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, ^"position:y", position.y - distance, seconds) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished


func _draw() -> void:
	# The inside, seen through the door, behind the worker.
	draw_rect(_opening(), COLOR_INSIDE)


func _draw_cable() -> void:
	var bottom := CABLE_LENGTH if cable_below else 0.0
	_cable.draw_rect(Rect2(-1, -CABLE_LENGTH, 2, CABLE_LENGTH + bottom), COLOR_CABLE)


## The slab the worker stands on inside, lit on top.
func _draw_floor() -> void:
	_floor.draw_rect(Rect2(-SIZE.x / 2.0, 0, SIZE.x, FLOOR_DEPTH), COLOR_FRAME)
	_floor.draw_rect(Rect2(-SIZE.x / 2.0, 0, SIZE.x, 1), COLOR_FRAME_LIGHT)


func _draw_front() -> void:
	var cabin := Rect2(-SIZE.x / 2.0, -SIZE.y, SIZE.x, SIZE.y)
	var opening := _opening()
	# The frame around the opening, lit from the top left.
	for part: Rect2 in [
			Rect2(cabin.position, Vector2(cabin.size.x, opening.position.y - cabin.position.y)),
			Rect2(cabin.position.x, opening.position.y, opening.position.x - cabin.position.x, opening.size.y),
			Rect2(opening.end.x, opening.position.y, cabin.end.x - opening.end.x, opening.size.y)]:
		_front.draw_rect(part, COLOR_FRAME)
	_front.draw_rect(Rect2(cabin.position, Vector2(cabin.size.x, 1)), COLOR_FRAME_LIGHT)
	_front.draw_rect(Rect2(cabin.position, Vector2(1, cabin.size.y)), COLOR_FRAME_LIGHT)
	# Two doors sliding in from the sides of the opening.
	var half := floorf(opening.size.x / 2.0 * (1.0 - doors_open))
	if half >= 1.0:
		for door: Rect2 in [
				Rect2(opening.position, Vector2(half, opening.size.y)),
				Rect2(opening.end.x - half, opening.position.y, half, opening.size.y)]:
			_front.draw_rect(door, COLOR_DOOR)
			_front.draw_rect(Rect2(door.position.x, door.position.y + 8, door.size.x, 1), COLOR_DOOR_LINE)
	if doors_open <= 0.0:
		# The seam where the shut doors meet.
		_front.draw_rect(Rect2(opening.get_center().x - 1, opening.position.y, 2, opening.size.y),
				COLOR_DOOR_LINE)


## The door opening, from the floor up, centered.
func _opening() -> Rect2:
	return Rect2(-OPENING.x / 2.0, -OPENING.y, OPENING.x, OPENING.y)

@tool
class_name Platform
extends StaticBody2D
## Greybox platform: a solid rectangle whose top edge the player lands on.
## Its sides and underside bounce the player off, unless it is deadly (the
## screen walls, later electrified platforms): then any touch is a fail.
## The node's position is the rectangle's top-left corner. Resize it with
## `size` in the inspector; the collision shape follows.

const COLOR_TOP := Color("c0cbdc")
const COLOR_BODY := Color("5a6988")
const COLOR_EXIT := Color("63c74d")
## Hazard warning color, so deadly surfaces never look like safe platforms.
const COLOR_DEADLY := Color("e43b44")

@export var size := Vector2(48, 16):
	set(value):
		size = value.round()
		_update_shape()
		queue_redraw()

## The level's exit: landing here clears the level. One per level.
@export var exit := false:
	set(value):
		exit = value
		queue_redraw()

## Kills on any touch (a wall splat) instead of bouncing the player off.
@export var deadly := false:
	set(value):
		deadly = value
		queue_redraw()

@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_update_shape()


func _update_shape() -> void:
	if not is_node_ready():
		return
	# The shape is local to each scene instance (resource_local_to_scene), so
	# resizing one platform never changes another.
	var shape := _collision.shape as RectangleShape2D
	shape.size = size
	_collision.position = size / 2


func _draw() -> void:
	if deadly:
		draw_rect(Rect2(Vector2.ZERO, size), COLOR_DEADLY)
		return
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BODY)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 2)), COLOR_EXIT if exit else COLOR_TOP)

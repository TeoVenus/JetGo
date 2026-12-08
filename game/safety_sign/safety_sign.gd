@tool
class_name SafetySign
extends Sprite2D
## A safety sign bolted to the back wall (docs/ART.md, Safety signs), backing
## up a level's lesson the way 80s factory signs would. Placed in a level
## where it shows while the worker stands on the level's start, and drawn
## there in the editor. In the game the back wall carries it
## (SectionWall.lay_out), so it scrolls with the wall like the hatches and
## vents, and this node only marks the spot. Decoration only: it never
## collides.


## A big poster (NOTICE, CAUTION): no view ever shows two. Off for a small
## hazard plate, which may show beside one.
@export var poster := true


func _init() -> void:
	centered = false


func _ready() -> void:
	if not Engine.is_editor_hint():
		visible = false


## Where it is drawn in its level, in level coordinates.
func rect() -> Rect2:
	return Rect2(position, texture.get_size() if texture != null else Vector2.ZERO)

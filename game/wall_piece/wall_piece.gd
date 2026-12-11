@tool
class_name WallPiece
extends Sprite2D
## A picture hung on a section's back wall at one spot (a safety sign, the
## Loading Bay's crane hook, see docs/ART.md). Placed in a level where it
## shows while the worker stands on the level's start, and drawn there in the
## editor. In the game the back wall carries it (SectionWall.lay_out), so it
## scrolls with the wall like the hatches and vents, no wall feature is laid
## under it, and this node only marks the spot. Decoration only: it never
## collides.

## Hangs from out of sight above (the crane hook's chain): its top never
## shows in any view the camera rests on, so it never ends in mid-air.
@export var hangs_from_above := false


func _init() -> void:
	centered = false


func _ready() -> void:
	if not Engine.is_editor_hint():
		visible = false


## Where it is drawn in its level, in level coordinates.
func rect() -> Rect2:
	return Rect2(position, texture.get_size() if texture != null else Vector2.ZERO)

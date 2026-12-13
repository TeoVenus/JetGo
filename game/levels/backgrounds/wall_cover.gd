@tool
class_name WallCover
extends Sprite2D
## A level's own picture in front of the section's back wall, fixed to the
## level rather than hung on the wall (the Loading Bay's closed dock bays,
## lined up with the dock floor, see docs/ART.md). The back wall keeps its
## features out from behind it in every view the camera rests on, as it does
## for platforms (SectionWall.lay_out), so no lamp or plate ever peeks out
## from behind its edge as the wall scrolls. Decoration only: it never
## collides.


func _init() -> void:
	centered = false


## Where it is drawn in its level, in level coordinates.
func drawn_rect() -> Rect2:
	return Rect2(position, texture.get_size() if texture != null else Vector2.ZERO)

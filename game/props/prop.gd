@tool
class_name Prop
extends Sprite2D
## A quiet thing standing in a level, where it would really be in that room
## of the plant: a toolbox on a catwalk, a chair on the computer room's raised
## floor, crates on a dock ledge (see docs/ART.md, Props). Placed by the
## middle of its bottom row, on the top of the platform it stands on. Drawn
## behind the worker and the platforms, in front of the back wall, in the
## section's background values, so it never reads as something to stand on.
## Decoration only: it never collides.

## Behind the platforms and the worker, in front of the elevator's back.
const Z := -1


func _init() -> void:
	centered = false
	z_index = Z
	texture_changed.connect(_stand)


func _ready() -> void:
	_stand()


## Puts the middle of the bottom row on the node's position.
func _stand() -> void:
	if texture != null:
		offset = Vector2(-floorf(texture.get_width() / 2.0), -texture.get_height())

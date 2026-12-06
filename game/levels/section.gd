class_name Section
extends Resource
## One section of the factory (see docs/GDD.md, World): its screens, the
## levels of one climb, bottom to top, and the tiles of its back wall. Each
## section is its own climb: the rules node (main.gd) builds one section at a
## time and moves on to the next when the worker lands on its top.

## The section's name, as the HUD and the docs give it.
@export var title := ""
## The screens of the climb, bottom to top.
@export var levels: Array[PackedScene] = []
## The back wall's tiles (see levels/backgrounds/section_wall.gd).
@export var wall_tiles: TileSet
## Optional layer between the back wall and the platforms, for depth: a
## scene whose root is a Parallax2D (e.g. levels/backgrounds/reactor_core_frame.tscn).
@export var mid_layer: PackedScene

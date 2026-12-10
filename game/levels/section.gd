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
## The back wall's tiles (see levels/backgrounds/section_wall.gd): one atlas
## source per floor, bottom first, each floor starting at the next
## checkpoint.
@export var wall_tiles: TileSet
## The concrete slab drawn across the wall where one floor meets the next.
## Unused with a single floor.
@export var floor_slab: Texture2D
## The section's music bed (docs/AUDIO.md, Music): a slow, quiet loop under
## the ambience for the whole climb of the section; none for silence.
@export var music: AudioStream

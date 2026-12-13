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
## source, the plain tile and the features.
@export var wall_tiles: TileSet
## The structure between the back wall and the platforms (see docs/ART.md,
## Structure): a sheet as wide as the view that repeats top to bottom with no
## seam, scrolling faster than the wall and slower than the levels, for
## depth. None for no structure.
@export var structure: Texture2D
## The section's music bed (docs/AUDIO.md, Music): a slow, quiet loop under
## the ambience for the whole climb of the section; none for silence.
@export var music: AudioStream

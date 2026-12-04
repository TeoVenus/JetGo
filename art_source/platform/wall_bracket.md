# Wall bracket (Reactor Core)

A dark steel truss beam that bolts a platform to a screen wall, drawn behind the platform so the bridges are held up by something. Background values only (never brighter than `5a6988`), so it never reads as a place to stand. Built into `game/platform/wall_bracket.png` (a 33 px truss piece and the 15 px wall plate) by `wall_bracket.py`; `game/platform/platform.gd` repeats the truss from the wall to under the platform and mirrors it for the left wall.

- Tool: `create_image_pro`, 128x32, transparent, 10 generations, 4 candidates; candidate 0 kept as `wall_bracket_pixellab.png`.
- Job / image id: `da1287c6-41fd-4fc1-8cf1-a7a76e757f30` (asset `8a67f864-bb24-51e5-80bc-6537420c4f86`).
- Style image: the former level 1 background, `art_source/backgrounds/reactor_core_01.png`, `style_copy` outline, detail, shading.
- Palette: `181425 262b44 3a4466 5a6988 3e2731 733e39 124e89` (background near machinery and rust roles).
- Prompt:

> 16-bit pixel art side-view game background prop, 128x32: a long straight horizontal steel truss girder seen exactly from the side, 16 px tall, running across the whole width at the vertical center: a top chord and a bottom chord (flat steel bars) joined by a zigzag of diagonal steel bars making open triangles, evenly repeating every 16 px, bolts at the joints, the open triangles see-through (transparent). At the right end a heavy vertical steel wall mounting plate, 8 px wide and the full 32 px tall, with four big bolts, where the girder is bolted to the wall. Dark, old and grimy like the background: dark blue-grey steel, rust streaks, a faint cyan glint on the lower edges from a glow below. It is a background structure, darker than everything in the foreground. Flat shading with 2-3 tones, no outline, transparent background, no text.

It came out 31 px tall with a triangle every 33 px, not 16; both work.

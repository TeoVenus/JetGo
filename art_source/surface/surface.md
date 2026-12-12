# The surface (screen 7's sky)

`game/levels/backgrounds/surface.png`, 640x336, the `Sky` sprite in `game/levels/level_28.tscn` (its bottom row on the yard's ground line, at y 80).

## Source

`surface_pixellab.png`: `create_image_pro`, 640x360, `no_background=false`, 25 generations, 1 candidate, job `0e80f46b-6844-4783-a7f9-a851771fb517`. Style image: `../backgrounds/reactor_core_01.png`, `style_copy` outline, detail, shading. Palette: `181425 262b44 3a4466 5a6988 68386c b55088 f6757a 3e2731 733e39 b86f50 d77643 e4a672 ead4aa` (no flame or UI yellows, no platform steel, no red, no green). Every pixel came back on it.

Prompt: "16-bit pixel art side-view game background, 640x360, seen exactly from the side: the open sky above a nuclear power plant's yard at golden hour, the moment a worker climbs out of the collapsing underground factory. The bottom edge of the image is the flat horizon line at ground level, nothing below it. Along the bottom left half, the far-off factory skyline in dark warm silhouette: blocky 1980s plant buildings, a squat cooling tower, short smokestacks, a broken gantry, some roofs caved in, thick columns of dust and smoke drifting up from the collapsing buildings and glowing orange where the low sun shines through them. The low golden sun sits just above the horizon on the left, partly behind the buildings, with a soft warm glow around it. The sky is a warm gradient: pale golden cream near the horizon, through orange and warm rose, to dusky purple and deep blue at the top. Long thin flat clouds lit gold and pink from below. Three tiny dark birds. The right half of the bottom edge is empty open ground line and sky, no buildings there. Calm, warm, hopeful, relief after a long climb, comic 80s industrial pixel art, chunky readable shapes, flat shading with 2-3 tones per surface, no dithering noise, no outlines on the sky, no text, no characters."

## The sky above

During the ending's camera rise the view climbs 128 px above the picture. `build_sky_top.py` (usage at its top) draws that strip, `game/levels/backgrounds/surface_top.png`, 640x128, the `Sky/SkyTop` sprite at y -128 over the picture: the picture's top band `3a4466` stepping up into `262b44` around row 64 on an edge as ragged as the picture's own band edges, with flat clouds of stacked stepped strips (`68386c` low, `3a4466` high), so the seam with the picture does not show.

## Changes

- A stray tilted panel with a ladder at x 459-507, y 310-335 (where the shaft's mouth is) painted out with the sky from 4 px left of it, row by row.
- The three birds (x 547-573, y 215-232) painted out with the sky beside them, row by row: they fly away in the ending as sprites (`art_source/ending/sky_life.md`).
- The dark ground band (rows 336-359) cropped off: the yard's ground is a platform, and over the shaft's mouth the shaft wall shows.

The tall chimney is not in it: it falls in the ending, so it is a separate sprite. In the game the sky is shown mirrored and cut to the yard right of the Loading Bay's open dock door (see `docs/LEVELS.md`, screen 7).

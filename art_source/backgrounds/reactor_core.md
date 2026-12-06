# Reactor Core background

The shaft's back wall as a set of 128x128 tiles with identical edges: `game/levels/backgrounds/reactor_core_wall.png` is the sheet (plain, hatch, vent, junction box, left to right), `reactor_core_wall_tiles.tres` its TileSet. `game/levels/backgrounds/section_wall.gd` on `Background/Wall` in `game/main.tscn` lays them out from the levels. See `docs/ART.md` for why backgrounds are tiles, not stitched pictures.

## Plain tile

`reactor_core_wall_plain.png`, made from the generated tile below:

- Tool: `create_image_pro`, 128x128, `no_background=false`, 10 generations, 4 candidates; candidate 2 kept as `reactor_core_wall_pixellab.png`. Its plate seams fall on the tile edges, so it wraps without the planned seam fix (shift by half the tile, inpaint the cross where the edges meet).
- Its vertical conduit (x 42-63) was painted out by copying the plate 24 px to its right (whole columns, so the tile still wraps; rivets repeat every 8 px), then removing the copied rust and two copied rivet dots.
- Job / image id: `2ca7788d-91b6-43c9-adf0-60486f75689c` (asset `329751f9-bc82-5d2a-95e8-3c7c5f2c2cc3`).
- Palette: `181425 262b44 3a4466 5a6988 3e2731 733e39` (background far, near and rust roles).
- Style image: a 128x128 crop of the top left of `reactor_core_01.png` (the former level 1 background, the catwalk's style source), `style_copy` outline, detail, shading.
- Darkened one value step afterwards, so platforms and brackets stand out: `5a6988` to `3a4466`, `3a4466` to `262b44`, `733e39` to `3e2731`.
- Prompt:

> 16-bit pixel art seamless repeating wall texture for a side-view game background, a square tile that repeats in every direction: the dark steel back wall of a vertical nuclear reactor shaft inside a 1980s factory, seen straight on. A regular grid of large riveted steel plates with rows of round rivets along the plate seams, one thin vertical conduit pipe and a few short rust streaks running down from the rivets. Everything evenly spread across the whole tile, nothing centered, no single focal object, so it tiles without a visible pattern. Dark and calm, low contrast, background values only, flat shading with 2-3 tones, faint light from the top left, no outlines, no text, no characters, no platforms, no floor.

## Less rust

The sheet's rust was thinned by about a third after generation: `python art_source/backgrounds/reactor_core_rust.py game/levels/backgrounds/reactor_core_wall.png` removes whole drips spread evenly over the tile and paints the wall back under them (seams kept, edges unchanged). The `reactor_core_wall_*.png` files here are the tiles before it.

## Variants

Each redraws only the middle plate's inside (mask x 38-89, y 38-89, inside its rivet ring) of the plain tile, so its edges stay identical. Tool: `inpaint_image_pro_flash`, 6 generations each, source the plain tile, `context_image` the plain tile tiled 3x3 (bounding box at 128,128) with usage "the riveted steel wall around the tile: match its colors, darkness and pixel style". All came back in the wall's own four colors. Prompts, each ending "Background wall detail only: dark, calm, low contrast, no outlines, no text":

- Hatch (`reactor_core_wall_hatch.png`, job `bdb53665`): "A round bolted steel hatch cover mounted on the middle wall plate: a thick circular rim with a ring of bolts and a dark recessed center, the same dark blue-grey steel and flat 2-3 tone shading as the plates around it, faint light from the top left, a little rust under the bolts." (plus "no pipes")
- Vent (`reactor_core_wall_vent.png`, job `b7a7c84c`): "A rectangular ventilation grille bolted onto the middle wall plate: a steel frame with four corner bolts around dark horizontal slats, ... a thin rust streak running down from the bottom edge." (plus "no pipes")
- Junction box (`reactor_core_wall_box.png`, job `1be137d6`): "A small square electrical junction box bolted onto the middle wall plate: a steel box with a hinged lid, two bolts and a short thick cable looping out of its bottom and hanging down, ..." (plus "no warning colors")

More variants: inpaint the same mask of `reactor_core_wall_plain.png`, append the result to the sheet, add the tile to the TileSet; the layout uses every tile after the plain one. A pipe stub (job `39c717b2`) was made and dropped: pipes did not fit.

## Former level 1 background

`reactor_core_01.png`, the bottom of the shaft with the glowing reactor pool (640x360, `create_image_pro`, job `1466c5f8-639e-4af2-8f04-dd33df4424f5`, from the user's photo `art_source/reference/backgrounds/reactor_pool_photo.png`). No longer in the game: kept as the style source of the catwalk and the wall bracket, and as the starting point for a reactor pool set piece.

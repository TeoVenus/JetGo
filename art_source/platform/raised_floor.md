# Raised floor platform (Control Room)

Every Control Room platform that stands still is a broken-off section of 1980s computer room raised floor, drawn in code by `game/platform/raised_floor_art.gd` (a platform with `style` Raised Floor). The look comes from a PixelLab concept; the code rebuilds it so every length and height is laid out whole.

## Why this look

Chosen after the three floors' walls were in, against them. Dropped before it: steel cable trays (too close to the Reactor Core catwalk) and beige control desks with CRT terminals on top (read as furniture; props that do nothing pulled attention). Broken concrete floor slabs were ruled out because the wall already has a concrete slab at each checkpoint, and rust-brown steel I-beams because brown has too little contrast on the plum and wood walls.

## Concept (PixelLab)

- Tool: `create_image_pro`, 128x128, transparent, 10 generations, 4 candidates (the kept one is `raised_floor_concept_2.png`; all four are shown on the three walls in `raised_floor_concepts_on_walls.png`). Candidate 2 picked: its cavity is filled dark with cables, so it reads as one solid block; 1 and 3 showed the wall between their posts and looked like a bench, 4 had lumpy tiles.
- Job / image id: `45392bf9-ebf5-4ef3-b3e2-0b409d47b3d6` (asset `34afed51-8ade-5a04-a60a-fea9f3874362`).
- Palette: `181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc 3e2731 733e39`.
- Style image: `raised_floor_style.png`, a 128x128 crop of the game (the Computer Room wall, the worker, a catwalk), `style_copy` outline, detail, shading.
- Prompt:

> 16-bit pixel art, exact side view, a game platform for a 2D platformer on a transparent background: a broken-off section of a 1980s computer room raised access floor, seen exactly from the side, 112 px wide and 48 px tall, centered on the canvas. Along its top, a row of square floor tiles seen edge-on, 4 px thick: a pale grey-white laminate top, its very top edge the brightest line of the whole image (this is where the player stands), with thin dark seams between the tiles every 24 px. Under the tiles, a dark open cavity with a row of short brushed steel pedestal posts (a round head plate under each tile seam, a thin post, a foot plate), a few thick bundled black and grey cables sagging between the posts. At the bottom, a solid dark steel base plate running the full length. Both ends cut off clean and square, slightly dented. The whole block fills its rectangle edge to edge, no gaps at the corners, nothing sticking out of it, no legs below it. Chunky, a little grimy, lit from the top left, flat shading with 2-3 tones per material, no outline, no dithering, no text, no red and no green.

## In code

From the concept, at any size (all depths scale with the height):

- Tiles: about a quarter of the height (5-12 px), `c0cbdc` with a `8b9bb4` underside, seams every 24 px from the left end (a `5a6988` lit edge, a `262b44` gap) below an unbroken top row; the left end lit, the right end in shade; a scuff or two low on some tiles.
- Stringer: a `262b44` row and a `3a4466` row.
- Void: `181425`, its lower third `262b44`. Pedestals one in from each end and under each seam not too close to them: a 7 px rusty head plate (`733e39`, `3e2731`), a 3 px post (`8b9bb4` `5a6988` `3a4466`), a 9 px rusty foot plate on a steel strip. One thick cable bundle sags between each pair of posts (`5a6988` over `3a4466` and `262b44`), now and then a thin `3a4466` cable beside it. Steel end caps close the void at both ends: on the dark Computer Room wall it merged into the wall without them and read as a bench.
- Base plate: 3-6 px, a `5a6988` top edge with rust under each foot, `3a4466` body, a `262b44` bottom row.

The cables and scuffs are picked with the platform's position as seed. The moving platforms are rail carts: `art_source/moving_platform/rail_cart.md`.

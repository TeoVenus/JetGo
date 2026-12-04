# Reactor Core coil column

The left and right screen walls of the Reactor Core section: a stack of ribbed steel coil housings joined by bolted collars, with a live red contact on the side facing the room, arcs jumping across the collars from contact to contact, and two warning signs. All files in `game/wall/sprites/`. `coil_column.py` builds the column and the arcs, `warning_signs.py` builds the signs (both in this folder).

It replaces the first electric fence (chain-link mesh, red and white hazard stripes), drawn before the background tiles and catwalks. That fence's fine 1 px detail, flat clean fills and 32 px repeat did not match the chunky, grimy plates, and its stripes looked like candy.

## Concept (PixelLab)

`inpaint_image_pro_flash`, 6 generations: the left 16 px (mask x 0-15, full height) of the plain background tile `art_source/backgrounds/reactor_core_wall_plain.png`. Context image: the plain tile tiled 3x3 with a catwalk, bracket and the worker pasted in from a game screenshot (bounding box at 0,128, so the strip is the screen edge), usage "match their pixel scale, colors, chunky shapes and shading". Inpainting into the real background is what made the scale, values and rust fit. Kept as `coil_column_concept_pixellab.png` (job `f9e67317-ddd7-471b-bfee-e6d2c41fd604`, seed 3).

Prompt: "The left screen edge of a side-view platformer: a narrow, full-height electrified hazard wall, 16 px wide. A massive dark steel electrode column built of stacked heavy coil sections: thick copper-less dark steel housings with deep horizontal cooling ribs, bolted together with big flanges, and between the housings exposed glowing hot red live contact plates on the side facing the room. Chunky, simple, big readable shapes like the riveted plates around it, a few short rust drips, the same flat 2-3 tone shading and light from the top left. Grimy 1980s nuclear factory. Red only on the live contacts. No stripes, no hazard stripes, no text, no signs, no ladder, no pipes, no outline."

Two other directions from the same setup were shown and not picked: a steel column with one red-hot conductor bar on white insulators (job `6d6177eb`, read as a neon tube) and a cable tray with split, glowing cables (job `bebfa597`, too calm to read as deadly).

## Column

`coil_column_left.png`, `coil_column_right.png`: 16x128 (the background tile's height), four 32 px coil units. Redrawn in code from the concept, whose ribs were noisy 1 px lines. Per unit, left wall: a full-width collar (rows 1-7) with two 2x2 bolts, the shadow under it, then the housing (x 0-10) of chunky ribs (2 rows of steel, 1 row groove), a gap (x 11) and the live contact (x 12-15, rows 11-29) as red fins following the ribs. Rust drips under the collars vary per unit, so the repeat does not show. The right wall mirrors the geometry with the light kept top left. Colors: `181425 262b44 3a4466 5a6988 8b9bb4` steel, `3e2731 733e39` rust, `a22633 e43b44` hazard.

`wall.gd` anchors the pattern to the world, not to the wall, so the walls of two stacked levels line up while the camera pans between them.

## Arcs

`coil_column_arcs_left.png`, `coil_column_arcs_right.png`: 4 frames of 20x128, left to right, lined up with the column tile, played at 80 ms a frame. Jagged 1 px white bolts with a red `e43b44` edge jump across the collars from the bottom of one contact to the top of the next, bulging up to 4 px into the room, plus small sparks spitting off the contacts (`ARC_PLAN` in `coil_column.py`, fixed seed). Unit 3's bolt wraps into the next tile.

## Warning signs (PixelLab, redrawn)

12x12, bolted onto the column: `wall.gd` moves each to the nearest coil housing, clear of the collars.

`create_image_pro`, 16x16, transparent, 64 candidates each, colors `181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc ffffff a22633 e43b44`: high voltage (job `20e90397-dc29-4b54-b9cd-db63a52ee81f`, candidate 24 picked) and skull (job `4c2ff6e0-78c2-403b-ad20-999cc114ea66`, candidate 32 picked), in `warning_signs_pixellab.png`. Right designs but muddy edges at 16 px, so `warning_signs.py` redraws them clean at 12x12.

Prompts: "A tiny 16x16 pixel art high voltage warning sign bolted onto a fence, seen straight on, filling the canvas: a square white enamel metal plate with a thick red border and a bold red zigzag lightning bolt in the middle, two tiny dark rivets, slightly dented and grimy, 1980s industrial safety sign. 1 px dark purple-black outline around the plate, light from the top left, flat shading, crisp hard pixels, no anti-aliasing, no text, transparent background." The skull sign: the same with "a square red metal plate with a white border and a bold white cartoon skull with crossed bones in the middle ... comic not scary".

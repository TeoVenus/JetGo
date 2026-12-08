# Reactor Core safety signs

The enamel factory signs on the Reactor Core back wall (docs/ART.md, Safety signs): `check_thrust.png` (100x96, screen 2), `keep_off.png` (72x80, screen 3), `overcharge.png` (100x96, screen 5), in `game/safety_sign/sprites/`. `safety_signs.py` (this folder) builds all three from the PixelLab plate and pictograms below: run `python art_source/signs/safety_signs.py` from the repository root.

## Plate (PixelLab)

`create_image_pro`, 144x64, 10 generations, 4 candidates, palette `181425 262b44 3a4466 5a6988 3e2731 733e39 b86f50 a22633 be4a2f e4a672 ead4aa`: job `b1ed79ed-ed95-4de7-9789-4cc6a3534de2`, candidate 1 picked (`plate_pixellab_1.png`, a clean plate with a steel rim and rust drips). It came back with its header band left transparent, which the script fills with each sign's color.

Prompt: "A blank 1980s industrial safety sign plate bolted flat onto a dark steel factory wall, seen straight on, filling the whole canvas: a wide rectangular enamel metal plate, a solid dark red header band across the top quarter, the rest a worn off-white cream enamel panel, a thin dark steel rim, four round dark bolts near the corners, a few chips in the enamel showing dark steel at the edges, faint grime and two short rust drips under the bolts. Chunky, grimy, slightly dented. Completely blank: no text, no letters, no symbols, no icons, no numbers. Flat 2-3 tone shading, light from the top left, crisp hard pixels, no anti-aliasing, no dithering, transparent background."

## Pictograms (PixelLab)

`create_image_pro`, 32x32, 10 generations and 64 candidates each, palette `181425 262b44`, all "ISO safety symbol style, solid flat black-purple silhouette shapes only ... Bold, simple, readable at tiny size ... no outline, no shading, no text, transparent background":

- Gauge (`pictogram_gauge_pixellab.png`): job `210da111-dfad-46df-a0b8-4389061c5afe`, candidate 1. "a big round pressure gauge dial with tick marks and a needle, and a simple eye shape looking at it from above, meaning 'check the gauge'".
- Shock (`pictogram_shock_pixellab.png`): job `452075a2-53b9-4185-8de2-029bf81d4c52`, candidate 16. "a simple stick figure worker wearing a hard hat being thrown back by a bold zigzag lightning bolt that jumps out of a tall wall on the left side".
- Blast (`pictogram_blast_pixellab.png`): job `ea505d5d-0bfd-4106-8f32-f882ba53a4ad`, candidate 9. "a simple stick figure worker wearing a hard hat with a small tank jetpack on his back, and the jetpack bursting in a jagged starburst explosion behind him, the figure flung forward".

## Build

`safety_signs.py` crops the plate, reshapes it to each sign's size by cutting plain enamel columns (past the band's rust drip for the narrow sign) and repeating a plain band row and a plain body row (whole pixels, never scaled), fills the band and a few stray 1 px holes in the enamel, and ages the enamel a step darker (`ead4aa` to `e4a672`, `e4a672` to `b86f50`) so the sign stays under the platforms' bright top edges. Then it sets the signal word in the band and the pictogram over the lines of text in the body, in m6x11 at 16 px (its native size, so the letters are crisp).

## Why these sizes

The signs hang on the back wall, which scrolls at half the camera's speed, so each one sweeps across the screens around its own. A first version at 144x64 beside the pictograms had no spot on screens 2 and 3 clear of the platforms in every resting view; portrait 100x96 fits right of the central column on screen 2, and screen 3's sign, whose only other spot overlapped screen 2's sign on the wall, is 72x80 with one line of text.

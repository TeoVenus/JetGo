# Reactor Core safety signs

The factory safety signs on the Reactor Core back wall (docs/ART.md, Safety signs): `check_thrust.png` (screen 2) and `overcharge.png` (screen 5), 100x96, in `game/safety_sign/sprites/`. `safety_signs.py` (this folder) builds both from the PixelLab plate and pictograms below: run `python art_source/signs/safety_signs.py` from the repository root. The screen 3 warning, `shock_hazard.png` (52x73), is drawn by `shock_hazard.py`, see the end.

## Plate (PixelLab)

`create_image_pro`, 144x64, 10 generations, 4 candidates, palette `181425 262b44 3a4466 5a6988 3e2731 733e39 b86f50 a22633 be4a2f e4a672 ead4aa`: job `b1ed79ed-ed95-4de7-9789-4cc6a3534de2`, candidate 1 picked (`plate_pixellab_1.png`, a clean plate with a steel rim and rust drips). It came back with its header band left transparent, which the script fills.

Prompt: "A blank 1980s industrial safety sign plate bolted flat onto a dark steel factory wall, seen straight on, filling the whole canvas: a wide rectangular enamel metal plate, a solid dark red header band across the top quarter, the rest a worn off-white cream enamel panel, a thin dark steel rim, four round dark bolts near the corners, a few chips in the enamel showing dark steel at the edges, faint grime and two short rust drips under the bolts. Chunky, grimy, slightly dented. Completely blank: no text, no letters, no symbols, no icons, no numbers. Flat 2-3 tone shading, light from the top left, crisp hard pixels, no anti-aliasing, no dithering, transparent background."

## Pictograms (PixelLab)

`create_image_pro`, 32x32, 10 generations and 64 candidates each, palette `181425 262b44`, all "ISO safety symbol style, solid flat black-purple silhouette shapes only ... Bold, simple, readable at tiny size ... no outline, no shading, no text, transparent background":

- Gauge (`pictogram_gauge_pixellab.png`): job `210da111-dfad-46df-a0b8-4389061c5afe`, candidate 1. "a big round pressure gauge dial with tick marks and a needle, and a simple eye shape looking at it from above, meaning 'check the gauge'".
- Shock: job `452075a2-53b9-4185-8de2-029bf81d4c52`, candidate 16, "a simple stick figure worker wearing a hard hat being thrown back by a bold zigzag lightning bolt that jumps out of a tall wall on the left side". Used on a screen 3 DANGER sign, since dropped (see below); not kept here.
- Blast (`pictogram_blast_pixellab.png`): job `ea505d5d-0bfd-4106-8f32-f882ba53a4ad`, candidate 9. "a simple stick figure worker wearing a hard hat with a small tank jetpack on his back, and the jetpack bursting in a jagged starburst explosion behind him, the figure flung forward".

## Build

`safety_signs.py` crops the plate, reshapes it to 100x96 by cutting plain enamel columns and repeating a plain band row and a plain body row (whole pixels, never scaled), fills the band and a few stray 1 px holes in the enamel, and recolors the plate into the back wall's values (enamel `ead4aa` to steel `3a4466`, stains and rust to `3e2731`; band `262b44`, its word `5a6988`). Then it sets the signal word in the band and the pictogram over the lines of text in the body, in m6x11 at 16 px (its native size, so the letters are crisp).

## What was tried

- Cream, then tan enamel with colored bands (NOTICE blue, DANGER red, CAUTION yellow): every color in Endesga 32, but against the color roles. The signs were the brightest, warmest things on the dark steel wall, louder than the platforms, and the bands borrowed the gauge's yellow and the reactor glow's blue. Recolored into the wall's own values.
- 144x64 landscape signs, the pictogram beside the words: the signs hang on the back wall, which scrolls at half the camera's speed, so each sweeps across the screens around its own, and on screens 2 and 3 no spot that size stayed clear of the platforms in every resting view. Portrait 100x96 fits.
- A third poster on screen 3 (DANGER, KEEP OFF, 72x80): it showed together with screen 2's in the same views, which read as spam. Replaced by the small warning below.

## Shock hazard warning (screen 3)

`shock_hazard.py` draws it pixel by pixel, no PixelLab: a road-style warning triangle (41x36, 4 px red border) with a bold lightning bolt, 2 px over a supplementary plate (52x35, 2 px red border) reading "SHOCK / HAZARD" in m6x11 at 16 px. Colors of the 12x12 warning plates on the fences (`game/wall/sprites/sign_*.png`): white field with a `c0cbdc` shade on its right and bottom, `e43b44` border with `a22633` on the shaded sides, `181425` outline, bolt and letters. Small and in hazard red, so it may show beside a poster; there is one in the whole game.

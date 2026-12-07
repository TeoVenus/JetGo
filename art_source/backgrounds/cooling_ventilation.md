# Cooling and Ventilation background

The pump hall's back wall as 128x128 tiles with identical edges: `game/levels/backgrounds/cooling_ventilation_wall.png` is the sheet (plain, then four gauges, left to right), `cooling_ventilation_wall_tiles.tres` its TileSet, laid out by `game/levels/backgrounds/section_wall.gd` like Reactor Core's (see `reactor_core.md` and `docs/ART.md`).

## Colour

Picked in the game against the steel coolant pipes: the Reactor Core wall recoloured warm brown, plum (with blue stains) and dark teal. Warm won: cool steel on a warm wall makes the pipes, their wall plates and the cyan windows stand out. Plum glaze, no stains, no rust (the user's call). Teal read as green, which belongs to the exit.

## Plain tile

`cooling_ventilation_wall_pixellab.png`, cleaned into the game tile by `cooling_ventilation_clean.py` (usage at its top): its dark drips painted out by copying a clean 32 px cell over the stained ones (every cell has its own grout, so the edges stay), stray `68386c` specks turned into the bevel colour. Left: `181425 3a4466 3e2731`.

- Tool: `create_image_pro`, 128x128, `no_background=false`, 10 generations, 4 candidates; candidate 1 kept. Job `7908b308-5565-4bc4-9e8e-5a575d7aa0e3` (asset `2d6366ff-836d-522b-aad7-cb3695d6925b`).
- A cinder block direction ran beside it (job `86acdc18-c8ac-44c0-8582-96c6ea83ecbe`, same palette and style): blocks alternated blue and plum like a checkerboard, or came back blue steel with loud drips. Not used.
- Palette: `181425 262b44 3a4466 3e2731 733e39 68386c`.
- Style image: `reactor_core_wall_plain.png`, `style_copy` outline, detail, shading (scale and density like Reactor Core's wall).
- Prompt:

> 16-bit pixel art seamless repeating wall texture for a side-view game background, a square tile that repeats in every direction: the back wall of the pump hall of a 1980s nuclear factory's cooling plant, seen straight on. A grid of large square glazed ceramic wall tiles, a dark muted plum-brown glaze, with dark grimy grout lines, a few cracked and chipped tiles and faint dark water stains and condensation drips running down from the grout. Everything evenly spread across the whole tile, nothing centered, no single focal object, the grout lines falling on the tile edges so it tiles without a visible seam or pattern. Dark and calm, low contrast, background values only, flat shading with 2-3 tones, faint light from the top left, no outlines, no text, no characters, no pipes, no platforms, no floor.

## Features

Each redraws only the middle of the plain tile (mask x 36-91, y 36-91; the layout keeps `SectionWall.FEATURE_AREA` clear), so its edges stay identical. Tool: `inpaint_image_pro_flash`, 6 generations, source the plain tile, `context_image` the plain tile tiled 3x3 (bounding box at 128,128), usage "the plum glazed tile wall around the tile: match its colors, darkness and pixel style".

- Pressure gauge (`cooling_ventilation_wall_gauge_pixellab.png`, job `befbecce-5b25-4e0d-9c01-e5d23d4adadd`): "A big round industrial pressure gauge bolted onto the glazed tile wall: a thick dark steel bezel ring with four bolts, a dull pale dial face with tick marks around its edge and one dark needle, a short steel pipe stub coming out of its bottom into the wall. Lit from the top left, flat 2-3 tone shading, 1980s cooling plant hardware. Background wall detail only: dark, calm, low contrast, the dial no brighter than dull grey-blue, no outlines, no text, no rust, no red, no green." Two colours came back a shade off and were snapped (`2d2f41` to `262b44`, `626a76` to `5a6988`): `cooling_ventilation_wall_gauge.png`.

  The sheet holds it four times with the needle redrawn (8, 11, 1 and 3 o'clock), so the wall's gauges differ: `cooling_ventilation_gauges.py` (usage at its top) finds the dial face, paints the old needle and hub over in the face colour and draws a needle and hub at each angle.

- Valve wheel (`cooling_ventilation_wall_valve_pixellab.png`, job `b4e0160f-1eb1-462d-b002-5e413e116494`, asset `95635232-d13c-59e5-bd65-dcbe051c9398`): "A big round steel valve hand wheel mounted on the glazed tile wall: a thick spoked wheel rim with four spokes and a hub nut in the middle, on a short stubby valve body bolted flat to the wall with a small flange plate behind it. Dark blue-grey steel, lit from the top left, flat 2-3 tone shading, 1980s cooling plant hardware. Background wall detail only: dark, calm, low contrast, no outlines, no text, no rust, no red, no green, no pipes running off it." Two colours snapped (`292d46` to `262b44`, `414d6e` to `3a4466`): `cooling_ventilation_wall_valve.png`, appended after the gauges by `cooling_ventilation_gauges.py`.

More features: inpaint the same mask of the plain tile (`game/levels/backgrounds/cooling_ventilation_wall.png`, left tile), pass it to `cooling_ventilation_gauges.py` after the valve so it lands at the end of the sheet, add the tile to the TileSet.

# Big wall vent (fan)

A sideways fan bolted to a screen wall: `game/fan/sprites/fan_wall_vent.png`, 32x112, drawn facing right by `game/fan/fan.gd` (a fan with `wall_vent` set; mirrored when it blows left). It replaces the greybox duct where that would stand alone in the air: an upright one read as a wall, a flat one as a ledge. Against the electric wall it reads as part of the wall, and its open slats lead into the streaks.

- Tool: `create_image_pro`, 32x112, transparent, 10 generations, 4 candidates; candidate 0 kept (`fan_wall_vent_0.png` here; the others were removed) as is (palette clean, no fixes).
- Job / image id: `531a8895-d3fd-456e-a208-2e9d3bddbf35` (asset `9cfcf449-7cc8-5cd3-981e-81c421251eb1`).
- Palette: `181425 262b44 3a4466 5a6988 8b9bb4` (background machinery, the slat tops at the streaks' value).
- Reference image: a 192x192 screenshot of the left wall column, the plum wall and a pipe platform, with the old greybox duct, usage "the game scene it goes into ... The vent mounts right against that left wall column; it must stay darker than the pipe and look like machinery on the wall, not a platform. The tall dark grille bar in the scene is the old placeholder: replace its look."
- Prompt:

> 16-bit pixel art, side view, a tall industrial exhaust vent unit for a 2D platformer, on a transparent background, filling the whole canvas. It is bolted flat against a wall on its LEFT side and blows air out to the RIGHT. A narrow dark steel duct box running the full height of the canvas: its left side a flat mounting flange with bolts (this side touches the wall), its right side the open outlet: a column of many thin horizontal louver slats angled upward, with dark gaps between them so it reads as open air, not a solid surface, and the dark spinning fan blades faintly visible behind the slats. Small rounded steel end caps at the top and bottom, the same darkness as the body, NO bright top edge, so it never looks like a ledge to stand on. Dark blue-grey steel, background values, darker than the platforms, lit from the top left, flat shading with 2-3 tones, a little grime, chunky 1980s cooling plant hardware, no outline, no text, no rust, no red.

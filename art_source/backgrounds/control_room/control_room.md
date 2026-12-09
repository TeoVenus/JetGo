# Control Room background

Three floors' back walls as 128x128 tiles, one sheet each in `game/levels/backgrounds/`: `computer_room_wall.png`, `control_room_wall.png`, `switch_room_wall.png` (one row: the plain tile, then the features). `control_room_wall_tiles.tres` holds them as atlas sources 0-2, bottom floor first, and `control_room_floor_slab.png` is the slab drawn where they meet. `game/levels/backgrounds/section_wall.gd` lays them out (see `docs/ART.md`, Backgrounds).

Rebuild the sheets after changing a feature: `python art_source/backgrounds/control_room/build_sheets.py` from the repository root (it keeps each sheet's plain tile).

## Plain tiles

Tool: `create_image_pro`, 128x128, `no_background=false`, 10 generations, 4 candidates each. Style image: `../reactor_core_wall_plain.png`, `style_copy` outline, detail, shading. Each prompt ends: "Everything evenly spread across the whole tile, nothing centered, no single focal object, the [seams] falling on the tile edges so it tiles without a visible seam or pattern. No horizontal shelves or ledges. Dark and calm, low contrast, background values only, flat shading with 2-3 tones, faint light from the top left, no outlines, no text, no characters, ..."

- Computer Room (`computer_room_plain_0.png`, job `fea00752-37af-4be5-a6e2-7f9d7226d287`, candidate 0), palette `181425 262b44 3a4466 5a6988`: "the back wall of a 1980s nuclear plant's underground computer room, seen straight on. A regular grid of large square cold blue-grey painted steel wall panels, each with a thin dark seam and four small screws in the corners, a few panels with a faint perforated vent pattern. Cold, enclosed, windowless, machine-room feeling." Darkened one step in the game (`5a6988` to `3a4466`, `3a4466` to `262b44`, `262b44` to `181425`), so the floors get lighter going up. That darkened tile is `computer_room_plain.png`, the colors the features were inpainted on. `build_sheets.py` then repaints the wall (not the machines) dark teal, `262b44` to `193c3e` and `3a4466` to `265c42` (`WALL_COLORS`): in steel blue it was the platforms' color.
- Control Room (`control_room_plain_2.png`, job `364f567d-a043-46ae-ad73-5a917c7e4d46`, candidate 2), palette `181425 262b44 3a4466 3e2731 733e39 68386c`: "the back wall of a 1980s nuclear plant control room, seen straight on. A regular grid of large square dark wall panels in a muted plum-brown with darker seams and small screws, a faint thin vertical line of panel joints." The others had loud rust drips, blue stains or purple blocks.

## Switch Room

The third floor was first the Offices: wood paneling with a grid of windows whose blinds opened on a dawn sky. Daylight read as above the surface while the worker is still underground, so it became an old switch room, from the user's photo `art_source/reference/backgrounds/switch_room_photo.png` (vintage beige meter panels under a black mimic diagram band). The Offices sources are in the git history.

`create_image_pro`, 128x128, 10 generations, 4 candidates, job `022367c7-8979-4c3b-ad3f-9a419c5018b1` (`switch_room_pixellab_0.png` to `_3.png`), palette `181425 262b44 3e2731 733e39 b86f50 3a4466`, the photo as a reference image, `style_copy` outline, detail, shading. Prompt: "16-bit pixel art seamless tile for a side-view game background: the wall of an old 1950s power plant switch room deep inside a 1980s nuclear plant, seen straight on, like the reference photo. A continuous row of tall warm beige-brown steel switchboard panels side by side, each panel with a few round analog meters with dark needles, small amber indicator lamps, little black knobs and toggle switches; along the top a black band of a mimic diagram with thin pale lines. The panel joints fall on the tile edges so it tiles without a visible seam, the panels evenly spread, nothing centered, no single focal object. No horizontal shelves or ledges. Warm, dim and calm, low contrast, background values only, flat shading with 2-3 tones, faint light from the top left, no outlines, no text, no characters, no windows."

All four candidates share the same 32 px panel grid and edges, so the features are panels swapped in rather than inpainted: `switch_room_plain.png` is candidate 1, and each feature is it with one or two panels (rows 42-126) taken from another candidate:

- `switch_room_meters`: candidate 3's panel at x 33-62 (a column of big meters).
- `switch_room_buttons`: candidate 0's panel at x 97-126 (rows of buttons).
- `switch_room_relay`: candidate 2's relay panel at x 69-95, set at x 65-94, the gap filled `181425`.

The tile edges stay candidate 1's, so any layout is seamless. A swapped panel reaches past the feature area the wall keeps clear of platforms; that is harmless, since it is one more panel in a wall of panels.

Candidates come back a step too bright for a back wall (`733e39` panels, `b86f50` dials): `build_sheets.py` moves the whole floor one step down its ramp (`SHADES`: `b86f50` to `733e39`, `733e39` to `3e2731`, `3e2731` to `181425`), so it sits at the Control Room floor's value.

## Floor slab

`floor_slab_1.png`: `create_image_pro`, 128x32, 10 generations, 4 candidates, job `aafe5816-eda8-4ad5-a951-14d0269333b6`, candidate 1; same style image, palette `181425 262b44 3a4466 5a6988 3e2731 733e39`. Prompt: "16-bit pixel art seamless horizontally repeating strip for a side-view game background: the cut edge of a thick concrete floor slab between two storeys of a 1980s nuclear plant building, seen exactly from the side, filling the canvas from left to right. A solid band of rough dark blue-grey concrete with a few cracks, chipped broken spots and two or three short rusty rebar ends poking out, a thin darker steel beam line along its bottom edge. Its top edge is dark and broken, never the brightest part. ..." Its `5a6988` highlights were turned `3a4466` in the game, so its top never reads as a ledge.

## Features (Computer Room, Control Room)

Each redraws only the middle of its floor's plain tile (mask x 36-91, y 36-91), so the edges stay identical. Tool: `inpaint_image_pro_flash`, 6 generations, source the plain tile as in the game, `context_image` the plain tile tiled 3x3 (bounding box at 128,128). `*_pixellab.png` is what came back; `snap_features.py` (usage at its top) snaps its off-palette colours to background values, inside the mask only. Prompts end "Lit from the top left, flat 2-3 tone shading. Background wall detail only: dark, calm, low contrast, no outlines, no text, no red, no green."

| Feature | Job | Prompt |
|---|---|---|
| `computer_room_mainframe` | `df7b7667-4a15-43f0-841f-81099ddcdc03` | A 1980s mainframe computer cabinet standing against the computer room wall, seen straight from the front: a tall boxy dark steel cabinet with a front panel of rows of tiny square indicator lamps (most dark, a few dimly lit pale blue-grey), a row of small toggle switches and vent slots at the bottom. |
| `computer_room_tape` | `1d49c7ae-c799-40d6-8b52-b9b47505cae1` | A 1980s reel-to-reel magnetic tape drive cabinet ...: a boxy dark steel cabinet with a glass window in its upper half showing two big round tape reels side by side, a small control strip of buttons below them. |
| `computer_room_terminal` | `add6949b-e4f3-4a22-8ee2-9c0133640020` | A 1980s computer room wall terminal panel bolted onto the wall: a dark steel box with a small dim square CRT screen showing faint pale blue-grey text lines, a keypad of small square keys below it and a bundle of thick cables hanging out of its bottom. |
| `control_room_monitors` | `bd74ec97-e81f-492f-b545-5e0d948fc9a1` | A bank of four small 1980s CRT monitors in a 2 by 2 dark steel wall frame ...: each a boxy monitor with a dim dark screen showing faint pale lines of a graph or text. |
| `control_room_diagram` | `2bb9bb81-8c6d-4471-95e9-e71b37145254` | A lit plant mimic diagram board ...: a dark square panel in a steel frame with a simple schematic of the nuclear plant drawn in thin pale blue-grey lines (a round reactor symbol, pipes running to a pump and a turbine) and a few tiny dim amber indicator lamps along the lines. |
| `control_room_alarm` | `7eb872cd-cd54-4a1b-8c60-2daa6dd7483a` | A wall-mounted control room alarm panel ...: a dark steel rectangular box bolted to the wall with a row of three round unlit warning lamps in thick steel bezels across its top (dull dark amber glass), and a square loudspeaker grille of horizontal slots below them. Clean simple shapes. |

A first alarm beacon (job `6326a40c-b409-4ea2-8d7c-410a2a698c28`, a brown dome over a fan-like horn) read as a blob and was dropped.

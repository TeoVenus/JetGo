# Control Room background

The Control Room's back wall as 128x128 tiles: `game/levels/backgrounds/control_room_wall.png` (the Computer Room plain tile, then its three features, in one row), the only atlas of `control_room_wall_tiles.tres`. `game/levels/backgrounds/section_wall.gd` lays it out (see `docs/ART.md`, Backgrounds).

Rebuild the sheet after changing a feature: `python art_source/backgrounds/control_room/build_sheets.py` from the repository root.

The section first had three floors, each its own wall (Computer Room, Control Room, Offices), with a concrete floor slab at each checkpoint between them. The Control Room and Offices walls and the slab were dropped (one wall is enough for now); their sources and notes stay below.

## Plain tiles

Tool: `create_image_pro`, 128x128, `no_background=false`, 10 generations, 4 candidates each. Style image: `../reactor_core_wall_plain.png`, `style_copy` outline, detail, shading. Each prompt ends: "Everything evenly spread across the whole tile, nothing centered, no single focal object, the [seams] falling on the tile edges so it tiles without a visible seam or pattern. No horizontal shelves or ledges. Dark and calm, low contrast, background values only, flat shading with 2-3 tones, faint light from the top left, no outlines, no text, no characters, ..."

- Computer Room (`computer_room_plain_0.png`, job `fea00752-37af-4be5-a6e2-7f9d7226d287`, candidate 0), palette `181425 262b44 3a4466 5a6988`: "the back wall of a 1980s nuclear plant's underground computer room, seen straight on. A regular grid of large square cold blue-grey painted steel wall panels, each with a thin dark seam and four small screws in the corners, a few panels with a faint perforated vent pattern. Cold, enclosed, windowless, machine-room feeling." Darkened one step in the game (`5a6988` to `3a4466`, `3a4466` to `262b44`, `262b44` to `181425`), so the floors get lighter going up. That darkened tile is `computer_room_plain.png`, the colors the features were inpainted on. `build_sheets.py` then repaints the wall (not the machines) dark teal, `262b44` to `193c3e` and `3a4466` to `265c42` (`WALL_COLORS`): in steel blue it was the platforms' color.
- Control Room (`control_room_plain_2.png`, job `364f567d-a043-46ae-ad73-5a917c7e4d46`, candidate 2), palette `181425 262b44 3a4466 3e2731 733e39 68386c`: "the back wall of a 1980s nuclear plant control room, seen straight on. A regular grid of large square dark wall panels in a muted plum-brown with darker seams and small screws, a faint thin vertical line of panel joints." The others had loud rust drips, blue stains or purple blocks.
- Offices (`offices_plain_0.png`, job `323dc989-d1ab-4918-8ba7-05f062e66f2d`, candidate 0), palette `181425 262b44 3a4466 3e2731 733e39 5a6988`: "the back wall of a 1980s nuclear plant's office floor near ground level, seen straight on. Vertical wood-grain veneer wall paneling in warm brown, long narrow vertical boards with thin dark grooves between them, a little worn and grimy." Its dark bottom row (a stripe every 128 px) was replaced by the row above.

## Floor slab

`floor_slab_1.png`: `create_image_pro`, 128x32, 10 generations, 4 candidates, job `aafe5816-eda8-4ad5-a951-14d0269333b6`, candidate 1; same style image, palette `181425 262b44 3a4466 5a6988 3e2731 733e39`. Prompt: "16-bit pixel art seamless horizontally repeating strip for a side-view game background: the cut edge of a thick concrete floor slab between two storeys of a 1980s nuclear plant building, seen exactly from the side, filling the canvas from left to right. A solid band of rough dark blue-grey concrete with a few cracks, chipped broken spots and two or three short rusty rebar ends poking out, a thin darker steel beam line along its bottom edge. Its top edge is dark and broken, never the brightest part. ..." Its `5a6988` highlights were turned `3a4466` in the game, so its top never reads as a ledge.

## Features

Each redraws only the middle of its floor's plain tile (mask x 36-91, y 36-91), so the edges stay identical. Tool: `inpaint_image_pro_flash`, 6 generations, source the plain tile as in the game, `context_image` the plain tile tiled 3x3 (bounding box at 128,128). `*_pixellab.png` is what came back; `snap_features.py` (usage at its top) snaps its off-palette colours to background values, inside the mask only. Prompts end "Lit from the top left, flat 2-3 tone shading. Background wall detail only: dark, calm, low contrast, no outlines, no text, no red, no green."

| Feature | Job | Prompt |
|---|---|---|
| `computer_room_mainframe` | `df7b7667-4a15-43f0-841f-81099ddcdc03` | A 1980s mainframe computer cabinet standing against the computer room wall, seen straight from the front: a tall boxy dark steel cabinet with a front panel of rows of tiny square indicator lamps (most dark, a few dimly lit pale blue-grey), a row of small toggle switches and vent slots at the bottom. |
| `computer_room_tape` | `1d49c7ae-c799-40d6-8b52-b9b47505cae1` | A 1980s reel-to-reel magnetic tape drive cabinet ...: a boxy dark steel cabinet with a glass window in its upper half showing two big round tape reels side by side, a small control strip of buttons below them. |
| `computer_room_terminal` | `add6949b-e4f3-4a22-8ee2-9c0133640020` | A 1980s computer room wall terminal panel bolted onto the wall: a dark steel box with a small dim square CRT screen showing faint pale blue-grey text lines, a keypad of small square keys below it and a bundle of thick cables hanging out of its bottom. |
| `control_room_monitors` | `bd74ec97-e81f-492f-b545-5e0d948fc9a1` | A bank of four small 1980s CRT monitors in a 2 by 2 dark steel wall frame ...: each a boxy monitor with a dim dark screen showing faint pale lines of a graph or text. |
| `control_room_diagram` | `2bb9bb81-8c6d-4471-95e9-e71b37145254` | A lit plant mimic diagram board ...: a dark square panel in a steel frame with a simple schematic of the nuclear plant drawn in thin pale blue-grey lines (a round reactor symbol, pipes running to a pump and a turbine) and a few tiny dim amber indicator lamps along the lines. |
| `control_room_alarm` | `7eb872cd-cd54-4a1b-8c60-2daa6dd7483a` | A wall-mounted control room alarm panel ...: a dark steel rectangular box bolted to the wall with a row of three round unlit warning lamps in thick steel bezels across its top (dull dark amber glass), and a square loudspeaker grille of horizontal slots below them. Clean simple shapes. |
| `offices_cabinet` | `317266a6-e04e-47ba-b20f-5b2d7e6fbc42` | A grey steel four-drawer office filing cabinet standing against the wood paneled wall ...: four drawers with small handle bars and label holders, one drawer slightly open with paper folders sticking out. |
| `offices_cooler` | `50337ac1-18bd-40bc-87f7-3e36c1b067be` | A 1980s office water cooler ...: a boxy grey cabinet with a small tap and a drip tray, an upside-down big clear blue-grey water bottle on top, a stack of paper cups on the side. |
| `offices_window` | `7c7b8612-ad8f-4910-bfce-702031736841` | A square office window in the wood paneled wall, seen straight on: a thick dark steel window frame with a cross bar, behind the glass a pale grey-blue daylight sky with a soft lighter glow, the light catching the inner edge of the frame. (No "background detail only" ending; no blinds.) |

A first alarm beacon (job `6326a40c-b409-4ea2-8d7c-410a2a698c28`, a brown dome over a fan-like horn) read as a blob and was dropped.

The filing cabinet and water cooler came back as bright as a platform (`c9c8c2`, `d3c7b4`); `snap_features.py` brings them down to `5a6988` and under.

## Window wall (daylight)

The window's glass came back flat; `window_blinds.py` (usage at its top) redraws it in three steps from `offices_window.png`, all with the same frame and edges: `offices_window_0.png` blinds shut (2 px `3a4466`/`262b44` slats, `b86f50` light in the gaps), `_1` blinds half up over the top panes, `_2` open, all on an `e4a672` dawn sky with far-off rooftops in `b86f50` low in the lower panes. A second skyline ("b": a tall block, a gabled roof, a factory chimney) makes `offices_window_b_0` to `_2`, so neighbouring windows never show the same view. They are the Offices' window in steps (sheet rows 1 and 2, one view each), set in a grid on every other column and left out where a standing platform would hide one: the wall picks the step by the row's height on the floor, so the blinds open as the worker climbs toward the surface.

The filing cabinet and water cooler (below) were dropped from the sheet: on the window wall they read as clutter. Their sources stay here.

Windows were tried first as features (one tile in four at most): the Offices' platforms leave only four open cells, all in its top rows, so the daylight could not grow from the bottom of the floor to the top.

The daylight was first pale blue-grey (`8b9bb4` sky, `5a6988` rooftops): with the raised floor platforms in, a lit window read as a pale ledge in a dark frame, just like a platform. It is now warm dawn light, which also tells the story better (sunrise getting stronger toward the surface).

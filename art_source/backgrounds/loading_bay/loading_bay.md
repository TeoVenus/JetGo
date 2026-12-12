# Loading Bay background

The freight hall's back wall as 128x128 tiles in `game/levels/backgrounds/loading_bay_wall.png` (one row: the plain tile, then the features), held by `loading_bay_wall_tiles.tres` and laid out by `game/levels/backgrounds/section_wall.gd` (see `docs/ART.md`, Backgrounds). Reference: the user's loading dock photo, `art_source/reference/backgrounds/loading_bay_photo.png`.

Rebuild the sheet after changing a feature: `python art_source/backgrounds/loading_bay/build_sheet.py` from the repository root. Redraw the crane hook: `python art_source/backgrounds/loading_bay/crane_hook.py`. Redraw screen 7's door: `python art_source/backgrounds/loading_bay/dock_door.py`.

## Plain tile

`loading_bay_plain.png`: `create_image_pro`, 128x128, `no_background=false`, 10 generations, 4 candidates, job `3503fbd9-eb8b-4b75-9f9e-342f690e2cc2`, candidate 2 (the others had loud grime, scratches or a doubled girt line). Style image `../reactor_core_wall_plain.png` (`style_copy` outline, detail, shading), the photo as a reference image ("the loading bay's dark charcoal wall cladding panels only"), palette `181425 262b44 3a4466 3e2731`. Prompt: "16-bit pixel art seamless tile for a side-view game background: the inside wall of a 1980s factory loading bay hall, seen straight on, like the reference photo's walls. Tall vertical insulated steel cladding panels in very dark charcoal grey, each panel about 32 px wide with a thin dark seam and a faint lit edge on its left, a slightly lighter horizontal steel girt line crossing the panels, a few small bolt heads, faint grime and scuffs at random spots. Cold, dark and plain. The panel seams fall on the tile edges so it tiles without a visible seam or pattern, nothing centered, no single focal object. No doors, no ledges, no shelves. Dark and calm, low contrast, background values only, flat shading with 2-3 tones, faint light from the top left, no outlines, no text, no characters."

## Features

Wall lamps and small stenciled plates, drawn pixel by pixel on the plain tile by `build_sheet.py` inside the feature area (x and y 36-91), no PixelLab: the lamp hangs on the girt line (y 64) and lights a fan of the cladding below it; the plates are lettered in a 3x5 stencil font defined in the script. See `docs/ART.md`, Background (Loading Bay).

Dropped: a forklift and two pallets of boxes (`create_image_pro`, jobs `8e46cdce` and `af6a6a16`), set on short pallet-rack beams. Things that stand on a floor read as furniture floating on the wall. Inpainting them into the tile (`inpaint_image_pro_flash`) had come back weak too.

## Crane hook

`game/levels/backgrounds/crane_hook.png` (32x1040) is drawn by `crane_hook.py`, no PixelLab: the chain (long enough that its top never shows in any resting view, from the crate low on screen 1 up to screen 7), the hook block, a hook from a pixel map and a crate in two slings. It hangs on the back wall as `CraneHook` (a `WallPiece`) in `level_22`.

## Dock door

`game/levels/backgrounds/dock_door.png` (48x336) is drawn by `dock_door.py`, no PixelLab: the side cutaway of the open roll-up door on screen 7 (see `docs/ART.md`, Background (Loading Bay)).

## Closed dock bays

`game/levels/backgrounds/dock_bays.png` (280x138) is drawn by `dock_bays.py`, no PixelLab, after the reference photo: three shut roll-up doors in black padded dock shelters beside screen 7's open door, with lamps and bay numbers, and the slab under the two that hang over the hall. It is `DockBays` (a `WallCover`) in level_28, at (120, 32). Redraw: `python art_source/backgrounds/loading_bay/dock_bays.py`. The crane hook was moved to x 200 so its chain hangs in the gap between the first two bays.

# Loading Bay background

The freight hall's back wall as 128x128 tiles in `game/levels/backgrounds/loading_bay_wall.png` (one row: the plain tile, then the features), held by `loading_bay_wall_tiles.tres` and laid out by `game/levels/backgrounds/section_wall.gd` (see `docs/ART.md`, Backgrounds). Reference: the user's loading dock photo, `art_source/reference/backgrounds/loading_bay_photo.png`.

Rebuild the sheet after changing a feature: `python art_source/backgrounds/loading_bay/build_sheet.py` from the repository root. Redraw screen 7's door: `python art_source/backgrounds/loading_bay/dock_door.py`.

## Plain tile

`loading_bay_plain.png`: `create_image_pro`, 128x128, `no_background=false`, 10 generations, 4 candidates, job `3503fbd9-eb8b-4b75-9f9e-342f690e2cc2`, candidate 2 (the others had loud grime, scratches or a doubled girt line). Style image `../reactor_core_wall_plain.png` (`style_copy` outline, detail, shading), the photo as a reference image ("the loading bay's dark charcoal wall cladding panels only"), palette `181425 262b44 3a4466 3e2731`. Prompt: "16-bit pixel art seamless tile for a side-view game background: the inside wall of a 1980s factory loading bay hall, seen straight on, like the reference photo's walls. Tall vertical insulated steel cladding panels in very dark charcoal grey, each panel about 32 px wide with a thin dark seam and a faint lit edge on its left, a slightly lighter horizontal steel girt line crossing the panels, a few small bolt heads, faint grime and scuffs at random spots. Cold, dark and plain. The panel seams fall on the tile edges so it tiles without a visible seam or pattern, nothing centered, no single focal object. No doors, no ledges, no shelves. Dark and calm, low contrast, background values only, flat shading with 2-3 tones, faint light from the top left, no outlines, no text, no characters."

## Features

Inpainting them into the tile's middle (`inpaint_image_pro_flash`, jobs `e35ae468`, `3e292c9d`, `a9aa46bf`, as for the other walls) came back weak: a forklift of a few lines, flat bright box blocks, a stray pallet jack. So each object is drawn on its own and set on the tile by `build_sheet.py`: centered in the feature area (x and y 36-91), standing on a dark pallet-rack beam it draws under it, and shaded one step down its ramp so it stays background.

`create_image_pro`, 56x56, transparent, 10 generations each for 16 candidates, no style image. Prompts end "Lit from the top left, flat shading with 2-3 tones per surface, chunky, grimy, readable, no dithering, no outline, transparent background, nothing else."

| Feature | Job, candidate | Palette | Prompt |
|---|---|---|---|
| `cand/forklift_4` | `8e46cdce-bc5c-4d5b-9c2a-2a157557ac75`, 4 | `181425 262b44 3a4466 5a6988 3e2731 733e39 b86f50` | A small old 1980s warehouse forklift truck parked, seen exactly from the side facing right, filling the canvas: a boxy body in faded worn orange-brown paint, a dark steel overhead guard cage over the empty seat, the tall dark steel mast at the front with its two forks lowered flat at the bottom, two chunky black tyres (a big front one and a smaller back one), a heavy counterweight at the back. |
| `cand/pallet_1`, `cand/pallet_8` | `af6a6a16-3b96-4ce9-8294-490bf5815098`, 1 and 8 | `181425 262b44 3a4466 3e2731 733e39 b86f50` | A shipping pallet loaded with a stack of cardboard boxes, seen straight on from the side, filling the canvas: a low slatted wooden pallet at the bottom with dark gaps between its blocks, on it three rows of brown cardboard boxes of two sizes, stacked a little unevenly, darker taped seams and flaps, a strap of plastic film around them. |

## Dock door

`game/levels/backgrounds/dock_door.png` (48x336) is drawn by `dock_door.py`, no PixelLab: the side cutaway of the open roll-up door on screen 7 (see `docs/ART.md`, Background (Loading Bay)).

# Props

The quiet gear at the dock-to-yard seam of the ending (`docs/ART.md`, section 5, Props). In the game: `game/props/sprites/ending/<name>.png`, placed as `Prop` nodes (`game/props/prop.gd`) in `game/ending/yard.tscn`.

Dropped (2026-12-13): props for the four level sections, one to three on every screen. On every platform's open end they read as a pattern sprinkled over the levels, not as rooms people worked in. Their sprites were removed from the game and their picks from `build_props.py`; the PixelLab objects below and the candidates in `raw/` remain, and commit 534a75b has the placed version.

## How they were made (2026-12-13)

PixelLab `create_1_direction_object`, view `sidescroller`, one call a section, each with a 32 px crop of that section's own platform and wall as the style image (`raw/style32_<section>.png`) and only that section's background colors as the palette. A 32 px style image gives 64 candidates for 10 generations; the picks are in `PICKS` in `build_props.py`, which cuts each pick free of what it copied from the style crop (floor strips under it, wall lines and stray stripe pixels beside it), crops it and checks it (Endesga 32 only, binary alpha). Run it from the repository root: `python art_source/props/build_props.py`.

| Section | Object id (32 px, used) | Palette |
|---|---|---|
| reactor_core | `97bc6aa6-93b0-4e14-809b-a10fa772b23e` | `181425 262b44 3a4466 5a6988 3e2731 733e39` |
| cooling_ventilation | `c1b69c74-c05b-4b71-a280-519edec48a59` | `181425 262b44 3a4466 5a6988 3e2731` |
| control_room | `0bd64711-4d16-4f77-b697-8384937eff33` | `181425 262b44 3a4466 5a6988 193c3e 265c42 3e2731` |
| loading_bay | `f695430a-227b-44e1-82e1-69f0344d6496` | `181425 262b44 3a4466 5a6988 3e2731 733e39` |
| ending | `cfd51af5-d110-405b-8c77-11de35572660` | `181425 262b44 3a4466 3e2731 733e39 b86f50` |

Description (per section, the room and what the prop stands on swapped in): "small quiet background prop for a 1980s nuclear plant's computer room, side view, standing on the raised floor, dark steel and grey-teal, low contrast, flat shading 2-3 tones, no outline, lit from the top left, sized to scale for a worker 48 px tall". The ending's: "...in its asphalt yard at golden hour ... lit from behind on the left by the low sun: a dark silhouette in dark navy and rust with a thin warm rim light only on its left and top edges". Each call listed 32 item descriptions (toolbox, gas cylinders, valve, swivel chair, filing cabinet, crate, pallet, weeds...); the full lists are in the PixelLab objects above.

Tried and not used: a first round at 64 px (objects `4bd3e0cc...`, `3264bc04...`, `f1c457fc...`, `1958a801...`, `2256f45a...`, 16 candidates each, in `raw/<section>/`) came out bigger than the 48 px worker; two `inpaint_image_pro_flash` attempts to draw props into the real dock-to-yard seam (`art_source/ending/raw/seam_props_*.png`) redrew a second copy of the fence.

Spent: 118 generations (50 at 64 px, 50 at 32 px, 18 on the seam inpaints).

## Placement

At the seam the yard's fence stands in front of anything placed right at the dock's end, so the ending's props stand where they show: a pallet on the dock floor's end and planks on the open asphalt past the gate. Two weed tufts out on the asphalt beside the planks were removed (2026-12-13): weeds grow at edges, and alone in the open they read as filler; the dock seam's own art has dry weeds in its gravel.

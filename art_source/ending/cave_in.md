# The loading bay's cave-in (the ending)

Behind the kneeling worker the factory's facade over the dock door breaks off below a jagged stump and comes down in slabs of steel cladding, concrete panels and beams that pile up and block the door, while chunks of it rain from above. `build_cave_in.py` (usage at its top) builds `game/ending/sprites/cave_in.png`, 16 frames of 128x256 in a row, played at 8 FPS by `CaveIn` in `game/ending/yard.tscn` (`yard.gd`, `_cave_in`). A frame covers the dock door's art (`game/levels/backgrounds/dock_door.png`) from its row 80 down to the floor, the door at x 16 in it; when the cave-in starts the door's own sprite is cut to its top 80 rows, so the frames draw the rest. Above the door art the facade goes on up to the top of the screen in `dock_door_top.png` (`art_source/backgrounds/loading_bay/dock_door.py`), which stays standing.

## Source

`raw/cave_in_pixellab.png`, `animate_image_pixminimax`, 16 frames, 128x256, `view="side"`, `no_background`, seed 57, 1 generation, job `fdd18cfc-cdd6-4099-96dc-316861f767ae`. First frame: the dock door's rows 80-335 at x 16 on a transparent 128x256 canvas (frame 0 of the sheet). Subject: "the side cutaway of a factory's dark navy-blue steel outer wall over an open loading dock doorway: a tall dark wall column with a roll-up door drum and a thin guide rail down to the ground"; initial pose: "the wall column stands intact, the doorway below it open". Prompt: "Side view, the building caves in: the dark steel wall column cracks and breaks apart a little below the top edge of the frame (the top of the column stays attached and still, with a jagged broken end), and everything below collapses: large flat slabs of dark navy-blue steel cladding, broken grey concrete wall panels and bent dark steel I-beams tumble and slide down, crashing onto the ground and piling up into a wide jumble of flat slabs, panels and beams leaning against each other, filling the doorway from the ground up to half the frame's height and spilling out to the right. Grey dust puffs off the impacts. No round rocks, no brown dirt or boulders: only flat slabs, plates, panels and beams. Ends still. Dark, low-contrast blue-grey colors. The ground line at the bottom stays flat."

The build snaps it to Endesga 32 and darkens what is too bright or too red for the background: `8b9bb4` `c0cbdc` to `5a6988`, `e4a672` `d77643` to `b86f50`, `a22633` to `733e39`.

Known flaws: a second door drum falls loose and rolls off to the bottom right, and some concrete panels keep pale outlines.

Not used (same first frame, 1 generation each):
- job `953a31f7-023e-461a-90f7-069fa9d867cf` (seed 21, 12 frames), the first version in the game: the wall crumbled into a heap of brown rubble that read as soil, not as the factory.
- job `e530dbee-d397-4bb5-bd4c-ef36161ea2a4` (seed 31, the prompt above), a narrow heap of round brown balls.
- job `d0685030-d8fa-4bd9-8751-04b5beb39592`, the whole column fell from the top of the frame, leaving the part above it hanging, and piled up as round boulders.
- job `6c791ff0-80a0-4960-84af-a81f11f44650` (seed 7), a small leaning stack of grey chunks that did not block the door.

## Falling debris

`game/ending/sprites/cave_in_debris.png`, 27 frames of 136x312 in a row, played once at 12 FPS by `CaveInDebris` in `yard.tscn` as the cave-in starts: steel chunks (4-10 px, 20 of them) and grit falling from the top of the screen past the facade and settling on the floor, in `181425` `262b44` `3a4466` `5a6988`. Made in the free VFX workbench, effect "JetGo cave-in debris" (`ffd9b9f0-feef-4be1-915a-ca53e66cdeec`), raw export `raw/cave_in_debris_vfx.png`, cut by `effects.py`.

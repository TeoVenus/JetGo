# The yard's sky, alive

What moves in the golden-hour sky over the yard (`game/levels/backgrounds/surface.png`, `Sky` in `game/levels/level_28.tscn`): the smoke plume over the ruins, embers and dust drifting up it, three far birds flying away, and a flock startled up by the cave-in.

## The plume

`game/ending/sprites/sky_plume.png`, 32 frames of 168x216 in rows of 8, the `plume` loop (8 FPS) of `game/ending/sprites/sky_frames.tres`, played by `Sky/Plume` in `level_28` over the sky at (0, 88). `build_plume.py` (usage at its top) makes it from the sky itself: inside the plume's outline each row of pixels slides sideways in slow waves that travel up the column, up to 2 px near its top. Only the sky's own pixels move, and a frame keeps only those that differ from the sky.

Not used: `animate_image_pixminimax` on the same patch of sky (job `25c4fdf6-93f8-4543-99bb-78113c66f519`, 16 frames, `no_background` false, its first frame also its last, seed 11, 2 generations). The plume swelled to twice its size and back, and about a tenth of the pixels, the buildings' included, were redrawn on every frame, so it shimmered.

## Embers and dust

`game/ending/sprites/sky_embers.png`, 48 frames of 320x252 in rows of 8, the `embers` loop (8 FPS) of `sky_frames.tres`, played by `Sky/Embers` over the sky at (0, 84). Made with PixelLab's VFX workbench (free), saved in My effects as "JetGo sky embers and dust" (effect `86efaacc-64ef-43db-a097-38fea6fae4f4`), export `raw/sky_embers_vfx.png`, built by `effects.py`. Three particle layers, all 1 px dots, drifting up and to the left with the plume:

- `embers`: 48 rising from the burning building, 1-2 px, in `feae34` `f77622` cooling to `733e39` `3e2731` (flame colors: the sky's own `d77643` `ead4aa` vanished into the plume).
- `embers_far`: 20 more from the ruins at the left.
- `dust`: 90 slow motes over the sun and the smoke, `733e39` `b86f50` `ead4aa`, blinking as they catch the light.

## The far birds

`game/ending/sprites/sky_bird.png`, built by `build_sky_birds.py`: one wingbeat (glide, wings up, glide, wings down) of 9x5 frames per row, a row per size: 9 px (the VFX workbench's flying `bird`), 5 px, 3 px and a dot. `SkyBirds` in `game/ending/yard.tscn` (`sky_birds.gd`) holds three of them where the sky picture had its three birds, which were painted out of it with the sky beside them. Once the yard comes into view they flap and drift slowly up and right, a size smaller every 4.5 s, until they are gone.

`SkyFlock` (`sky_flock.gd`) holds four more from the same sheet that never leave: they wheel slowly over the yard by the chimney all through the ending, like crows over the ruins, each on a flat ellipse (a circle seen from the side) of its own size, speed and way round, gliding and every few seconds beating their wings twice. They stay right of and below where the end card shows, at the two nearest sizes (the smaller ones read as specks).

## The cave-in flock

`game/ending/sprites/cave_in_birds.png`, 47 frames of 600x300 in rows of 6, played once at 12 FPS by `CaveInBirds` in `yard.tscn` as the loading bay caves in (`yard.gd`, `_cave_in`). A frame covers the yard view's sky from the door's right. VFX workbench, "JetGo cave-in birds" (effect `0dcfcc7c-baf7-4093-810e-1ff35e52fe5b`), export `raw/cave_in_birds_vfx.png` (its blank first frame dropped by `effects.py`): one particle layer of 16 flapping `bird` sprites in `3e2731`, travelling up and to the right from a line along the ruins' roofs, each a little off course and wandering.

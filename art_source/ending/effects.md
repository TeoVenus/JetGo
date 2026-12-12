# The ending's drawn effects

Smoke and dust in the yard (and, built the same way, the sky's embers and the cave-in's birds: `sky_life.md`), made with PixelLab's VFX workbench (free) from its drawn cartoon parts, which match the game's chunky flat shading better than its noise-style ones (tried first for the dust: ragged blobs). `effects.py` (usage at its top) turns each export into a row of frames in `game/ending/sprites/`, snapped to Endesga 32. `yard.gd` shows each one, plays it once at 12 FPS (`EFFECT_FPS`) and hides it.

## Door dust

`door_dust.png`, 28 frames of 202x99: the dust cloud rolling out of the dock door along the floor as it caves in, breaking up into clumps (`DoorDust`, its left at the door). Three `landing_dust` parts in `733e39 b86f50 c28569 e8b796` (outline `3e2731`) travelling right one after another, sizes 2.4, 2 and 1.6, and a `debris_burst` of rubble at the start; 30 frames at 12 FPS, the last two blank and dropped. Saved in My effects as "JetGo cave-in door dust" (effect `b4309b1e-99a3-4b17-9494-a8d17dd0bfd3`), export `raw/door_dust_vfx.png`.

## Jetpack puff

`jetpack_puff.png`, 18 frames of 51x57: the dying jetpack's last three coughs of smoke from its nozzle, drifting up and back (`JetpackPuff`, the first puff on the nozzle). Three `smoke_poof` parts in `262b44 3a4466 5a6988 8b9bb4`, sizes 0.45, 0.6 and 0.4, a beat apart. Saved as "JetGo jetpack dying puff" (effect `fb769504-8860-4835-b4e3-ac96045e7326`), export `raw/jetpack_puff_vfx.png`.

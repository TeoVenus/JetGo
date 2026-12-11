# What the opening's quake breaks

On screen 1, so the quake hits something: a chunk of ceiling crashes down onto the start platform's corner as he jumps in fright, kicks up dust and tumbles off the edge; steam starts hissing from the pipe at the reactor's base; and the snapped power cable hanging on the wall over the reactor, live again once the emergency power is back, spits sparks every 1.2-3.6 s for as long as screen 1 is in play. The reactor's instrument panel on the wall under the right catwalk shows it too: its six lamps chase calmly under the title, flicker haywire in the quake, die with the power and blink together on the emergency power (`game/intro/control_panel.gd` draws them). All in `game/intro/intro.tscn`, played by `intro.gd`; `quake_props.py` (usage at its top) builds the sprites in `game/intro/sprites/` from `raw/`, snapped to Endesga 32. No red anywhere: the sparks are white, yellow and amber, since red means a hazard and none of this is one.

## Ceiling chunk (PixelLab)

`ceiling_chunk.png`, 26x23. `create_image_pro` 32x32, 10 generations, 64 candidates (job `9d960fa4-e2db-4b08-a319-5120b4989013`, candidate 27), a crop of screen 1 as reference, the wall's steel and rust colors as palette: "one big jagged chunk of broken concrete ceiling slab torn loose in an earthquake, about 26 px wide and 18 px tall, with two bent rusty rebar rods sticking out of its broken edge and a scrap of riveted steel plate on its top...". Every candidate came out mirror-symmetric with a seam down the middle; 27, tilted, shows it least.

## Cable (PixelLab)

`cable.png`, 32x128: a black power cable on a bolted wall bracket, a dented clamp halfway, its torn end frayed into copper strands (from row 99). `create_image_pro` 32x128, 10 generations, 4 candidates (job `cc81c119-412d-46f6-9ccd-a1c31c9166c6`, candidate 3): "a thick black power cable snapped loose, hanging straight down from a bolted steel ceiling bracket at the very top, slightly kinked and swaying, its torn bottom end frayed with bare copper wire strands splaying out...". Hung left of the wall's round hatch, its end over the reactor pool, off the route.

## Instrument panel (PixelLab)

`control_panel.png`, 63x52: two dials, a meter, six lamp sockets (rows 27-30) and a row of toggles, bolted to the wall under screen 1's right catwalk at screen (515, 295). `inpaint_image_pro_flash` into a 128x128 crop of screen 1 at (472, 232) (`raw/control_panel_source.png`), mask x16 y60 96x56, the screen's right half as context, 6 generations; two seeds tried, seed 9 kept (job `eb438eee`, `raw/control_panel_pixellab.png`; seed 3 was job `d11d0a1b`): "old 1980s nuclear reactor instrument panel bolted flat onto the dark riveted steel wall ... two round analog dials with needles, a small boxy meter, a row of six tiny square indicator lamps (unlit, dark), a row of chunky toggle switches ... no outline, no text, no red". `quake_props.py` cuts out the changed pixels row by row and drops the platform tones `c0cbdc` and `8b9bb4` to `5a6988`, so it stays a background. The lamps are drawn in code, `feae34` and `fee761` only.

## Effects (PixelLab VFX, free)

Drawn parts, saved in My effects:
- `cable_sparks.png`, 7 frames of 37x43: "JetGo cable sparks" (effect `5047a29d-5148-4270-8f28-7318c6005fb3`), a `sparks_shower` thrown up and falling (angle -90) and a small `flash_burst`, `f77622 feae34 fee761 ffffff`. Its flash point sits on the cable's frayed end.
- `steam_leak.png`, 12 frames of 18x47, a loop: "JetGo steam leak" (effect `8bc481ca-fa66-4cdd-9800-5ef81bcdc268`), `steam_puffs` in background values `3a4466 5a6988 8b9bb4`.
- `chunk_dust.png`, 9 frames of 44x37: "JetGo chunk landing dust" (effect `29234da7-4d63-4cf9-a5a1-7f94d831785d`), `landing_dust` in `262b44 3a4466 5a6988 8b9bb4`.

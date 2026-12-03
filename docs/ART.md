# JetJetGoGo - Art

Production tracker for every visual asset in the game. Art direction (style, palette, resolution) lives in `docs/GDD.md` section 8, the full brief for making each asset (color roles, sizes, animation frames, workflow, concept prompts) in `docs/ART_BRIEF.md`; this file lists the individual assets and their status.

**Status:** ✅ Final · 🟡 Draft (in the game, not final yet) · ⬜ To do

## Principles

- **Readability first.** The player and every danger must be readable at a glance, at game speed, on every background.
- **One palette.** Only colors from the palette in the GDD. Consistency beats detail.
- **Judge in the game.** An asset is only final once it looks right in motion, next to everything else.
- **Source files are kept.** Every asset's working file (`.aseprite`, `.kra`, `.blend`, `.psd`) lives in `art_source/`, mirroring the game folders; only exported files go into the Godot project.

## Characters and objects

| Status | Asset | Size (px) | Animations (frames) | File | Source |
|:---:|---|---|---|---|---|
| 🟡 | Worker | 48x64 canvas (16x40 body) | White hazmat suit, from the outfit reference. Animations in `worker_frames.tres` (open it in the SpriteFrames panel for frames, speed and loop): idle (3, breathing loop), crouch (4, picked by charge power), launch (3), fly (4, loop), apex (1), fall (4, loop), land (3), skid (2, loop); mirrored to face left. To do: overcharge, bonk, teeter, restart. Replace the greybox squash and stretch in `player/player_fx.gd` with drawn frames (the sprite is never scaled, so it is off until then) | `game/player/sprites/worker_*.png`, `game/player/sprites/worker_frames.tres` | PixelLab, `art_source/player/worker_*.md` |
| 🟡 | Jetpack thrust flame | 16x24 | 3 sizes (big with a white core, medium, small) x 2 flicker frames in `thrust_flame_frames.tres`. Hangs from the nozzle; burns from the launch while the worker climbs fast, shrinking as the climb slows, out just before the apex (`player/player_fx.gd`). None in a skid | `game/player/sprites/thrust_flame.png`, `game/player/sprites/thrust_flame_frames.tres` | Drawn in code, `art_source/player/thrust_flame.py` |
| ⬜ | Over-charge warning | on the worker | violent shake, flashing red light | | |
| 🟡 | Fail: jetpack explosion | 96x124 frames, feet at (48, 112) | 19 frames, 1.1 s of motion then a hold (restart after `explode_restart_delay`, 1.2 s): skeleton flash, white flash, the blast swallowing the worker, then only his smouldering boots left standing while his hard hat tumbles back down onto them. Mirrored to face left. Separate `Explosion` node, played by `player/player_fx.gd` | `game/player/sprites/worker_explode.png`, `game/player/sprites/worker_explode_frames.tres` | PixelLab skeleton edit + VFX blast, composed in code: `art_source/player/worker_explode.md` |
| ⬜ | Fail: wall splat | about 48x64 | flattened against the wall, slides down | | |
| ⬜ | Fail: fall into the reactor | about 48x64 | splash and glow, helmet floats up | | |
| ⬜ | Debris (helmet, boots) | 16x16 each | bounce | | |

## Environment and tiles

| Status | Asset | Size (px) | Notes | File | Source |
|:---:|---|---|---|---|---|
| 🟡 | Reactor Core tileset | 48x48 9-slices, 16 px grid | Style test: the catwalk 9-slice, used for every platform, not yet approved. To do: machine block, start platform, walls, reactor glow below | `game/platform/platform_catwalk.png` | Drawn in code, `art_source/platform/platform_catwalk.py` |
| ⬜ | Reactor Core background | 640x360 layers | parallax machinery, gets more damaged per level | | |
| ⬜ | Coolant Pumps tileset | 48x48 9-slices, 16 px grid | pipes, tanks, flooded floor | | |
| ⬜ | Coolant Pumps background | 640x360 layers | parallax pipes and pumps | | |
| ⬜ | Electrified screen walls | 16 px wide, full screen height | The left and right screen edges kill (wall splat), platforms do not, so the walls must look deadly at a glance. One look per section in the hazard warning color: Reactor Core electric fence with arcing sparks, Coolant Pumps live cables spitting into puddles, Assembly Line sparking busbars, Smokestacks scorching hot chimney walls. Warning signs vary per level (high voltage, skull, "KEEP OFF") | | |
| ⬜ | Start and exit platform markers | 32x32 | exit must read as "go here" (e.g. hatch, arrow sign) | | |
| ⬜ | Falling debris (background) | various | girders, panels, machine parts falling behind the level | | |
| ⬜ | Warning lights | 16x16 | flashing, used in the collapse ambience | | |
| ⬜ | Assembly Line tileset and background | 48x48 9-slices, 16 px grid | conveyors, robot arms, crushers (Milestone 5) | | |
| ⬜ | Smokestacks tileset and background | 48x48 9-slices, 16 px grid | chimneys, open sky at the top (Milestone 5) | | |

## UI and effects

| Status | Asset | Size (px) | Notes | File | Source |
|:---:|---|---|---|---|---|
| ⬜ | Thrust gauge panel | about 96x48 | 80s control panel housing for the digits | | |
| ⬜ | 7-segment digits | about 10x18 per digit | 0-9, "x" and decimal point; each segment can flicker for the glitch | | |
| 🟡 | Aim arrow | about 50 px long | Dotted arrow toward the cursor at the exact aim, drawn in code pixel by pixel (never rotated), always steel | `game/player/aim_arrow.gd` | PixelLab head design, `art_source/player/aim_arrow.md` |
| 🟡 | Charge meter | 40x12 | 80s panel gauge above the head while charging. The fill is drawn in code and shows launch power: yellow while charging, red at full, flashing brighter red with the jetpack lamp in the over-charge warning | `game/player/sprites/charge_meter.png`, `game/player/charge_meter.gd` | PixelLab housing, `art_source/player/charge_meter.md` |
| ⬜ | Attempt counter | text | m5x7 | | |
| ⬜ | Title logo | about 320x96 | JetJetGoGo | | |
| ⬜ | Menu buttons and panels | various | m5x7 text, m6x11 headings | | |
| ⬜ | Particles: sparks, steam, dust | 4-8 px | launch, landing, collapse. Greybox dust puffs (2-4 px squares) at launch and landing, sized by landing speed, in `player/player_fx.gd` | | |
| ⬜ | itch.io cover image | 630x500 | plus screenshots and a short GIF | | |

## Workflow

1. **Style test first.** Make one character and one background tile, put them in the game together, and adjust palette and proportions before making anything else.
2. **Key poses, then in-betweens.** For each animation, draw the extreme poses first, check the timing in the game, then fill in the frames between them.
3. **Export** sprite sheets or single frames into the feature's folder in the Godot project (e.g. `player/sprites/worker_idle.png`), with nearest-neighbor filtering for pixel art.
4. **Review as a set.** Once a section's assets are in the game, look at them all together and fix whatever does not belong: palette use, shading and outline style, light direction, detail density, foreground/background contrast.

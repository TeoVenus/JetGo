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
| ⬜ | Worker | 16x24 | idle, charging (shake builds up, crouches deeper with power), flying (stretched when fast, round at the top of the arc), landing (squash), teeter. Match the greybox squash and stretch in `player/player_fx.gd`, or replace it with drawn frames | | |
| ⬜ | Jetpack thrust flame | about 8x8 | launch burst, short trail. Greybox: a shrinking line opposite the launch, in `player/player_fx.gd` | | |
| ⬜ | Over-charge warning | on the worker | violent shake, flashing red light | | |
| ⬜ | Fail: jetpack explosion | about 32x32 | blast, soot-blackened worker blinking, skeleton flash, boots left behind | | |
| ⬜ | Fail: wall splat | about 24x24 | flattened against the wall, slides down | | |
| ⬜ | Fail: fall into the reactor | about 24x32 | splash and glow, helmet floats up | | |
| ⬜ | Debris (helmet, boots) | 8x8 each | bounce | | |

## Environment and tiles

| Status | Asset | Size (px) | Notes | File | Source |
|:---:|---|---|---|---|---|
| ⬜ | Reactor Core tileset | 16x16 tiles | platforms, walls, catwalks, reactor glow below | | |
| ⬜ | Reactor Core background | 320x180 layers | parallax machinery, gets more damaged per level | | |
| ⬜ | Coolant Pumps tileset | 16x16 tiles | pipes, tanks, flooded floor | | |
| ⬜ | Coolant Pumps background | 320x180 layers | parallax pipes and pumps | | |
| ⬜ | Electrified screen walls | 16x16 tiles, full screen height | The left and right screen edges kill (wall splat), platforms do not, so the walls must look deadly at a glance. One look per section in the hazard warning color: Reactor Core electric fence with arcing sparks, Coolant Pumps live cables spitting into puddles, Assembly Line sparking busbars, Smokestacks scorching hot chimney walls. Warning signs vary per level (high voltage, skull, "KEEP OFF") | | |
| ⬜ | Start and exit platform markers | 16x16 | exit must read as "go here" (e.g. hatch, arrow sign) | | |
| ⬜ | Falling debris (background) | various | girders, panels, machine parts falling behind the level | | |
| ⬜ | Warning lights | 8x8 | flashing, used in the collapse ambience | | |
| ⬜ | Assembly Line tileset and background | 16x16 tiles | conveyors, robot arms, crushers (Milestone 5) | | |
| ⬜ | Smokestacks tileset and background | 16x16 tiles | chimneys, open sky at the top (Milestone 5) | | |

## UI and effects

| Status | Asset | Size (px) | Notes | File | Source |
|:---:|---|---|---|---|---|
| ⬜ | Thrust gauge panel | about 48x24 | 80s control panel housing for the digits | | |
| ⬜ | 7-segment digits | about 5x9 per digit | 0-9, "x" and decimal point; each segment can flicker for the glitch | | |
| ⬜ | Nozzle angle indicator | about 16x16 | shows the aimed launch angle | | |
| ⬜ | Charge meter | about 32x6 | fills while holding, flashes red past full | | |
| ⬜ | Attempt counter | text | m5x7 | | |
| ⬜ | Title logo | about 160x48 | JetJetGoGo | | |
| ⬜ | Menu buttons and panels | various | m5x7 text, m6x11 headings | | |
| ⬜ | Particles: sparks, steam, dust | 2-4 px | launch, landing, collapse. Greybox dust puffs (1-2 px squares) at launch and landing, sized by landing speed, in `player/player_fx.gd` | | |
| ⬜ | itch.io cover image | 630x500 | plus screenshots and a short GIF | | |

## Workflow

1. **Style test first.** Make one character and one background tile, put them in the game together, and adjust palette and proportions before making anything else.
2. **Key poses, then in-betweens.** For each animation, draw the extreme poses first, check the timing in the game, then fill in the frames between them.
3. **Export** sprite sheets or single frames into the feature's folder in the Godot project (e.g. `player/player_idle.png`), with nearest-neighbor filtering for pixel art.
4. **Review as a set.** Once a section's assets are in the game, look at them all together and fix whatever does not belong: palette use, shading and outline style, light direction, detail density, foreground/background contrast.

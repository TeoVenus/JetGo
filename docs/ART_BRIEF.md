# JetJetGoGo - Art brief

The art director's brief: what every asset must look like and how it gets made. Style rules come from `docs/GDD.md` section 8, the asset list and status live in `docs/ART.md`. Items marked **Proposed** still need the owner's OK.

## 1. The game in one paragraph (read this first)

A one-button pixel-art platformer. A small reactor worker with a faulty company-issue diesel jetpack climbs out of a collapsing 1980s nuclear factory, one hop at a time. The player holds to charge and releases to launch; aiming follows the mouse. Every level is a single 640x360 screen. Failing is frequent and must be funny (cartoon slapstick, never gore): the worker is a lovable underdog, the factory is falling apart around him. Others have left already.

**Tone words:** chunky, grimy, warm, 80s industrial, readable.
**Not:** realistic, grimdark, neon cyberpunk, cute-chibi, glossy, painterly.
**References:** 80s industrial safety posters and warning signs, retro arcade cabinet art, Soviet-era and 80s control rooms (beige panels, chunky knobs, 7-segment displays).

## 2. Hard technical rules

| Rule            | Value                                                                                                                                              |
| --------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| Base resolution | 640x360, scaled up by whole numbers only (2x at 720p, 3x at 1080p, 4x at 1440p). One art pixel is always one screen pixel at 1x.                  |
| Pixel grid      | Every asset drawn at native size, pixel by pixel. No rotation, scaling, blur or anti-aliasing applied by tools; no sub-pixel or mixed pixel sizes. |
| Palette         | [Endesga 32](https://lospec.com/palette-list/endesga-32) only. Load it as the palette in the editor and never pick a color outside it.             |
| Outline         | 1 px outline in `181425` on the worker, debris and foreground objects. Platforms: no outline, edges made by value. Backgrounds: no outline.        |
| Light           | From the top left, everywhere. Highlights top and left, shadows bottom and right.                                                                  |
| Shading         | Flat, 2 to 3 tones per material (base, shadow, highlight). No dithering on sprites; light dithering allowed only in large background areas.        |
| Tiles           | 16 px grid. Platforms in the levels are multiples of 16 px (e.g. 128x32, 80x64).                                                                   |
| Transparency    | PNG with alpha, fully transparent or fully opaque pixels only.                                                                                     |

## 3. Color roles

Every color has one job. This is what keeps the game readable at speed.

| Role                       | Endesga colors                                                                                                                                                  | Notes                                                                                     |
| -------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| Background, far            | `181425` `262b44`                                                                                                                                               | Darkest values. Silhouettes only.                                                         |
| Background, near machinery | `3a4466` `5a6988` (`3e2731` `733e39` for rust)                                                                                                                  | Never brighter than `5a6988`, so it never competes with platforms.                        |
| Platforms                  | top edge `c0cbdc`, body `8b9bb4` `5a6988`, underside shadow `3a4466`, rust `b86f50` `733e39`                                                                    | The 2-4 px top edge is the brightest thing in its area: "you can stand here".             |
| Worker                     | jumpsuit `f77622` / `be4a2f` / `733e39`, hard hat `feae34` / `f77622`, skin `e8b796` / `c28569`, goggles `2ce8f5`, jetpack steel `c0cbdc` / `8b9bb4` / `5a6988` | The warmest, most saturated thing on screen.                                              |
| Thrust flame               | `fee761` `feae34` `f77622`, white `ffffff` core only at launch                                                                                                  |                                                                                           |
| Hazard (kills)             | `e43b44`, flashing `ff0044`, with `ffffff` arc cores                                                                                                            | Used by hazards and nothing else. No red on the worker, platforms or decoration.          |
| Exit ("go here")           | `63c74d` `3e8948`                                                                                                                                               | Used by the exit and nothing else.                                                        |
| Reactor glow, far below    | `0099db` `2ce8f5` `124e89`                                                                                                                                      | The blue glow of reactor water (Cherenkov light). Never green: green belongs to the exit. |
| Gauge and UI               | lit `fee761`, unlit segments `3e2731`, panel `262b44` `3a4466`                                                                                                  | The gauge number is the most readable thing on screen.                                    |

## 4. The worker (hero sprite)

**Character:** a short, stocky, middle-aged man, a reactor worker tired of this job. The look below is **Proposed** until the concept sketch is approved. Oversized yellow hard hat, round goggles pushed up or over the eyes, orange coveralls with a name patch, chunky boots. On his back: a dented, cheap company-issue jetpack built around a fire-extinguisher-sized steel tank, one patched exhaust nozzle pointing down, a pressure dial and a red warning lamp on top. The helmet and boots must be separate readable shapes (they fly off in fails).

**Size:** body about 16x40 px (the collision box, as wide as the boots), drawn on a **48x64 canvas** so squash, stretch, the jetpack and small effects fit. Pivot: feet at bottom center, the same pixel in every frame. Roughly 2.5 heads tall: the hat and head are a third of the height.

**Facing:** drawn facing right; the game mirrors it for left. He faces the side he is aiming or flying toward.

**Aiming:** the exact aim is shown by a separate aim arrow (UI, see section 7), so the body only needs a few lean poses: **up** (60-120 deg), **diagonal** (20-60), **level** (-20 to 20), **down** (below -20). The jetpack nozzle points away from the aim, where the thrust comes out.

**Jetpack: designed with the worker, drawn on its own layers.** The jetpack is part of the character's silhouette and moves with every pose (it jiggles in idle, rattles in the charge, tilts with the lean), so it is drawn in the same frames as the body and exported as **one sprite**. In the source file every part has its own layer, so it can be redrawn, recolored or hidden without touching the rest:

| Layer (top to bottom) | Contents                                      |
| --------------------- | --------------------------------------------- |
| `outline`             | Optional: the 1 px outline, if kept separate  |
| `hat`                 | Hard hat (also exported alone as fail debris) |
| `head`                | Face, goggles                                 |
| `arm_front`           | The arm nearest the viewer                    |
| `body`                | Coveralls, torso, legs                        |
| `boots`               | Both boots (also exported alone as debris)    |
| `jetpack`             | Tank, straps, dial, nozzle                    |
| `jetpack_lamp`        | The red warning lamp, lit and unlit           |
| `arm_back`            | The far arm, behind the jetpack               |

Only things that move on their own are **separate sprites in the game**: the thrust flame, the aim arrow, the charge meter, the debris pieces and the particles.

**Squash and stretch (Proposed):** drawn into the frames instead of scaling the sprite in code (scaling breaks the pixel grid). The greybox code effect in `player/player_fx.gd` is removed when these frames land.

### Animation list

Frame times at 60 fps. Draw key poses first, test them in the game, then add in-betweens.

| Animation  | Frames                              | Timing           | Description                                                                                                                                    |
| ---------- | ----------------------------------- | ---------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| idle       | 4 per lean pose (x4 poses)          | 150 ms, loop     | Breathing, the jetpack putters: tank jiggles 1-2 px, a tiny smoke puff from the nozzle every other loop.                                         |
| charge     | 3 intensities x 2 frames (x4 poses) | 50-80 ms, loop   | Crouches deeper with power; low: steady, mid: rattling, high: knees wobble, cheeks puffed, sparks at the nozzle. The code picks the intensity. |
| overcharge | 2 frames                            | 50 ms, loop      | Eyes wide, hat lifting off the head, the jetpack lamp `ff0044` on/off. Played on top of the shaking the code already does.                     |
| launch     | 2 frames                            | 50 ms each       | Deep crouch, then full stretch upward (legs straight, arms down).                                                                              |
| fly up     | 2 frames                            | 100 ms, loop     | Stretched, arms flailing, flame trail (separate sprite).                                                                                       |
| apex       | 1 frame                             |                  | Round, arms out, "uh-oh" face. Shown near the top of the arc.                                                                                  |
| fall       | 2 frames                            | 100 ms, loop     | Arms up, hat rising off the head.                                                                                                              |
| land       | 2 frames                            | 50 ms, then idle | Squash (1 frame), slight overshoot, back to idle.                                                                                              |
| skid       | 2 frames                            | 80 ms, loop      | Leaning back, boots dragging, 2-4 px sparks behind the heels.                                                                                  |
| bonk       | 2 frames                            | 60 ms, then fall | Squashed against the surface, then dazed with 4-6 px stars circling.                                                                           |
| teeter     | 4 frames                            | 100 ms, loop     | On a ledge: arms windmilling, one foot in the air.                                                                                             |
| restart    | 4 frames                            | 60 ms            | Pops back in: puff of smoke, the jetpack cranks (tank shakes), lands in idle.                                                                  |

### Fail animations (cartoon, never realistic)

| Fail       | Canvas                 | Frames  | Description                                                                                                                                                                                                                           |
| ---------- | ---------------------- | ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Explosion  | 96x124                 | about 19 | One frame of skeleton flash (white bones on `181425`) right at the blast, a flash-white silhouette, the blast swallowing the worker, then only his smouldering boots left standing (charred sock stumps with embers, smoke wisps) while the hard hat tumbles back down and lands on them. |
| Wall splat | 48x64                  | about 6 | Flattened flat against the fence, electric skeleton flash, slides down leaving a soot smear.                                                                                                                                          |
| Slam       | 48x64                  | about 5 | Accordioned into the floor, hat pops up, jetpack coughs a smoke ring.                                                                                                                                                                 |
| Fall       | (uses "fall") + debris |         | Tumbling off the bottom of the screen; the hat stays visible a moment longer.                                                                                                                                                         |

### Debris

16x16 each: hard hat, left boot, right boot, a bolt, a spring. They bounce in the fail animations and can be left behind.

### The first drawing

The first thing to ask for, before any animation: **one frame of the worker standing idle, facing right, at native size**, with the jetpack, on the layers listed above.

- Canvas 48x64, Endesga 32 palette, feet on the bottom row of pixels at the horizontal center.
- The boots inside a 16x40 box (the collision box), so the worker only stands where his boots do: the hat may poke out above it, the jetpack to the left and the belly and hands about 4 px to the right.
- Delivered as the `.aseprite` file plus a PNG at 1x and at 4x, and a screenshot of it standing on a grey platform on the `181425` background, at 1x and 4x.
- Optional, and first if the look is still open: a loose concept sketch at any size (front and side view, the jetpack from behind), so the design can be agreed before pixels are placed.

It is judged on three questions: is he readable as a worker with a jetpack at 1x, is the jetpack readable as a separate object, and does he pop against the dark background. Once approved, the next drawings are the key poses: charge (deep crouch), launch (full stretch), apex and fall. The idle loop and in-betweens come after those work in the game.

## 5. Environment

**Platforms (Proposed: 9-slice, not a tileset).** Level platforms come in any size that is a multiple of 16 px (112x60, 128x32, 80x64...), so each platform style is drawn once as a small 48x48 image split into a 3x3 grid of 16x16 pieces. The engine (a `NinePatchRect` set to tile) builds any size from it: the 4 corners are drawn once, the 4 edges repeat along the sides, the center repeats to fill. The artist draws one image per style and every platform in every level uses it. Make each style at 48x48 with 16 px slices:

- **Catwalk grate** (32 px tall platforms): steel grate top with a bright `c0cbdc` lip, a darker steel underside, rivets, hazard-free yellow paint only on the end caps.
- **Machine block** (tall platforms, e.g. 80x64): riveted steel housing, small dials or vents in the middle tile, rust streaks running down.
- **Start platform** (the first level's floor): concrete with a painted floor line.
- **Exit platform:** a catwalk with a green `63c74d` lit hatch or a green arrow sign standing on it; it must read as "go here" from across the screen.

**Electrified walls.** The left and right screen walls are 16 px wide and full height. Make a 16x32 strip that tiles vertically, plus a 4-frame animation (80 ms) of white-and-red arcs jumping between the posts, and 3-4 warning signs (16x16 or 32x32: lightning bolt, skull, "KEEP OFF") placed on top. They must look deadly instantly and look nothing like a platform.

**Background (Reactor Core).** 640x360, 2 layers:

- **Far:** silhouettes of the reactor hall in `181425` / `262b44`: cooling towers inside, gantry cranes, huge pipes, a giant cracked "SAFETY FIRST - 0 DAYS SINCE LAST ACCIDENT" board.
- **Near:** dimly lit machinery in `3a4466` / `5a6988`: control panels with tiny blinking lights (2-frame animations), cable bundles, hanging chains, cracks. More damage on higher levels.
- **Glow:** the reactor's light rising from below the bottom edge (see the color roles).
- Keep the middle of the screen calm: platforms live there.

## 6. Effects

| Effect       | Size | Frames             | Description                                                                                                     |
| ------------ | ---- | ------------------ | --------------------------------------------------------------------------------------------------------------- |
| Thrust flame | 16x24 | 3 sizes x 2 frames | Puff of yellow-orange fire with a dark smoke edge, out of the nozzle. Big at launch, shrinking trail in flight. |
| Dust puff    | 16x16 | 4                  | Landing and launch, grey `8b9bb4`.                                                                              |
| Sparks       | 4x4  | 3                  | Charge, skid, bonk, walls.                                                                                      |
| Smoke ring   | 16x16 | 4                  | Diesel coughs, slam.                                                                                            |
| Stars        | 6x6  | 2                  | Bonk daze.                                                                                                      |

## 7. UI

| Asset              | Size                                  | Description                                                                                                                                                     |
| ------------------ | ------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Thrust gauge panel | about 96x48                           | A battered beige-and-steel control panel housing with screws and a "THRUST" label plate, a dark window for the digits.                                          |
| 7-segment digits   | 10x18 per digit                       | 0-9, "x", decimal point. Lit `fee761`, unlit `3e2731` (ghost segments always visible). Each segment a separate shape so the glitch can flicker single segments. |
| Aim arrow          | about 50 px long                      | A dotted arrow from the worker toward the cursor, at the exact aimed angle: drawn by the game pixel by pixel (1 px `181425` outline, steel `c0cbdc` / `8b9bb4`, white tip), never a rotated image. It stays steel while charging; the charge meter shows power and warning. |
| Charge meter       | 40x12                                 | Above the worker's head: a steel panel housing with a dark `262b44` window, filled by the game pixel by pixel: yellow `fee761` while charging, red `e43b44` at full, flashing `ff0044` with the jetpack lamp past full. |
| Title logo         | about 320x96                          | "JetJetGoGo" in chunky 80s chrome-and-hazard-stripe lettering, with a little jetpack flame.                                                                     |

## 8. How it gets made

1. **Concept (optional, with AI image tools or sketches).** Use the prompts in section 9 to explore the worker's look and the factory mood. Output of general image models is **reference only**: its pixel grid is broken, its colors are off-palette and its sizes are wrong.
   **PixelLab** (the pixel-art generator, used through its MCP tools) may make game art, but only as a draft: it goes into the game once it passes every check of section 2 (native size, clean pixel grid, Endesga 32 only, outline and shading rules, alpha fully on or off). The steps and checks are in `.claude/skills/pixellab-art/SKILL.md`. Its art is judged like hand-drawn art (step 2 and step 6).
2. **Style test.** In Aseprite (or LibreSprite), with the Endesga 32 palette loaded, draw the worker idle frame (see "The first drawing") and one catwalk platform. Put both into the game on the Reactor Core background color and check readability at 1x and 4x. Adjust before anything else gets drawn.
3. **Key poses.** For each animation, draw the extreme poses, export, check the timing in the game, then draw the in-betweens.
4. **Files.** One `.aseprite` per object in `art_source/` mirroring the game folders (e.g. `art_source/player/worker.aseprite`), one tag per animation, named exactly as in the tables above (`idle_up`, `charge_level_2`, `land`...). For PixelLab art, the source is a note at `art_source/<feature>/<asset>.md` with the PixelLab ids and the prompt used, so it can be regenerated or edited.
5. **Export.** Sprite sheet PNG (packed, no padding needed for 9-slices) plus Aseprite's JSON into the feature's folder in the Godot project (e.g. `game/player/sprites/worker_idle.png`). Godot uses nearest-neighbor filtering project-wide.
6. **Review as a set.** Once a section is in, look at everything together and fix what does not belong.

## 9. Prompts for concept images (reference only)

Use these with any image model. They describe the mood and design; they are not production art.

**Worker character sheet:**

> 16-bit pixel art character sheet of a short, stocky, middle-aged man, a 1980s nuclear reactor worker, comic and lovable, oversized yellow hard hat, round goggles, orange coveralls with a name patch, chunky brown boots, a dented cheap steel jetpack on his back built around an old tank with one patched exhaust nozzle, a pressure dial and a red warning lamp. Side view facing right. Poses: standing, crouching to jump, flying upward with a small flame, falling with arms up, squashed on landing, soot-blackened and blinking after an explosion. Limited retro palette, dark purple-black outlines, flat shading lit from the top left, plain dark background, no text.

**Reactor Core level mood:**

> 16-bit pixel art side-view game screen, 640x360, inside a collapsing 1980s nuclear reactor hall at night, dark blue-grey machinery silhouettes, cooling pipes, gantry cranes, cracked control panels with tiny blinking lights, a faint blue glow rising from below, a few grey steel catwalk platforms with bright top edges floating in the middle of the screen, red electric fences on the left and right screen edges with warning signs, a green-lit exit hatch on the top-right platform. Comic, grimy, readable, limited retro palette, no characters, no text.

**Explosion fail gag:**

> 16-bit pixel art comic gag sequence, a short reactor worker with a yellow hard hat whose jetpack just exploded: cartoon blast ring, then the worker standing completely soot-black with white blinking eyes and his hard hat drifting back down onto his head, boots left smoking. Slapstick, not gory. Limited retro palette, dark outlines, plain dark background.

**Prompt for a human pixel artist** (if commissioning): send sections 1-7 of this file, the Endesga 32 palette link, and a screenshot of the greybox game. Ask for the style test (step 2) first, as a paid milestone, before the full set.

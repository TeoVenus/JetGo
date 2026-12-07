# JetJetGoGo - Art

Everything about the game's visuals: the direction, the hard rules, what every asset must look like, how it gets made, and the list of assets with their status. Items marked **Proposed** still need the owner's OK.

**Status:** ✅ Final · 🟡 Draft (in the game, not final yet) · ⬜ To do

## 1. Direction

A one-button pixel-art platformer. A small reactor worker with a faulty company-issue diesel jetpack climbs out of a collapsing 1980s nuclear factory, one hop at a time. The player holds to charge and releases to launch; aiming follows the mouse. Every level is a single 640x360 screen. Failing is frequent and must be funny (cartoon slapstick, never gore): the worker is a lovable underdog, the factory is falling apart around him. Others have left already.

- **Visual direction:** 80s industrial with a comic edge. Chunky machines, rust and safety yellow, glowing monitors.
- **Tone words:** chunky, grimy, warm, 80s industrial, readable.
- **Not:** realistic, grimdark, neon cyberpunk, cute-chibi, glossy, painterly.
- **References:** 80s industrial safety posters and warning signs, retro arcade cabinet art, Soviet-era and 80s control rooms (beige panels, chunky knobs, 7-segment displays).
- **Gore is cartoon, never realistic:** soot-blackened worker blinking in a smoke cloud, boots and helmet left behind, a skeleton flash, bouncy limbs. Slapstick, not grim.

**Principles:**

- **Readability first.** The player and every danger must be readable at a glance, at game speed, on every background. Platform tops and the player always stand out from the background. The gauge number is the most readable thing on screen.
- **One palette.** Consistency beats detail.
- **Judge in the game.** An asset is only final once it looks right in motion, next to everything else.
- **Source files are kept.** Every asset's working file lives in `art_source/`, mirroring the game folders; only exported files go into the Godot project.

## 2. Hard technical rules

| Rule            | Value                                                                                                                                              |
| --------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| Base resolution | 640x360, scaled up by whole numbers only (2x at 720p, 3x at 1080p, 4x at 1440p). One art pixel is always one screen pixel at 1x. Chosen over 320x180 for twice the detail in every sprite. |
| Pixel grid      | Every asset drawn at native size, pixel by pixel. No rotation, scaling, blur or anti-aliasing applied by tools; no sub-pixel or mixed pixel sizes. |
| Palette         | [Endesga 32](https://lospec.com/palette-list/endesga-32) only. Load it as the palette in the editor and never pick a color outside it. Colors drawn in code follow the same rule. |
| Outline         | 1 px outline in `181425` on the worker, debris and foreground objects. Platforms: no outline, edges made by value. Backgrounds: no outline.        |
| Light           | From the top left, everywhere. Highlights top and left, shadows bottom and right.                                                                  |
| Shading         | Flat, 2 to 3 tones per material (base, shadow, highlight). No dithering on sprites; light dithering allowed only in large background areas.        |
| Tiles           | 16 px grid. Platforms in the levels are multiples of 16 px (e.g. 128x32, 80x64).                                                                   |
| Transparency    | PNG with alpha, fully transparent or fully opaque pixels only.                                                                                     |
| Fonts           | m5x7 for HUD and menu text, m6x11 for headings (both by Daniel Linssen, made for low resolutions, very readable numbers). m6x11 is in `game/shared/fonts/` (from managore.itch.io/m6x11, "free to use with attribution": credit "a font by Daniel Linssen" on the credits screen), imported with no antialiasing, hinting or subpixel positioning, used at 16 and 32 px only. Check m5x7's license before adding it. The gauge digits are not a font (see 7). |

## 3. Color roles

Every color has one job. This is what keeps the game readable at speed. Endesga 32 has rust oranges, safety yellow, steel blues and greys, and bright cyan-blues for the reactor glow, enough for each section to have its own mood.

| Role                       | Endesga colors                                                                                                                                                  | Notes                                                                                     |
| -------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| Background, far            | `181425` `262b44`                                                                                                                                               | Darkest values. Silhouettes only.                                                         |
| Background, near machinery | `3a4466` `5a6988` (`3e2731` `733e39` for rust)                                                                                                                  | Never brighter than `5a6988`, so it never competes with platforms.                        |
| Platforms                  | top edge `c0cbdc`, body `8b9bb4` `5a6988`, underside shadow `3a4466`, rust `b86f50` `733e39`                                                                    | The 2-4 px top edge is the brightest thing in its area: "you can stand here".             |
| Worker                     | jumpsuit `f77622` / `be4a2f` / `733e39`, hard hat `feae34` / `f77622`, skin `e8b796` / `c28569`, goggles `2ce8f5`, jetpack steel `c0cbdc` / `8b9bb4` / `5a6988` | The warmest, most saturated thing on screen.                                              |
| Thrust flame               | `fee761` `feae34` `f77622`, white `ffffff` core only at launch                                                                                                  |                                                                                           |
| Hazard (kills)             | `e43b44`, flashing `ff0044`, with `ffffff` arc cores                                                                                                            | Used by hazards and nothing else. No red on the worker, platforms or decoration.          |
| Exit ("go here")           | `63c74d` `3e8948`                                                                                                                                               | Used by the exit and nothing else.                                                        |
| Reactor glow and coolant   | `0099db` `2ce8f5` `124e89`                                                                                                                                      | The blue glow of reactor water (Cherenkov light), and the coolant behind the Cooling and Ventilation pipes' glass windows. Never green: green belongs to the exit. |
| Gauge and UI               | lit `fee761` on black `181425` glass, unlit segments not drawn, panel `262b44` `3a4466`                                                                                          | The gauge number is the most readable thing on screen.                                    |

## 4. The worker (hero sprite)

**Character:** a short, stocky, middle-aged man, a reactor worker tired of this job. Oversized yellow hard hat, round goggles pushed up or over the eyes, coveralls with a name patch, chunky boots (the drawn sprite wears a white hazmat suit, from the outfit reference in `art_source/reference/`). On his back: a dented, cheap company-issue jetpack built around a fire-extinguisher-sized steel tank, one patched exhaust nozzle pointing down, a pressure dial and a red warning lamp on top. The helmet and boots must be separate readable shapes (they fly off in fails).

**Size:** body about 16x48 px (the collision box, as wide as the boots and from the boots to the top of the hard hat as he stands, so a bump under a platform comes where his head is), drawn on a **48x64 canvas** so squash, stretch, the jetpack and small effects fit. Pivot: feet at bottom center, the same pixel in every frame. Roughly 2.5 heads tall: the hat and head are a third of the height. The boots stay inside the 16x48 box, so the worker only stands where his boots do: frames drawn taller than he stands (flying, falling) poke the hat out above it, the jetpack to the left and the belly and hands about 4 px to the right. Deadly surfaces (the electric walls) kill as soon as his drawn body touches them, not the box: from the jetpack's back, 18 px left of the feet column, to the mask and hands, 16 px right of it (`Player.HURT_BACK` and `HURT_FRONT`, mirrored when facing left). Update those if a redraw changes how wide he is.

**Facing:** drawn facing right; the game mirrors it for left. He faces the side he is aiming or flying toward.

**Aiming:** the exact aim is shown by a separate aim arrow (UI, see 7), so the body only needs a few lean poses: **up** (60-120 deg), **diagonal** (20-60), **level** (-20 to 20), **down** (below -20). The jetpack nozzle points away from the aim, where the thrust comes out.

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

The plan for each animation; what is in the game so far is in the asset list (8). Frame times at 60 fps. Draw key poses first, test them in the game, then add in-betweens.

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
| teeter     | 4 frames                            | 100 ms, loop     | On a ledge, facing the drop: the back boot planted, the front boot dangling over the edge, the near arm windmilling (back, up, forward, down). |
| restart    | 4 frames                            | 60 ms            | Pops back in: puff of smoke, the jetpack cranks (tank shakes), lands in idle.                                                                  |
| walk       | 8 frames                            | 62 ms, loop      | Only into and out of the section elevator, never player control. A calm walk, one step with each leg; starts and ends on the idle pose, so it needs no in-between. |

### Fail animations (cartoon, never realistic)

| Fail       | Canvas                 | Frames  | Description                                                                                                                                                                                                                           |
| ---------- | ---------------------- | ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Explosion  | 96x124                 | about 19 | One frame of skeleton flash (white bones on `181425`) right at the blast, a flash-white silhouette, the blast swallowing the worker, then only his smouldering boots left standing (charred sock stumps with embers, smoke wisps) while the hard hat tumbles back down and lands on them. |
| Wall splat | 96x112                 | 96      | Three poses, never one held throughout. Zapped on the electric fence: twisted convulsions (elbows bent, head thrown back, legs kicking) with red and white arcs running through the body, the X-ray skeleton (white bones on `181425`) flashing in between, then charred black with blinking white eyes. After a short hit-stop he hops off the fence and falls with the game's gravity while it plays on: a moment hunched over as the fire catches, slapping at it, then flailing on fire, down to the first platform top below or off the screen. On a platform top, burnt out, he collapses: his knees buckle, he topples forward and lies face down in the flames until the restart. |
| Slam       | 48x64 (the worker's own frames) |  | Built from the worker's animations, no frames of its own: slammed into the deepest landing squat with a big dust puff, shoots off the platform the way he faces in the skid loop, then flipped head first (the "fall" loop and the thrust flame flipped upside down, pixel for pixel) and blasted down out of the screen by his own jetpack. Toward a fence too close to drop past, he slides into it and the wall splat plays from there (`player/player_fx.gd`). |
| Fall       | (uses "fall")          |         | No animation of its own: off the bottom of the screen he keeps falling in the "fall" loop with the speed he had and the game's gravity, out of view before the restart (`player/player_fx.gd`). |

### Debris

16x16 each: hard hat, left boot, right boot, a bolt, a spring. They bounce in the fail animations and can be left behind.

## 5. Environment

**Platforms (Proposed: 9-slice, not a tileset).** Level platforms come in any size that is a multiple of 16 px (112x60, 128x32, 80x64...), so each platform style is drawn once as a small 48x48 image split into a 3x3 grid of 16x16 pieces. The engine (a `NinePatchRect` set to tile) builds any size from it: the 4 corners are drawn once, the 4 edges repeat along the sides, the center repeats to fill. The artist draws one image per style and every platform in every level uses it. Make each style at 48x48 with 16 px slices:

Reactor Core uses two styles and an exit marker: the catwalk for every thin platform (24-32 px tall), the machine block for the tall pieces (the first level's floor, hanging blocks), and the exit is a catwalk with a marker on it, since every exit is also the next level's start.

- **Catwalk (access bridge)** (24-32 px tall platforms): a grimy steel access bridge seen from the side, like the bridges that reach the reactor, lit from the top left like the wall behind it: a bright `c0cbdc` deck edge, flat riveted steel plates between bolted posts about 28 px apart, a few short rust drips under the top rail, the bottom rail the darkest part. No glow (the reactor light belongs to set pieces, not to the platforms). Nothing above the deck (no railing), so nothing looks solid that is not, and no stencils or marks on the end plates (they read as a red X). The 9-slice has 16 px ends and a 55 px repeating middle.
- **Coolant pipe (Cooling and Ventilation):** every platform is a big steel coolant pipe as thick as the platform, from the user's water-cooled PC reference (`art_source/reference/platforms/cooling_pipes_photo.png`): round steel lit from the top left, its 2-3 px top edge the brightest part (`c0cbdc`), chrome flange rings with bolts at the joints, and on pipes wide enough a glass sight window of coolant (`0099db`, `124e89` below, `2ce8f5` surface line and rising bubbles). Opaque steel, not glowing tubes, so the top edge stays the brightest thing. The pipe is drawn exactly the size of its hitbox, never past it, so everything that looks like pipe is solid. It needs no supports: at both ends it turns away from the viewer into the wall behind in a short welded elbow (about a third of its thickness long, at most 14 px), flat-shaded segments with dark weld seams that crowd together toward the wall, its outer side rounding off only a few pixels at the corners, its last segment in shade and a dark gap where it meets a round bolted steel plate on the wall. The plates' rims show 4 px around the pipe's ends; flat on the wall, behind everything else, they never collide. Drawn in code (`platform/pipe_art.gd`) from the surface's shading, so any length, thickness and bend is lit the same way.
- **Wall bracket:** every catwalk hangs off a screen wall on a dark steel truss beam drawn behind it (a platform's `bracket` setting), so no platform floats. Background values only, so it never reads as a place to stand. Supports that end in mid-air (chains up to a ceiling beam) were tried and dropped: the beams read as more platforms.
- **Machine block** (tall platforms, e.g. 80x64): riveted steel housing, small dials or vents in the middle tile, rust streaks running down.
- **Start platform** (the first level's floor): concrete with a painted floor line.
- **Checkpoint post** (every checkpoint, the top of each screen but the last): a plain catwalk with a small signal post bolted to its deck, the same battered hardware as the thrust gauge. A caged lamp on top, a box with a 7-segment display (the gauge's small digits, drawn in code), a pipe pole and a foot plate. It is the only thing in a level that looks like the gauge, so it reads as "the number changes here". The display always shows the multiplier of the screen the checkpoint starts (dashes on the top of the climb), so the player can read the next number ahead. The lamp is dark until the worker lands there, then lights green `63c74d`. A flickering display was tried and dropped: constantly changing digits were annoying. Decoration only: it never collides.
- **Fans (Cooling and Ventilation):** a fan is built into the pipe or block it blows out of, so it never looks like a separate thing to stand on: a round grille with a spinning rotor in the pipe's face, and its stream drawn as pale streaks moving the way the air blows (faster streaks for a strong fan). The stream is clearly bounded and must not read as a platform: streaks only, no fill. A sideways fan whose housing would stand alone in the air (where it reads as a wall, or as a ledge when flat) is a **big wall vent** instead: a dark louvered exhaust unit bolted to the screen wall beside the electric column, its open slats on the stream (`wall_vent` on the fan, the stream 112 px tall). A fan on a pipe is a slim duct in the wall vent's style, drawn in code (`fan/fan.gd`): a dark `262b44` frame lit `5a6988` on the top and left, a `181425` cavity and lit slats (`8b9bb4` edge, `5a6988` body) every 4 px across the stream, upright for an updraft and flat for a sideways fan.
- **Exit platform** (the top of a section, **Proposed**): an elevator the worker steps into and rides up, so the move to the next section is one seamless shot instead of a cut. It stands in the middle of the top platform in place of the checkpoint post: its inside is drawn behind the worker and its frame and doors in front of him, so he stands in the doorway. At the bottom of the next section a second cabin comes up from below the view beside the start platform's left end, its floor level with the platform's top, and he walks out of it to the Start, so the ride reads as one climb. That cabin stays, and its floor slab is solid: he can land on it again. The elevator sits a layer back, in front of the background and behind the platforms and the worker, its cable behind the cabin. Only while the doors move, with him inside, does the cabin's frame draw in front of him; he walks in and out in front of it. The cable stays where it hangs while the cabin moves along it, from the top exit up out of the view, and at the arrival also down out of the bottom. Drawn: a plain polished steel cabin a step brighter than the wall (no `c0cbdc`, so its roof never reads as a place to stand), a beveled frame around a 40x51 doorway (the worker with his hat is 48 px tall), two sliding doors, a 4 px floor slab level with the platform top, and a black `181425` cable from the hoist bracket on its roof.

**Electrified walls.** The left and right screen walls are 16 px wide and full height: a strip as tall as the background tile (128 px) that tiles vertically, plus a 4-frame animation (80 ms) of white-and-red arcs, and warning signs (12x12 plates: high voltage, skull; later "KEEP OFF") placed on top. They must look deadly instantly and look nothing like a platform, yet be built like the section's own machinery: the same chunky shapes, values, grime and light as the background, with red only on what is live. No hazard stripes (they read as candy). Inpaint the strip into the edge of the section's plain background tile, so it takes the wall's scale and style.

**Backgrounds are built from tiles, never stitched pictures.** Separate AI generations never meet pixel for pixel, so a tall picture grown screen by screen always shows its joins. Instead each section's background is a small tile set, the way Icy Tower draws its tower: one plain tile whose edges wrap (it repeats up and sideways with no seam) and features that redraw only its middle, so every tile has the same edges and any layout is seamless. The wall lays itself out from the play order (`levels/backgrounds/section_wall.gd`): plain tiles everywhere, features spread over the open wall and never behind a platform, its bracket or a fan housing in any view the camera rests on (the worker standing on any platform), so they always stand on plain wall (`tests/section_wall_test.gd`). The wall scrolls slower than the levels, so mid-flight a feature may pass behind one. A `Parallax2D` repeats the layout past the last level. Unique set pieces go on top as separate sprites (the reactor pool at the bottom, a gantry crane, a control-room window, the damaged top of the shaft).

**Background (Cooling and Ventilation).**

- **Wall tiles:** 128x128, the pump hall's back wall: a 4x4 grid of 32 px glazed tiles in a dark plum glaze (`3e2731`), dark grout (`181425`), a `3a4466` bevel lit from the top left, a few chipped corners. Warm against the cool steel pipes, so they and their wall plates stand out. No stains and no rust. Features on the middle tiles: a round pressure gauge, in four tiles with the needle at different readings so no two neighbours look stamped, and a steel valve wheel.

**Background (Reactor Core).**

- **Wall tiles:** 128x128, the shaft's back wall: a grid of riveted 64x64 steel plates with seams on the tile edges and short rust streaks. A plain tile plus three features on the middle plate: a round hatch, a vent grille, a junction box with a cable. No pipes: they read as climbable poles and did not fit. Background colors only (`181425` `262b44` `3a4466` `3e2731`), so platforms, brackets and the worker always stand out. A quarter of the tiles get a feature where the platforms leave room (`feature_share` on `Background/Wall` in `main.tscn`). Rust thinned by a third (`art_source/backgrounds/reactor_core_rust.py`) so the wall is grimy, not rotten. The wall scrolls at half the camera's speed (`scroll_scale` on `Background`), so it sits behind the catwalks while the camera climbs.
- **Later:** set pieces on top (above), a far parallax layer for depth, the reactor's glow rising from below, more damage higher up.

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
| Thrust gauge panel | 116x42                                | A battered steel control panel (no rust: the display stays clean) in the HUD's top-left corner: "THRUST" and "ANGLE" label plates, a big display window for the multiplier, a round dial whose needle points where the nozzle aims, a small display window for the angle. |
| 7-segment digits   | 12x21 per digit (angle: 6x11)         | A custom 7-segment display drawn in code, like an 80s control panel, instead of a font. 0-9, "x", decimal point, minus. Lit `fee761` on black glass, bold 3 px strokes, the small digits (angle, checkpoint posts) 2 px strokes, all with filled corners (open corners read as broken dashes). No ghost segments: on black any ghost made a 1 read as an 8. Each segment a separate shape so the glitch can flicker single segments. |
| Aim arrow          | about 50 px long                      | A dotted arrow from the worker toward the cursor, at the exact aimed angle: drawn by the game pixel by pixel (1 px `181425` outline, steel `c0cbdc` / `8b9bb4`, white tip), never a rotated image. It stays steel while charging; the charge meter shows power and warning. |
| Charge meter       | 40x12                                 | Above the worker's head: a steel panel housing with a dark `262b44` window, filled by the game pixel by pixel: yellow `fee761` while charging, red `e43b44` at full, flashing `ff0044` with the jetpack lamp past full. |
| Section name card  | sized to the name, about 190-350x54   | At the top middle of the screen when a section starts: "SECTION n" over the section name, both upper case in m6x11 (16 and 32 px), lit `fee761` on black `181425` glass in a 2 px `3a4466` frame, like the gauge. Fades in and out. |
| Title logo         | about 320x96                          | "JetJetGoGo" in chunky 80s chrome-and-hazard-stripe lettering, with a little jetpack flame.                                                                     |

## 8. Asset list

### Characters and objects

| Status | Asset | Size (px) | Animations (frames) | File | Source |
|:---:|---|---|---|---|---|
| 🟡 | Worker | 48x64 canvas (16x48 body) | White hazmat suit, from the outfit reference. Animations in `worker_frames.tres` (open it in the SpriteFrames panel for frames, speed and loop): idle (3, breathing loop), crouch (4, picked by charge power), launch (3), fly (4, loop), apex (1), fall (4, loop), land (3), skid (2, loop), teeter (4, loop, after a landing or skid stop within `teeter_edge_distance` of a drop, for `teeter_time`, facing the drop), walk (8, loop, 16 FPS, only into and out of the section elevator; `elevator_walk_speed` 40 px/s keeps the boots planted); mirrored to face left. To do: bonk (under review), restart. Replace the greybox squash and stretch in `player/player_fx.gd` with drawn frames (the sprite is never scaled, so it is off until then) | `game/player/sprites/worker_*.png`, `game/player/sprites/worker_frames.tres` | PixelLab, `art_source/player/worker_*.md` |
| 🟡 | Jetpack thrust flame | 16x24 | 3 sizes (big with a white core, medium, small) x 2 flicker frames in `thrust_flame_frames.tres`. Hangs from the nozzle; burns from the launch while the worker climbs fast, shrinking as the climb slows, out just before the apex (`player/player_fx.gd`). None in a skid | `game/player/sprites/thrust_flame.png`, `game/player/sprites/thrust_flame_frames.tres` | Drawn in code, `art_source/player/thrust_flame.py` |
| ⬜ | Over-charge warning | on the worker | violent shake, flashing red light | | |
| 🟡 | Fail: jetpack explosion | 96x124 frames, feet at (48, 112) | 19 frames, 1.1 s of motion then a hold (restart after `explode_restart_delay`, 1.2 s): skeleton flash, white flash, the blast swallowing the worker, then only his smouldering boots left standing while his hard hat tumbles back down onto them. Mirrored to face left. Separate `Explosion` node, played by `player/player_fx.gd` | `game/player/sprites/worker_explode.png`, `game/player/sprites/worker_explode_frames.tres` | PixelLab skeleton edit + VFX blast, composed in code: `art_source/player/worker_explode.md` |
| 🟡 | Fail: wall splat (zapped) | 96x112 frames, feet at (48, 98) | `zap` (15 frames, 0.8 s): convulsions with arcs, skeleton flashes, charred with blinking eyes; `burn` (28 frames, 12 FPS, loop): hunched over in flames, 0.3 s as the fire catches; `fall` (24 frames, 12 FPS, loop): flailing on fire; `collapse` (5 frames, 12 FPS): where he comes to rest, he sinks and topples face down (staggering clear of a fence too close to lie down by); `lie` (24 frames, 12 FPS, loop): lying face down in flames. Stuck to the fence for a 0.25 s hit-stop, then he hops off and falls while the clips play (restart after `wall_restart_delay`, 1.4 s). Mirrored to face left. Separate `Zap` node, played and dropped by `player/player_fx.gd` | `game/player/sprites/worker_zap.png`, `game/player/sprites/worker_zap_frames.tres` | PixelLab convulsion, flames and collapse clips, skeleton edit, VFX arcs and fire, composed in code: `art_source/player/worker_zap.md` |
| 🟡 | Fail: fall into the reactor | the worker's "fall" frame, cut at the waterline | No frames of its own, drawn by `game/reactor/reactor.gd`: he plunges on into the pool in his falling pose, a splash of `0099db` / `2ce8f5` / white drops (1 and 2 px) leaps up, the pool flares (its darkest blue lit up, 0.7 s, flickering) and he sinks, his raised hands going under last; then his hard hat (the idle frame's hat, as in the explosion) bobs up and floats until the restart (`reactor_restart_delay`, 1.8 s). Not yet approved | `game/reactor/reactor.gd` | Code, from the worker's frames |
| ⬜ | Debris (helmet, boots) | 16x16 each | bounce | | |

### Environment and tiles

| Status | Asset | Size (px) | Notes | File | Source |
|:---:|---|---|---|---|---|
| 🟡 | Reactor Core tileset | 9-slices, 16 px grid | The catwalk (access bridge) 9-slice, relit from the top left to match the wall, used for every platform, and the wall bracket beam behind it (`game/platform/wall_bracket.png`, `art_source/platform/wall_bracket.md`), not yet approved. To do: machine block for the tall pieces, the exit marker | `game/platform/platform_catwalk.png` | PixelLab bridge segment, relit with a PixelLab edit, cut into a 9-slice by `art_source/platform/platform_catwalk.py`: `art_source/platform/platform_catwalk.md` |
| 🟡 | Reactor Core background | 128x128 tiles | The shaft's back wall: a plain tile wrapping on every edge and three features in its middle (hatch, vent, junction box), laid out by `Background/Wall` in `main.tscn` so features never sit behind a platform. Not yet approved. To do: set pieces (gantry crane, control-room window, damaged top), a far layer, the reactor glow | `game/levels/backgrounds/reactor_core_wall.png` (sheet: plain, hatch, vent, box), `reactor_core_wall_tiles.tres` | PixelLab tile and inpainted features: `art_source/backgrounds/reactor_core.md` |
| 🟡 | Reactor (set piece) | 197x240, a third below the screen | The live nuclear reactor on screen 1, from the left wall to the elevator shaft beside the start platform: a big bolted steel vessel sunk into the floor (its bottom third below the screen), its open top showing the glowing blue pool and core. Seen a little from above, into the pool. Background values and the reactor glow only, no bright rim, no stairs (nothing to stand on: its rim is never landed on). The pool's light ripples out from the core: its glow pixels cycled one step brighter on moving rings (8 frames, 120 ms), drawn in code. A layer back (`z_index` -6). Not yet approved | `game/reactor/sprites/reactor.png` | PixelLab `create_image_pro` from the first, smaller version: `art_source/reactor/reactor.md` |
| 🟡 | Cooling and Ventilation pipe platforms | any size, drawn in code | Every platform is a big steel coolant pipe as thick as the platform, lit from the top left with a bright top edge, chrome flanges, and a glass sight window of cyan coolant with rising bubbles on pipes wide enough for one. Drawn exactly the size of its hitbox; both ends turn in a short welded elbow into a bolted wall plate whose rim shows 4 px around them (see 5). Not yet approved | `game/platform/pipe_art.gd`, `game/platform/platform.gd` (`style` Pipe) | PixelLab `create_image_pro` concept, rebuilt in code: `art_source/platform/cooling_pipe.md` |
| 🟡 | Cooling and Ventilation background | 128x128 tiles | The pump hall's wall: a plain plum glazed tile wrapping on every edge and a pressure gauge in its middle, its needle redrawn at four readings, and a valve wheel, laid out by `Background/Wall` so features never show behind a platform or a fan housing. Not yet approved | `game/levels/backgrounds/cooling_ventilation_wall.png` (sheet: plain, four gauges, valve wheel), `cooling_ventilation_wall_tiles.tres` | PixelLab tile, cleaned by `art_source/backgrounds/cooling_ventilation_clean.py`, inpainted gauge and valve wheel, needles redrawn and the sheet built by `art_source/backgrounds/cooling_ventilation_gauges.py`: `art_source/backgrounds/cooling_ventilation.md` |
| 🟡 | Fan | sized to the pipe; wall vent 32x112 | A round grille with a spinning rotor built into a pipe or block, and the air stream as moving pale streaks (see 5). The big wall vent is in the game (mirrored to blow left); the pipe fans are a duct in its style drawn in code. Not yet approved | `game/fan/sprites/fan_wall_vent.png`, `game/fan/fan.gd` | PixelLab `create_image_pro`: `art_source/fan/fan_wall_vent.md` |
| 🟡 | Electrified screen walls | 16 px wide, full screen height | The left and right screen edges kill (wall splat), platforms do not, so the walls must look deadly at a glance. One look per section in the hazard warning color: Reactor Core live coil column, Cooling and Ventilation live cables spitting into puddles of coolant, Assembly Line sparking busbars, Smokestacks scorching hot chimney walls. Warning signs vary per level (high voltage, skull, "KEEP OFF"). Reactor Core coil column in the game (`wall/wall.tscn`, a deadly Platform that draws it; signs placed per level in its inspector, moved onto the nearest housing): the column tile (16x128, four coil units with bolted collars, ribbed housings and red live contacts, left and right), the arcs (4 frames of 20x128, 80 ms loop, lined up with the tile, bolts across the collars, sparks up to 4 px into the room) and two 12x12 signs. The pattern is anchored to the world, so stacked levels' walls line up. Not yet approved | `game/wall/sprites/coil_column_*.png`, `game/wall/sprites/sign_*.png` | PixelLab concept inpainted into the background tile, column and arcs drawn in code from it, signs redrawn from PixelLab: `art_source/wall/coil_column.md` |
| 🟡 | Checkpoint post | 32x48, 2 frames | Signal post on each checkpoint (see 5), 24 px from the platform's left end (right end with `post_on_right`, where a fan takes the left end): caged lamp (frame 1 dark, frame 2 lit green), plain steel box (no rust) with an even 2 px bezel around a display of the gauge's small digits always showing the multiplier of the screen it starts, pole, foot plate. Drawn by `platform/checkpoint_post.gd`, set by `main.gd`. Not yet approved | `game/platform/checkpoint_post.png` | PixelLab `create_image_pro`, finished by `art_source/platform/checkpoint_post.py`: `art_source/platform/checkpoint_post.md` |
| 🟡 | Section exit elevator | 56x70 cabin, 40x51 doors, 56x4 floor slab | The section's top platform: a cabin the worker walks into, doors shut, it rides up out of view; the same cabin comes up beside the next section's start platform and he walks out (see 5). Frame, doors and slab are regions of one sheet; the doors slide out behind the frame's posts, the cable is drawn in code. Not yet approved | `game/elevator/sprites/elevator.png`, `game/elevator/elevator.gd` | PixelLab `create_image_pro`, split by `art_source/elevator/elevator.py`: `art_source/elevator/elevator.md` |
| ⬜ | Falling debris (background) | various | girders, panels, machine parts falling behind the level | | |
| ⬜ | Warning lights | 16x16 | flashing, used in the collapse ambience | | |
| ⬜ | Assembly Line tileset and background | 48x48 9-slices, 16 px grid | conveyors, robot arms, crushers (Milestone 5) | | |
| ⬜ | Smokestacks tileset and background | 48x48 9-slices, 16 px grid | chimneys, open sky at the top (Milestone 5) | | |

### UI and effects

| Status | Asset | Size (px) | Notes | File | Source |
|:---:|---|---|---|---|---|
| 🟡 | Thrust gauge panel | 116x42 | The housing; at (20, 6) in the HUD, clear of the left fence | `game/ui/thrust_gauge/sprites/thrust_gauge.png` | PixelLab `create_image_pro`, built by `art_source/ui/thrust_gauge.py`: `art_source/ui/thrust_gauge.md` |
| 🟡 | 7-segment digits | 12x21, angle 6x11 | "x", 0-9 and the point for the multiplier, three places with a minus for the angle, the dial's needle; every segment its own rect, so the glitch can flicker single segments (glitch still to do) | `game/ui/thrust_gauge/thrust_gauge.gd` | Drawn in code |
| 🟡 | Aim arrow | about 50 px long | Dotted arrow toward the cursor at the exact aim, drawn in code pixel by pixel (never rotated), always steel | `game/player/aim_arrow.gd` | PixelLab head design, `art_source/player/aim_arrow.md` |
| 🟡 | Charge meter | 40x12 | 80s panel gauge above the head while charging. The fill is drawn in code and shows launch power: yellow while charging, red at full, flashing brighter red with the jetpack lamp in the over-charge warning | `game/player/sprites/charge_meter.png`, `game/player/charge_meter.gd` | PixelLab housing, `art_source/player/charge_meter.md` |
| ⬜ | Attempt counter | text | m5x7 | | |
| 🟡 | Section name card | about 190-350x54 | Number and name of the section at the top middle when it starts; plain glass, frame and 1 px `181425` outline, drawn in code; text 10 px from the sides, 6 px from top and bottom | `game/ui/section_title/section_title.gd` | Drawn in code |
| ⬜ | Title logo | about 320x96 | JetJetGoGo | | |
| ⬜ | Menu buttons and panels | various | m5x7 text, m6x11 headings | | |
| ⬜ | Particles: sparks, steam, dust | 4-8 px | launch, landing, collapse. Greybox dust puffs (2-4 px squares) at launch and landing, sized by landing speed, in `player/player_fx.gd` | | |
| ⬜ | itch.io cover image | 630x500 | plus screenshots and a short GIF | | |

## 9. How it gets made

1. **Concept (optional, with AI image tools or sketches).** Use the prompts in 10 to explore a look or a mood. Output of general image models is **reference only**: its pixel grid is broken, its colors are off-palette and its sizes are wrong.
   **PixelLab** (the pixel-art generator, used through its MCP tools) may make game art, but only as a draft: it goes into the game once it passes every check of section 2 (native size, clean pixel grid, Endesga 32 only, outline and shading rules, alpha fully on or off). The steps and checks are in `.claude/skills/pixellab-art/SKILL.md`. Its art is judged like hand-drawn art (steps 2 and 6).
2. **Style test first.** For a new section or style, make one character or object and one platform, put them in the game together on the section's background color, and check readability at 1x and 4x. Judge it on three questions: is it readable at 1x (the worker as a worker with a jetpack), are its parts readable as separate objects (the jetpack, the hat), and does it pop against the dark `181425` background. Adjust palette and proportions before anything else gets drawn.
3. **Key poses, then in-betweens.** For each animation, draw the extreme poses, export, check the timing in the game, then draw the frames between them.
4. **Files.** One `.aseprite` per object in `art_source/` mirroring the game folders (e.g. `art_source/player/worker.aseprite`), one tag per animation, named exactly as in the tables above (`idle_up`, `charge_level_2`, `land`...). For PixelLab art, the source is a note at `art_source/<feature>/<asset>.md` with the PixelLab ids and the prompt used, so it can be regenerated or edited. Art drawn by a script keeps the script there (e.g. `art_source/player/thrust_flame.py`).
5. **Export.** Sprite sheet PNG (packed, no padding needed for 9-slices) into the feature's folder in the Godot project (e.g. `game/player/sprites/worker_idle.png`). Godot uses nearest-neighbor filtering project-wide.
6. **Review as a set.** Once a section's assets are in the game, look at them all together and fix whatever does not belong: palette use, shading and outline style, light direction, detail density, foreground/background contrast.
7. **Update the asset list** (8) in the same PR.

## 10. Prompts for concept images (reference only)

Use these with any image model. They describe the mood and design; they are not production art.

**Worker character sheet:**

> 16-bit pixel art character sheet of a short, stocky, middle-aged man, a 1980s nuclear reactor worker, comic and lovable, oversized yellow hard hat, round goggles, orange coveralls with a name patch, chunky brown boots, a dented cheap steel jetpack on his back built around an old tank with one patched exhaust nozzle, a pressure dial and a red warning lamp. Side view facing right. Poses: standing, crouching to jump, flying upward with a small flame, falling with arms up, squashed on landing, soot-blackened and blinking after an explosion. Limited retro palette, dark purple-black outlines, flat shading lit from the top left, plain dark background, no text.

**Reactor Core level mood:**

> 16-bit pixel art side-view game screen, 640x360, inside a collapsing 1980s nuclear reactor hall at night, dark blue-grey machinery silhouettes, cooling pipes, gantry cranes, cracked control panels with tiny blinking lights, a faint blue glow rising from below, a few grey steel catwalk platforms with bright top edges floating in the middle of the screen, red electric fences on the left and right screen edges with warning signs, a green-lit exit hatch on the top-right platform. Comic, grimy, readable, limited retro palette, no characters, no text.

**Explosion fail gag:**

> 16-bit pixel art comic gag sequence, a short reactor worker with a yellow hard hat whose jetpack just exploded: cartoon blast ring, then the worker standing completely soot-black with white blinking eyes and his hard hat drifting back down onto his head, boots left smoking. Slapstick, not gory. Limited retro palette, dark outlines, plain dark background.

**Prompt for a human pixel artist** (if commissioning): send sections 1-7 of this file, the Endesga 32 palette link, and a screenshot of the game. Ask for a style test (step 2) first, as a paid milestone, before the full set.

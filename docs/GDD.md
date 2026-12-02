# JetJetGoGo - Game Design Document

> Status: v0.1 concept.
> **Proposed** marks a suggestion that still needs the designer's confirmation. **TBD** marks an open decision.
> Keep this document about the game itself, short enough to update every week (5-15 pages). Rules that shape the code also get a one-line summary in `CLAUDE.md`. Detailed asset lists live in `docs/ART.md` and `docs/AUDIO.md`.

## 1. Pitch

- **Title:** JetJetGoGo
- **One-sentence pitch:** Read your broken jetpack's glitched thrust number, hold one button to charge exactly the right jump, then watch your plan send you to the next platform - or into the machinery.
- **Hook:** The thrust gauge glitches to a different number every level, so a charge that worked a moment ago now launches you across the room. Each jump is a quick guess at the math, and the misses are funny to watch.
- **Genre:** One-button physics platformer / precision puzzle.
- **Dimension:** 2D pixel art.
- **Platform:** Web first (browser, itch.io). See section 11.
- **Target session length:** 5-15 minutes, made of short levels with instant retry.

## 2. Design pillars

1. **Aim, then one button.** Every jump is the mouse aim plus a single hold-and-release. No walking and no mid-air steering. If a feature needs another button, it does not belong.
2. **Plan, then watch.** The player commits before the jump and then watches what happens. Planning is the skill and the flight is the payoff, so the flight should be clear and fun to watch.
3. **Failure is funny and fast.** Falling is part of the fun: varied, comic fail animations, then you are back on the start platform in about a second. Never punish, never make the player wait.
4. **Readable glitches.** The gauge is broken but honest. The number the gauge shows is always the real multiplier. The challenge is adjusting to it, never guessing hidden rules.

## 3. Core loop

Read the gauge, aim, charge, release, watch the flight, land or fail, adjust, repeat.

- **Moment to moment (seconds):** Look at the glitched thrust number and the gap to the next platform, aim the nozzle with the mouse, hold the button to charge, release to launch, watch the arc.
- **Level / round (minutes):** Reach the exit platform of a short level (about 30-60 s for a good player). Failing restarts the level instantly.
- **Run / session:** Play through a sequence of levels in the factory. New hazards and twists are introduced one at a time. A session covers 10-20 levels.

## 4. Player and controls

| Action | Keyboard / mouse | Touch (later) | Gamepad (later) |
|---|---|---|---|
| Aim the nozzle | Mouse cursor position | TBD (e.g. hold where you aim) | Left stick |
| Charge jump (hold), launch (release) | Left mouse button **or** Space | Hold on screen | A / Cross |
| Pause | Esc | Pause button in HUD | Start |

- **No restart button.** A level restarts only after a fail animation. If the player lands somewhere hopeless, they can hold until the jetpack explodes (see 5.1), which works as the restart. This is a side effect of over-charging, not a mechanic: the tutorial does not teach it and levels never need it (no pits without a way out).

- **Movement:** The player never walks. All movement comes from the jetpack's launch. Horizontal and vertical distance both come from one launch: the player aims the angle and charges the power (see 5.1).
- **Input feel:** Charging starts the moment the button goes down. The launch happens a moment (about 0.1 s, tunable) after the button goes up, with the charge and aim from the moment of release. The short wait means a worn mouse switch that flickers open mid-hold cannot cut the jump short. Only a press made once the worker stands counts, and only after he has stood for a moment (about 0.1 s, tunable). A press made in the air, during a restart, or right at touchdown does nothing, even if held: release and press again. This way a click timed at the landing never fires a stray tiny jump.
- **Camera:** Fixed, framing the whole level on one screen, and panning up to the next screen when a level is cleared (see 7). The player always sees the target platform, which planning needs.

## 5. Mechanics

Balance numbers live in the tuning data file, not here.

### 5.1 Charge and launch

- **Aim:** The jetpack's nozzle points at the mouse cursor, standing or charging, in whole degrees in whole degrees anywhere around the player (the range is tunable). Aiming down is allowed, see Skid below. The HUD shows the angle, so a good jump can be repeated exactly. The aim locks on release.
- Holding the button fills a charge meter from 0 to full over a fixed time (about 0.75 s, tunable, kept short so attempts come fast).
- On release, launch speed = power x level thrust multiplier x base thrust, at the aimed angle. The meter shows power. It fills slowly through low and medium power, then rushes over the top stretch (fill speeds tunable), so jumps span a wide range: a click barely nudges the worker, low and medium jumps are easy to measure, and a measured high burst is a skill shot. A full charge carries across the whole screen.
- **Aiming into the ground:** A burst aimed level or downward cannot lift off. A charged burst slams the worker into the floor: a fail, the price of charging the jetpack the wrong way. Only a click or very short hold (up to about 0.15 s, tunable) is safe: the ground takes the downward push and the worker skids a few pixels along the platform top, slowed by friction, or off the edge into a fall. Straight down does nothing. Skidding into a screen wall is a fail; skidding into a platform's side bounces the worker back.
- **Over-charge:** Holding a little past full (a short grace window, about 0.35 s, tunable) still fires at full power. Holding well past full makes the jetpack explode on the spot, which counts as a fail. Before it blows, the jetpack gives clear warnings: violent shaking, a flashing red light and a rising whine.
- **No trajectory preview.** The player gets only the nozzle direction and the charge meter. Judging the arc is the skill.
- **Feel:** The jetpack rattles and sputters harder as the charge builds (sound pitch rising, sprite shaking, sparks). The launch is a soft, satisfying burst: the frequent sounds stay a second layer under the louder fail and level-complete moments.

### 5.2 The glitched thrust gauge

- Each level sets a **thrust multiplier** (e.g. x0.6, x1.0, x2.3), shown big and clearly on the gauge.
- The player aims the angle, the charge sets power, and the level's multiplier scales it.
- The number is always honest: what the gauge shows is the real multiplier.
- **Feel:** The gauge flickers and glitches when a level starts, then settles on the number, so the player always notices the new value.
- **Later twists (Proposed):** The multiplier changes partway through a level (e.g. after landing on a certain platform). Levels where some platforms have their own "thrust zone" multiplier.

### 5.3 Landing and failing

- Landing on a platform's top surface counts as a success. The worker stays exactly where he touched down (no sliding, no snapping to a fixed spot; only a skid, see 5.1, slides) and charges the next jump from there.
- **Why stay put:** The landing spot shows how close the jump was, and it sets the distance for the next jump, so landing well is part of the skill. Early levels use wide platforms where the landing spot barely matters. Later levels can depend on it (e.g. only a landing near the far edge reaches the next gap).
- **Near-miss teeter:** Landing within a few pixels of an edge plays a short teeter animation (arms windmilling) before the character steadies. It is only for show and does not affect the jump.
- **Bouncing off platforms:** Hitting a platform's side or underside is not a fail. The worker bonks off it, loses most of his sideways speed and falls. He may land on a lower platform of the same level and carry on from there, or fall to the bottom of the screen. Like every flight, the bounce is deterministic.
- **Electrified screen walls:** The left and right screen edges kill (a wall splat). They must look deadly at a glance (electric fence, live cables, warning signs), and platforms must never look like them.
- Falling off the bottom of the screen, hitting the screen walls or a hazard, and slamming or over-charging the jetpack are fails. A comic fail animation plays, then the level restarts instantly at its start platform.
- **Every level has a bottom:** The screen's bottom edge is the fall line. A fall never drops the player into an earlier level, even though the level below is still there. Losing whole screens of progress clashes with pillar 3, and the fall would replace the fail animation. A fall fail can still show the plunge (e.g. the camera briefly follows the worker down) before the restart.
- **Fail variety:** Each kind of fail has its own animation, e.g. splatting against a wall, falling into a vat, getting carried away on a conveyor, the jetpack exploding. More variants are added over time, chosen at random per fail type.
- **Gore is cartoon, never realistic:** soot-blackened worker blinking in a smoke cloud, boots and helmet left behind, a skeleton flash, bouncy limbs. Slapstick, not grim.
- **Feel:** The restart takes about a second at most. The fail is the punchline, not a punishment.

### 5.4 Factory hazards and platforms (Proposed, later milestones)

Introduced one at a time, each with a few levels that teach it:

- Moving platforms (the timing of the release matters).
- Conveyor belts on landing surfaces.
- Fans and steam vents that push the player mid-flight.
- Crushers and sparking machinery as hazards.
- Deadly platforms (e.g. electrified or red-hot) that kill on any touch instead of bouncing the worker off. They use the hazard warning color, like the screen walls.
- Crumbling platforms that fall a few seconds after you land, a gameplay form of the collapsing factory (see 7). This is a timer per platform, not per level, so the rest of the level can still be planned calmly.
- Rare "escape" levels with a hazard rising from below. A level-wide timer stays out, since it clashes with pillar 2.

### 5.5 Chained jumps (TBD)

Later levels may need several jumps in a row with one plan. Whether the player queues all charges before going or charges again mid-flight is undecided until the single-jump core is proven fun.

## 6. Progression and goals

- **Win:** Land on the exit platform to finish the level. The worker holds still there for a moment (about 0.4 s, tunable) so the landing reads clearly, then the camera pans up.
- **Fail:** Any fail restarts the current level, never an earlier one. There are no lives and no game over.
- **Carry-over:** Unlocked levels persist between sessions (saved locally in the browser).
- **Score:** An attempt counter for the current level, shown in the HUD. It starts at 1 and goes up with every fail.

## 7. World and content

- **Setting:** A huge 1980s-style industrial factory built over a nuclear reactor: humming machines, warning stripes, conveyor belts, chemical vats, catwalks, flickering control panels.
- **Story:** The player is a reactor worker, a stocky middle-aged man, in the nuclear core at the very bottom of the factory. An earthquake hits, the factory starts crumbling, and the only way out is up, using a faulty company jetpack. The goal is to reach the surface.
- **Tone:** Comic. The factory is falling apart around the worker, and every fail should get a laugh.
- **Levels:** Single-screen levels, 30-60 s each when played well. Levels are connected into one continuous climb: each level starts on the platform where the previous one ended, and clearing it scrolls the camera up to the next screen while the worker keeps standing. The next level's platforms appear only on the clear, so it cannot be reached early; the cleared level stays below while it is on screen. Each screen is still fully visible, which planning needs.
- **Sections:** Four sections, bottom to top, 32 levels in all. Each section is longer than the one before it. The first teaches the basics, and each of the others adds new hazards. Section names are **Proposed**:
  1. **Reactor Core** (5 levels): the tutorial. No hazards: charge, launch, landing spot, the gauge changing, bouncing off platforms, and over-charging.
  2. **Coolant Pumps** (7 levels): pipes, steam vents, flooded floors.
  3. **Assembly Line** (9 levels): conveyors, robot arms, crushers.
  4. **Smokestacks** (11 levels): the final climb up the chimneys into open sky, the escape.
- **Every level has a goal (Proposed):** Each level is built around one idea the player should leave with. The layout teaches it, text only helps. The first meeting with a new idea is safe, then the level asks for it. Each level adds one new idea and reuses the old ones.
- **No one-jump clears:** A full charge lobs the worker far above the screen and down almost anywhere, and holding past full fires the same shot for up to a second, so it is easy. An exit must therefore never be reachable in one jump from anywhere on the start platform (the previous level's exit, where the first attempt starts). The reliable way is to put the exit directly above the start: with no mid-air control, a flight cannot go out and come back, so every level is a trip out and back. Otherwise a platform has to block every such lob. The level solver checks it.
- **Jump length sets difficulty:** The hold window of a jump is roughly the target's width over the distance, at any multiplier, so a 460 px jump onto a 112 px ledge is about a 3-frame (50 ms) window. Tutorial jumps stay around 220 px or less.
- **Reactor Core level plan** (one climb up the shaft):
  1. **Lift-off** (x1.0): get used to the jetpack. Three wide steps up and to the right, each a different size, walls far away. Hard to fail; the player learns that a longer hold means a longer jump and that the cursor aims. A pillar hangs from the top of the screen, so a full-charge lob from the start cannot drop onto the exit.
  2. **Read the gauge** (x2.0): the first jump is level 1's middle jump mirrored, but the gauge says x2.0, so the hold that just worked overshoots. The lesson: read the number every level. A high hop back to the right, onto the exit right above the start, confirms the new scale.
  3. **Live walls** (x1.3): the start and the exit are pressed against the electrified right wall, the exit right above the start. Out to a ledge in the middle and back: overshooting the exit means a wall splat, and where you land on the ledge sets up the jump back. The lesson: walls kill, platforms don't, and the landing spot matters.
  4. **Low ceiling** (x0.9): a slab over the way to the left ledge. A flat arc slips under it; a high lob bonks it and the worker drops onto a floor below and carries on. The lesson: the angle is a choice, and bouncing off a platform is safe. A roof over the start, right of the exit, stops a lob from the start reaching the exit (a redesign that requires the bonk is next).
  5. **Full power** (x0.6): every jump needs a near-full charge, so the player meets the over-charge warning naturally and learns to let go in time. It also combines everything before it as the section's final exam. No new mechanic. Level 4's slab still shows at the bottom and catches short jumps (kept for now, under playtest).
- **The collapsing factory:** Background and atmosphere first, with no effect on gameplay in the MVP. Periodic rumbles with light screen shake, dust falling from above, flickering lights, debris and machinery falling in a parallax background layer, sirens and warning lights. Damage gets worse section by section, and the reactor glow below brightens as you climb. Gameplay forms come later (see 5.4).
- **MVP content:** The Reactor Core tutorial plus the first Coolant Pumps levels, about 10 levels with static platforms only (see section 11).

## 8. Art style

Art direction only. The asset list and its status are in `docs/ART.md`.

- **Visual direction:** 80s industrial with a comic edge. Chunky machines, rust and safety yellow, glowing monitors. References (**Proposed**): 80s industrial safety posters, retro arcade cabinets.
- **Tile / sprite size:** 16 px grid. The worker is about 16x40 (his collision box, as wide as his boots) on a 48x64 canvas (see `docs/ART_BRIEF.md`).
- **Base resolution:** 640x360, integer scaling, nearest-neighbor filtering (scales cleanly to 1280x720, 1920x1080 and 2560x1440). Chosen over 320x180 for twice the detail in every sprite.
- **Palette:** [Endesga 32](https://lospec.com/palette-list/endesga-32). Use only colors from this palette. It has rust oranges, safety yellow, steel blues and greys, and bright cyan-blues for the reactor glow (the blue glow of reactor water), enough for each section to have its own mood. Color roles are assigned during the art milestone: dark background machinery, platform surfaces, hazards, player and jetpack, gauge and UI text.
- **Readability rule:** Platform tops and the player must always stand out from the background. Hazards use one warning color (red) that nothing safe uses. Green is used only by the exit, which is why the reactor glows blue. The gauge number is the most readable thing on screen.

## 9. Audio

Audio direction only. The sound list and its status are in `docs/AUDIO.md`.

- **Sound effects:** Retro synthesized effects made with the sound renderer in `art_source/audio/`. Key sounds: rising charge rattle, launch burst, landing clank, gauge glitch, one sound per fail type, level complete.
- **Music:** TBD. **Proposed:** A looping 80s synth track with an industrial beat, quiet enough to stay under the effects. It fades in after the first click, since browsers block audio until the player interacts.

## 10. UI and feel

- **HUD:** Thrust gauge (multiplier and aimed angle), charge meter, level number, attempt counter. Kept small and at the edges, apart from the gauge.
- **Screens:** Title, level select (per section), pause, level complete, section complete.
- **Font:** m5x7 for HUD and menu text, m6x11 for headings (both by Daniel Linssen, pixel fonts made for low resolutions, with very readable numbers). Check the license before adding them.
- **Gauge digits:** A custom 7-segment display drawn as sprites, like an 80s control panel, instead of a font. Each segment can flicker on its own for the glitch effect.
- **Game feel:** Shaking and sparking while charging, a crouch before launch, a squash and stretch on launch and landing, dust puffs on the platform at launch and landing (bigger for hard landings), screen shake on hard fails, a short hit pause before fail animations, steam and spark particles.

## 11. Scope and platforms

- **MVP:** About 10 levels (the Reactor Core tutorial plus the first Coolant Pumps levels) using only charge, launch, the glitched gauge and static platforms. Includes instant retry, at least three fail animations, and a level-complete flow. This proves whether reading the gauge and planning the jump is fun.
- **Prototype approach:** Greybox first (plain shapes), real art only once the core feels good.
- **Platforms:** Web first (HTML5 export, Compatibility renderer, desktop browsers with a mouse or keyboard). Windows download and mobile touch later.
- **Out of scope for now:** Walking or mid-air steering, chained jumps, level editor, multiplayer, story cutscenes.

## 12. Open questions

- Chained jumps: queue-then-go or charge mid-flight (5.5)?
- Section names (7).
- When the collapse becomes gameplay: crumbling platforms, rising hazard, or both (5.4)? Decide after the core mechanic is proven.

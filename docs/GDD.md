# JetGo - Game Design Document

> Status: v0.1 concept.
> **Proposed** marks a suggestion that still needs the designer's confirmation. **TBD** marks an open decision.
> The rundown of the game: what it is and how it plays, short enough to update every week. Each area has its own document with every detail: `docs/LEVELS.md` (level rules and plans), `docs/ART.md` (everything visual), `docs/AUDIO.md` (everything sound), `docs/ROADMAP.md` (every step).

## 1. Pitch

- **Title:** JetGo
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
- **Camera (in playtest):** Frames the worker where he stands. After every landing it pans (about 0.45 s, tunable) so his feet sit a fixed height above the bottom of the view (88 px, tunable), with the rest of the view above him, where his jumps go. In flight it rises with him when his head nears the top of the view and comes back down with him, never below the view he took off from. Horizontally the view is always the full width between the screen walls. The player always sees the target platform and anything a jump at x1.0 can hit, which planning needs.

## 5. Mechanics

Balance numbers live in the tuning data file, not here.

### 5.1 Charge and launch

- **Aim:** The jetpack's nozzle points at the mouse cursor, standing or charging, in whole degrees anywhere around the player (the range is tunable). Aiming down is allowed, see Skid below. The HUD shows the angle, so a good jump can be repeated exactly. The aim locks on release.
- Holding the button fills a charge meter from 0 to full over a fixed time (about 0.75 s, tunable, kept short so attempts come fast).
- On release, launch speed = power x base thrust x the square root of the level's thrust multiplier, at the aimed angle, so the multiplier scales how far and how high the jump goes (see 5.2). The meter shows power. Its fill is shaped so the reach spreads evenly over the hold (fill speeds tunable): each tenth of the hold adds a similar distance, so the meter reads like a ruler and a long jump is no harder to time than a short one; a click still barely nudges the worker. Difficulty comes from the gap and the target's width, not from where on the meter the jump falls.
- **Reach:** a full charge at x1.0 rises about 200 px straight up and carries about 400 px at 45 degrees, so it stays inside the view the worker jumps from (the base thrust is tuned to it). A platform can only be skipped where the layout allows it, and a high multiplier is what makes a jump overshoot.
- **Aiming into the ground:** A burst aimed level or downward cannot lift off. Short of full power the ground takes the downward push and the worker skids along the platform top, farther the longer the hold, slowed by friction, until he stops or slides off the edge into a fall. Straight down does nothing. A full-power burst slams him into the floor: a fail, the price of charging the jetpack the wrong way. The blast shoots him off the platform the way the burst points (straight down: the way he faces) and his own jetpack drives him down out of the screen; toward an electric fence too close to drop past, he slides into it and is zapped. Skidding into a screen wall is a fail; skidding into a platform's side bounces the worker back.
- **Over-charge:** Past full the faulty jetpack sputters: the power falls back down the way it rose, so a hold past full fires like one the same time short of full, and full power is a peak to time, never a free shot. A burst into the ground after the charge has reached full is a slam (see above). After a short grace (about 0.35 s, tunable) the warnings start, and holding well past full makes the jetpack explode on the spot, which counts as a fail. Before it blows, the jetpack gives clear warnings: violent shaking, a flashing red light and a rising whine.
- **No trajectory preview.** The player gets only the nozzle direction and the charge meter. Judging the arc is the skill.
- **Feel:** The jetpack rattles and sputters harder as the charge builds (sound pitch rising, sprite shaking, sparks). The launch is a soft, satisfying burst: the frequent sounds stay a second layer under the louder fail and level-complete moments.

### 5.2 The glitched thrust gauge

- Each level sets a **thrust multiplier** (e.g. x0.6, x1.0, x2.3), shown big and clearly on the gauge.
- The player aims the angle, the charge sets power, and the level's multiplier scales the jump's reach the way the number reads: at x2.0 the same hold and angle fly twice as far and twice as high, at x0.5 half as far. The overshoot after a gauge change is clear but measured: a hold that just made a 150 px gap carries 75 px too far at x1.5, past the ledge but not out of the room.
- The number is always honest: what the gauge shows is the real multiplier.
- **Feel:** The gauge is mechanical: when the number changes, its drums roll over through every number between, ticking, and drop into place with a clunk, so the player always notices the new value. At rest it always shows the true number.
- **Later twists (Proposed):** The multiplier changes partway through a level (e.g. after landing on a certain platform). Levels where some platforms have their own "thrust zone" multiplier.

### 5.3 Landing and failing

- Landing on a platform's top surface counts as a success. The worker stays exactly where he touched down (no sliding, no snapping to a fixed spot; only a skid, see 5.1, slides) and charges the next jump from there.
- **Why stay put:** The landing spot shows how close the jump was, and it sets the distance for the next jump, so landing well is part of the skill. Early levels use wide platforms where the landing spot barely matters. Later levels can depend on it (e.g. only a landing near the far edge reaches the next gap).
- **Near-miss teeter:** Landing (or skidding to a stop) within a few pixels of a drop plays a short teeter animation (facing the drop, arms windmilling) before the character steadies. A charge cuts it short. It is only for show and does not affect the jump.
- **Bouncing off platforms:** Hitting a platform's side or underside is not a fail. The worker bonks off it, loses most of his sideways speed and falls. He may land on a lower platform of the same level and carry on from there, or fall to the bottom of the screen. Like every flight, the bounce is deterministic.
- **Electrified screen walls:** The left and right screen edges kill (a wall splat). They must look deadly at a glance (electric fence, live cables, warning signs), and platforms must never look like them. They kill the moment the worker's body (jetpack, mask, hands) touches them, so what you see is what kills.
- **The reactor (Proposed, in playtest):** The live reactor on the first screen, sunk into the floor left of the start, is a set piece the worker can reach. Its vessel and rim are never stood on: a flight that hits the vessel bounces off like a platform's side, and one that comes down on the rim slides off down its outward slope as fast as it would fall, then falls (or drops back onto a platform). Falling into the glowing pool in its open top is the reactor fail: he plunges in, the hands go under last, the pool flares and his hard hat bobs up and floats. It sits off the route, where a jump would otherwise only fall, so it swaps a plain fall for a funnier one and costs nothing more. A hum grows as the worker comes near it.
- Falling off the bottom of the screen, hitting the screen walls or a hazard, falling into the reactor, and slamming or over-charging the jetpack are fails. A comic fail animation plays, then the worker restarts instantly at the last checkpoint he reached (**Proposed**, in playtest: see Fail in section 6).
- **Every jump has a bottom (in playtest):** The bottom edge of the view the worker jumped from is the fall line: a fall past it fails, even though platforms further down are still there. Losing whole screens of progress clashes with pillar 3, and the fall would replace the fail animation. A fall fail can still show the plunge (e.g. the camera briefly follows the worker down) before the restart.
- **Fail variety:** Each kind of fail has its own animation, e.g. splatting against a wall, falling into a vat, getting carried away on a conveyor, the jetpack exploding. More variants are added over time, chosen at random per fail type.
- **Gore is cartoon, never realistic:** soot-blackened worker blinking in a smoke cloud, boots and helmet left behind, a skeleton flash, bouncy limbs. Slapstick, not grim.
- **Feel:** The restart takes about a second at most. The fail is the punchline, not a punishment.

### 5.4 Factory hazards and platforms (Proposed, later milestones)

Introduced one at a time, each with a few levels that teach it:

- Moving platforms (the timing of the release matters): in the game, see 5.6.
- Conveyor belts on landing surfaces.
- Steam vents that push the player mid-flight in bursts (constant fans come first, see 5.5).
- Crushers and sparking machinery as hazards.
- Deadly platforms (e.g. electrified or red-hot) that kill on any touch instead of bouncing the worker off. They use the hazard warning color, like the screen walls.
- Crumbling platforms that fall a moment after you land, a gameplay form of the collapsing factory (see 7): in the Loading Bay, see 5.8.
- Rare "escape" levels with a hazard rising from below. A level-wide timer stays out, since it clashes with pillar 2.

### 5.5 Fans (Cooling and Ventilation)

The first force the player does not control. A fan blows a visible stream of air in one direction (up, left or right), and any flight through the stream is pushed that way for as long as the worker's body is in it.

- **Constant and visible:** a fan is always on at the same strength, and its stream is a bounded band of moving air streaks. The same shot always flies the same way (pillar 4), so the level solver and the reach overlay simulate it like the rest of the flight. Two strengths at most, weak and strong, told apart by the streaks' speed.
- **Not scaled by the gauge:** the fan's push is the same at every multiplier, so at x0.6 the air matters far more than at x1.8. Reading the gauge stays the core skill, now with the air in the sum.
- **Never stronger than gravity:** a stream pushes with at most 0.95 of gravity (weak half, strong 0.9; `fan_weak_lift` and `fan_strong_lift` in the tuning). An updraft only slows the fall, so it carries the worker far higher but every flight still comes back down: with no mid-air control, air that could hold him up would trap him (bobbing at the top of a column, or pinned under a platform).
- **Flights only:** standing (and skidding) in a stream does nothing, so the worker never drifts while he charges.
- **Never on the electric walls:** fans are built into platforms, so the walls still mean only "this kills".
- Fans can help (an updraft carries the worker higher than any jump), hinder (a headwind) or set up a fail (a crosswind toward a wall).

### 5.6 Moving platforms (in playtest)

The first platforms that move, and the first time the release has a *when* as well as an angle and a hold: the player watches a platform slide, then starts the hold so the release comes as it is in reach. Introduced in the Control Room.

- **Back and forth on a rail:** a moving platform slides sideways along a rail drawn behind it, waits a moment at each end, and slides back, forever, always the same way. The rail shows where it goes and where it stops. Horizontal only for now: a vertical lift would move the view the worker stands in, which sets the fall line.
- **Slow first, faster higher up:** the pause at each end shrinks and the speed rises floor by floor, so "jump when it stops" becomes "jump while it moves".
- **Riding:** the worker standing on one rides along, and can charge while riding.
- **No speed carried into the jump:** a launch from a moving platform flies exactly as from a still one. The same hold and angle always give the same flight, so the gauge stays the only number to read; the platform only changes where the jump starts and where its target is.
- **Deterministic:** where a platform is follows from the time since the section was built, so the level solver can try every release moment.
- **Never into a wall:** a platform's rail stops far enough from the electric walls that the worker standing on its end never touches them.

### 5.7 Chained jumps (TBD)

Later levels may need several jumps in a row with one plan. Whether the player queues all charges before going or charges again mid-flight is undecided until the single-jump core is proven fun.

### 5.8 Crumbling platforms (Proposed)

The collapse finally reaches the route: in the Loading Bay some ledges are cracked and break away a moment after the worker lands on them. The new pressure is on the hold: land, aim, charge and release before the floor goes.

- **A timer per platform, never per level:** landing on a crumbling platform starts its own timer (`crumble_time` in the tuning, about 1.5 s). It shakes harder as the timer runs out, then breaks and drops out of view. The rest of the screen can still be planned calmly from solid ground.
- **Always time for any shot:** the timer is longer than a full charge plus the release debounce, so every jump that is possible from a solid platform is possible from a crumbling one. It asks for a quick plan, never for a jump that cannot be made.
- **Only a landing starts it:** a bounce off its side or underside does not. Charging on it is fine; if it breaks during the hold, the worker drops with it and the charge is lost (no launch), a fall like any other.
- **It comes back:** a broken platform is back in place a few seconds after it fell (`crumble_return_time`), never while the worker is where it would be, and every one is back after a fail. A miss that falls back onto a lower platform never leaves the climb without a way up.
- **Deterministic:** the timer counts physics frames from the landing, so the same landing always gives the same time to jump.
- **Looks unlike solid ground at a glance:** cracked, with chunks missing (see `docs/ART.md`). Never red: it does not kill, it drops you.

## 6. Progression and goals

- **Win (Proposed, in playtest):** A section is one climb of its screens (five in Reactor Core, seven in Cooling and Ventilation, nine in the Control Room), all in place from the start. Land on the exit platform at the top of the last screen to finish it. Each screen's highest platform is the start of the screen above. Only some of them are checkpoints: every second screen in the first two sections (a fail costs up to two screens), then fewer in the Control Room (after screens 3, 6 and 8 of 9, up to three screens). The gauge changes only at checkpoints: the screens between two checkpoints share one number. The gauge is the screen's the worker stands in: landing on a checkpoint or on any platform of another screen holds him still a moment (about 0.4 s, tunable) so the landing reads, then the gauge changes to that screen's number. The camera frames him after every landing (see 4). No platform has to be reached to pass; only the top counts.
- **Fail (Proposed, in playtest):** Any fail sends the worker back to the last checkpoint he landed on (the bottom of the climb before the first); a checkpoint jumped past counts too, so a skip saves time but never progress. Every checkpoint carries a signal post with a small copy of the gauge (see `docs/ART.md`): its display shows the number of the screen it starts and its lamp pops on green, with a few sparks, once reached, so a fail never costs more than one stretch of the climb. There are no lives and no game over.
- **Carry-over:** The climb's restart point (the section and its last checkpoint reached) is saved in the browser as it changes; the title's Continue goes on from there, New climb starts over from the bottom (asking first when that loses progress). Later, a level select by checkpoint (see UI).
- **Score:** A try counter for the whole climb, shown in the HUD (a mechanical odometer, "0012", whose wheels roll to the next number at every fail) and on the end card, so the player knows how many tries the game took. It starts at 1 at a new climb, goes up with every fail, never starts over at a new section, and is saved with the progress (Continue keeps counting).

## 7. World and content

- **Setting:** A huge 1980s-style industrial factory built over a nuclear reactor: humming machines, warning stripes, conveyor belts, chemical vats, catwalks, flickering control panels.
- **Story:** The player is a reactor worker, a stocky middle-aged man, in the nuclear core at the very bottom of the factory. An earthquake hits, the factory starts crumbling, and the only way out is up, using a faulty company jetpack. The goal is to reach the surface.
- **Opening:** New climb plays a short scripted opening on the first screen, about 4 s, with no control (a click or Esc skips it; Continue and restarts never show it). Under the title the worker cranks a stuck valve with a wrench, his jetpack hanging on its charging station behind him, the lamps of a reactor panel on the wall chasing quietly. The quake hits: the view shakes and dust pours from above, the panel's lamps flicker wildly, a chunk of ceiling crashes down beside him and he jumps in fright, the lights cut out and come back, the station's amber beacon starts turning (never red: red only kills) and a klaxon blasts once; from now on steam hisses from a cracked pipe, a snapped cable sparks on the wall and the panel blinks the alarm. He grabs the jetpack off the station and straps it on, the section card comes up and the climb begins.
- **Tone:** Comic. The factory is falling apart around the worker, and every fail should get a laugh.
- **Levels:** Single-screen levels, 30-60 s each when played well. Levels are connected into one continuous climb, all in place from the start: each level starts on the platform where the previous one ended (see 6). The camera follows the worker up the climb, landing by landing (see 4).
- **Sections:** Four sections, bottom to top, 28 levels in all. The first three get longer one after another; the last is a short final sprint. The first teaches the basics, and each of the others adds new hazards. Section names are **Proposed**:
  1. **Reactor Core** (5 levels): the tutorial. No hazards on the route: charge, launch, landing spot, the gauge changing, bouncing off platforms, and over-charging. Only the reactor beside the start, off the route (see 5.3).
  2. **Cooling and Ventilation** (7 levels): the reactor's cooling plant. Fans that push the worker mid-flight (see 5.5); the platforms are big water cooling pipes.
  3. **Control Room** (9 levels): the plant's computer and office floors, close to the surface. Moving platforms (see 5.6), and a checkpoint only at the top of each floor and before the last screen. Three floors of three screens, each with its own number on the gauge. One back wall all the way up, the computer room's (mainframes, tape drives); the platforms look the same on every floor.
  4. **Loading Bay** (7 levels): the plant's tall freight hall, where goods were lifted from the underground floors up to the loading dock at ground level. The freight elevator jams on the way up and he climbs the rest: concrete dock ledges painted with black and yellow safety stripes, against a dark charcoal wall of cladding with dock lamps, small stenciled plates and a crate hanging from the crane. Crumbling platforms (see 5.8), with fans from the hall's ventilation, and one checkpoint, after screen 3. It has to be obvious he is nearly out: daylight spills down from the open dock door at the top and grows screen by screen, big stenciled level numbers on the hall wall count down to the dock, and the rumble and sirens fade as wind and birds come in. Screen 7 is the dock floor at ground level: its great roll-up door stands open on the plant yard in the golden hour after dawn, the low sun lighting the dust of the collapse.
- **Ending (Proposed):** the last section has no exit elevator: landing on the dock floor, its top, ends the climb. All of it is scripted, with no input (the one button stays the only control):
  1. He lands and the HUD goes. The rumble and sirens die away under the wind and birds.
  2. He walks out through the open dock door into the yard, and as he passes the door the camera pans after him, right and up, onto a whole screen of the yard: the first time the camera ever moves sideways, so the player feels they are out. The screen walls are gone (play is over); the yard's own, its electrified perimeter fence, goes dead and its gate swings open as he lands. His worn-out jetpack gives a last sputter and dies in a puff of smoke; he shrugs it off and lets it drop behind him, pulls off his mask and drops it, sinks to his knees and breathes.
  3. Behind him the loading bay's roof caves in and a cloud of dust bursts out of the door, shutting the way back; far off, the factory's chimney topples. The last laugh of the collapse.
  4. A silence, then the music comes in (a slow solo piano version of the title theme's melody, its last phrase resolving onto a long held B♭ that rings under the end card) and the camera rises slowly into the golden-hour sky, over 14 s, timed so that B♭ lands as the card comes in.
  5. An end card ("THE SURFACE / YOU MADE IT OUT" for now, `docs/ROADMAP.md` Writing) with the tries the whole climb took, then back to the title screen.

  **In greybox:** every step, played by the yard (`ending/yard.gd`, its timeline at the top) with stand-ins for the sounds and music: the cave-in rumbles with the opening's quake, the music is the title theme. The card is in the middle of the screen for `ending_time`, then back to the title screen. The yard's sky shows through the open dock door (`docs/ART.md`). Every sprite and sound the full ending needs is listed in `docs/ART.md` and `docs/AUDIO.md`.
- **Level design:** each level teaches one idea, no exit is reachable in one jump from the start, and the jump length sets the difficulty. The rules and every level's plan are in `docs/LEVELS.md`.
- **The collapsing factory (Proposed):** the story is told in small background details, never in text, and it turns as he climbs. At the bottom the earthquake is only the reason to leave: an accident in a plant that still stands. By the top it is plain that the whole factory is coming down behind him. Each section shows a little more damage than the one below, and its collapse events (a rumble with a light shake and dust from the top of the screen) come more often and feel closer:
  1. **Reactor Core: the quake just hit.** The game opens on it: one hard jolt, the lights cut out and come back as dim amber emergency lights (never red: red only kills), a klaxon blasts once (the intro). After that it is quiet, damaged but holding: a slow drip of dust, a few loose cables swaying, a rare faint aftershock. No sirens.
  2. **Cooling and Ventilation: aftershocks.** Every so often a short rumble and a trickle of dust. A background pipe springs a leak and hisses a thin jet of steam; the wall's pressure gauges read higher screen by screen, the last ones pinned at the top; water drips; a fallen pipe section leans against the wall. A siren far away.
  3. **Control Room: the plant knows.** The plant diagram on the Control Room floor shows the sections below going dark one by one, the ones he has climbed; its monitors flash "STRUCTURAL FAILURE"; ceiling tiles drop behind the platforms; a mug rattles along a desk at every aftershock; in the Offices' windows a smokestack leans a little more on each screen. Cracks in the wall panels widen floor by floor. Sirens nearer, several at once, and steel groaning.
  4. **Loading Bay: it is coming down.** The arrival freight elevator jams: it shudders, sparks and stops short, and its doors jerk open. Rumbles come from below, louder and more often; dust and pebbles rain past behind the platforms; the crate on the crane hook sways at each rumble; now and then a crate falls past the screen, and a moment later it crashes far below; looking down the hall, a dust cloud rises screen by screen. Against it, the hope: daylight from the dock door above, the level numbers counting down, the wind and birds taking over.
  5. **The yard:** the loading bay caves in behind him and the chimney topples (the ending).

  The reactor glow below brightens as he climbs. All of it is presentation: it never moves a platform or touches a flight, nothing random reaches the rules, and it never hides a platform top, the gauge or the worker. Frequent events stay short and quiet (room tone); the big moments are rare. The collapse as gameplay is the crumbling platforms (5.8).
- **Between sections:** each section is its own climb, loaded on its own. Landing on a section's top platform moves the worker to the bottom of the next section; a fail never sends him back into the previous one. **Proposed, in greybox:** the top platform has an elevator. On landing he walks into it, the doors shut and it rides up out of view, then a quick fade to the next section. There a cabin comes up from below the view beside the start platform as the screen fades in, its floor level with the platform, the doors open and he walks out onto the Start: the ride is one climb, always up. The cabin stays there, its floor a solid ledge beside the start platform he can land on again. The walk is a scripted moment, never player control: the one button stays the only input.
- **MVP content:** The Reactor Core tutorial plus Cooling and Ventilation, 12 levels: static platforms and fans (see section 11).

## 8. Art style

80s industrial pixel art with a comic edge: chunky machines, rust and safety yellow, glowing monitors. 640x360 with integer scaling, a 16 px grid, the Endesga 32 palette only. Readability comes first: platform tops and the worker always stand out, red means only "this kills", green means only "exit". Everything else (rules, color roles, every sprite, the asset list, how art is made) is in `docs/ART.md`.

## 9. Audio

Retro synthesized effects, all from one worn diesel jetpack, so they read as one machine: rising charge rattle, launch burst, landing clank, one sound per fail type, level complete. Ambience leads during play (the collapsing factory, fading to wind and birds near the surface) and music stays sparse under it: a title theme from the first click, a soft track per section with long rests, and the title melody again at the ending. Everything else (the sound list, the palette of sounds, how sounds are made) is in `docs/AUDIO.md`.

## 10. UI and feel

- **HUD:** Thrust gauge (multiplier and aimed angle), charge meter and the try counter. No section name or screen number: the section title cards say where the worker is. Kept small and at the edges, apart from the gauge.
- **Section name card:** when a section starts (the game's start, and each arrival by elevator), its number and name ("SECTION 2 / COOLING AND VENTILATION") fade in at the top middle of the screen, stay about 2.5 s (tunable) and fade out, so the player knows where in the factory he is. Not on restarts after a fail. Play goes on under it: clicks reach the jetpack.
- **Controls hint:** on the first screen, a small card in the name card's style above the start says "HOLD [mouse] TO CHARGE / RELEASE TO LAUNCH / AIM WITH THE CURSOR". It fades out at the first launch and does not come back, not even after a fail; a fail without a launch (holding until the jetpack explodes) keeps it. Clicks go through it to the jetpack.
- **Safety signs:** the tutorial's lessons are backed up by 80s factory safety signs on the back wall, never by text on screen: the layout teaches, the signs only help. Each sign appears once in the game (one warning is enough), and never two in one view. Reactor Core: "NOTICE: CHECK THRUST EVERY JUMP" where the gauge first changes (screen 2). The live walls and over-charging get no sign: the first wall splat or jetpack blast teaches them.
- **Title screen:** The game opens on the first screen of the climb, live (the reactor glowing, the worker standing on the start, held still), dimmed under the logo and the menu: Continue (only with progress past the start, showing where it goes on, e.g. "4-3" for section 4, screen 3), New climb, Settings and Credits. Credits has a Licenses page: Godot Engine's license, its third-party components and their licenses, read from the engine itself (docs.godotengine.org, "Complying with licenses"). The first click on it is also the click that lets the browser play sound. Choosing closes it and the climb begins with the section's name card and the controls hint.
- **Menus:** Every menu is the same steel control panel with one push button per item (black glass, a lamp beside it), stacked to as many buttons as it needs; the selected button's lamp and words light up. Mouse (hover, click) and keyboard (up, down, Enter or Space, Esc to go back). A menu takes every click and key it handles, so none ever charges the jetpack.
- **Settings:** from the title and the pause menu: a music and a sound effects volume slider (10 steps; left and right, or a click on the bar), mute and fullscreen, then Back (or Esc). Volumes and mute are kept between visits (`autoload/game_settings.gd`); fullscreen is the window's own state, since a browser allows it only right after a click.
- **Pause:** Esc during the climb dims the screen and shows Resume, Settings and Quit to title; Esc again resumes. Pausing drops a charge in progress: the button held through the pause does nothing until pressed again.
- **Screens to come:** level select (per section, by checkpoint: only the checkpoints reached), settings (volumes, fullscreen), level complete, section complete.
- **Look:** pixel fonts, and the gauge as an 80s mechanical instrument: number drums printed with 7-segment-style digits, a dial with a sprung needle (see `docs/ART.md`).
- **Game feel:** Shaking and sparking while charging, a crouch before launch, a squash and stretch on launch and landing, dust puffs on the platform at launch and landing (bigger for hard landings), the platform dipping a pixel under a landing and a few specks of grit trickling off its ends on a hard one (none on a light one; off a crumbling platform all the while it cracks), a trail of jetpack smoke hanging along the arc just flown, screen shake on hard fails, a short hit pause before fail animations, steam and spark particles.

## 11. Scope and platforms

- **MVP:** 12 levels (the Reactor Core tutorial plus Cooling and Ventilation) using charge, launch, the glitched gauge, static platforms and fans. Includes instant retry, at least three fail animations, and a level-complete flow. This proves whether reading the gauge and planning the jump is fun.
- **Prototype approach:** Greybox first (plain shapes), real art only once the core feels good.
- **Platforms:** Web first (HTML5 export, Compatibility renderer, desktop browsers with a mouse or keyboard). Windows download and mobile touch later.
- **Out of scope for now:** Walking or mid-air steering, chained jumps, level editor, multiplayer, story cutscenes (beyond the short opening and the ending).

## 12. Open questions

- Chained jumps: queue-then-go or charge mid-flight (5.7)?
- Section names (7).
- Rising-hazard levels (5.4): kept for later, after the Loading Bay's crumbling platforms are playtested.

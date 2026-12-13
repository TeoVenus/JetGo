# Roadmap

Each playable step gets its own branch and PR. The PR that finishes an item ticks its box here.

**What's next:** the current milestone is the first one with open boxes. Within it, the first open box in each track is the next task for that track. Tracks inside a milestone can move in parallel unless an item says it needs another. Details: `docs/GDD.md` (the rundown), `docs/LEVELS.md`, `docs/ART.md`, `docs/AUDIO.md`.

**Tracks:** Gameplay (code and mechanics) · Levels (level design) · Art · Audio · Writing (all player-facing text) · Release (export and itch.io).

## Milestone 0 - Setup ✅

- [x] Private GitHub repo from the template, Git LFS installed (`git lfs install`)
- [x] Godot project created in `game/`, Godot AI plugin connected to Claude Code
- [x] `CLAUDE.md` filled in: game summary, rules that shape code, architecture
- [x] Game concept in `docs/GDD.md` (pitch, pillars, core loop)

## Milestone 1 - Greybox prototype (prove the core is fun)

Plain colored shapes, no art. Goal: find out whether reading the gauge and planning one jump is fun.

### Gameplay
- [x] Project settings: 640x360 base resolution (was 320x180), viewport stretch with integer scaling, nearest-neighbor filtering, input actions `jet` (left mouse, Space) and `pause` (Esc)
- [x] Tuning data file with charge time, grace window, explode time, base thrust and gravity, read by all gameplay code
- [x] Player charge and launch: hold `jet` fills a charge meter, release launches with charge x multiplier x base thrust
- [x] Flight and landing: deterministic arc, land on platform tops and stay exactly there, fail when falling off the screen or hitting a wall
- [x] Mouse aim: the nozzle points at the cursor in whole degrees within a tuned range (full circle), shown on the HUD; release debounce so a chattering mouse switch cannot cut a charge short; a press held through a landing or restart starts the charge
- [x] Charge curve: power fills slowly through low and medium and rushes at the top, so a click nudges, mid jumps are easy to measure and a measured high burst is a skill shot; a full charge crosses the screen
- [x] Aiming into the ground: a burst short of full skids along the platform (farther with more power, or off the edge), a full-power burst slams the worker into the floor (a fail)
- [x] Over-charge: full power within the grace window, explosion fail after explode time, with a shaking warning before it
- [x] Bounce off platforms: hitting a platform's side or underside knocks the worker back and they fall (no fail); only the screen walls kill (wall splat)
- [x] Game rules node: attempt counter, automatic restart after a fail, level complete on reaching the exit platform
- [x] Stacked levels: next level sits above, camera pans up on level complete
- [x] Live tuning panel for balance values (debug builds only)

### Levels
- [x] Level scene format: start platform, exit platform, platforms, thrust multiplier as an exported value on the level root
- [x] 3 greybox test levels with different multipliers
- [x] ~~Playtest checkpoint: play the 3 levels, decide what to change, update `docs/GDD.md`~~ Superseded: the game grew past the 3 test levels; the later playtest checkpoints take its place

### Art
- [x] ~~Greybox look: plain rectangles for player, platforms and walls, using Endesga 32 colors; plain text for the gauge and charge meter. The screen walls use the hazard warning color, so they read as deadly while platforms read as safe~~ Superseded by the real art (Milestone 3)

### Audio
- [x] First-pass sounds: charge, launch, land, fail (rough, made with the renderer, see `docs/AUDIO.md`)

### Release
- [ ] First web export as a private itch.io draft: Godot export templates installed, Web export preset, zip uploaded as an HTML game, plays in the browser. Done: the Web export preset, and CI builds the web version on every PR; to do: the itch.io upload

## Milestone 2 - MVP (Reactor Core tutorial + Cooling and Ventilation)

Still mostly greybox. Goal: a complete short game from title screen to the end of 12 levels.

### Gameplay
- [x] ~~Gauge glitch-in at level start (flicker, then settle on the number)~~ Replaced by the mechanical gauge (Milestone 2, Art): a new number rolls in on the drums with a clunk
- [x] Pause menu (resume, quit to title)
- [x] Title screen over the live first screen: Continue, New climb, Credits
- [ ] Level select (per section, by checkpoint, reached checkpoints only)
- [x] Save progress in the browser (the restart point, for Continue)
- [x] ~~End-of-MVP screen ("to be continued")~~ Superseded: the full game's ending and end card

### Levels
- [x] Reactor Core: 5 tutorial levels teaching charge, landing spot, a changing gauge, bouncing off platforms, and over-charge
- [x] Level solver: a debug tool that simulates the real flight for every whole-degree angle and hold time, and lists per level which shots reach which platform (the winning angle and hold windows), so layouts can be tuned by the numbers and unintended routes (skipping a platform, reaching the next level early) are caught. First use: recheck the rebuilt Reactor Core (level 3's start-to-exit shortcut, level 5's safety-net slab)
- [x] Reactor Core layout sketch: the 5 levels drawn as one continuous climb with each level's goal, approved before building
- [x] Connected levels: each level starts on the previous level's exit platform. On a clear the camera scrolls up to the next level's frame while the worker stays standing, instead of riding up to a separate start. Reactor Core rebuilt from the approved sketch
- [x] Reactor Core as one climb: all 5 screens in place from the start so nothing pops in, each screen's top a checkpoint, the camera following the worker from screen to screen, a fail back to the last checkpoint. Layout redrawn as one piece so no screen blocks another's jumps. The level solver includes the screen above and marks landings that skip ahead. The camera frames the worker after every landing and rises with his flights, the bottom of that view is the fall line, and the jump's reach is tuned to the view (a full x1.0 jump stays on screen; the multiplier scales distance, so x2.0 flies twice as far)
- [x] Sections: each section its own climb, loaded on its own; landing on a section's top moves to the bottom of the next (greybox: a fade). The level solver and the reach overlay work per section
- [x] Fans: a stream that pushes flights through it (up, left or right, weak or strong), constant and visible, simulated by the solver and the reach overlay
- [x] Cooling and Ventilation: 7 greybox levels teaching the fans (plan in `docs/LEVELS.md`)
- [ ] Playtest checkpoint: someone new plays the MVP without help; fix where they get stuck

### Writing
- [x] Short intro: the earthquake and the climb out of the reactor (one or two screens, skippable): the opening on the first screen (`game/intro/`)
- [x] Tutorial hints in the Reactor Core levels: a controls hint on the first screen that goes at the first launch, and a safety sign on the back wall for the gauge
- [ ] Section and level names: the four sections have working names on their title cards (`docs/GDD.md`, **Proposed**, an open question); screens have none

### Audio
- [x] Sounds for the level complete and UI clicks (menu move, select and back)

### Release
- [ ] Updated private itch.io draft with the MVP

## Milestone 3 - Art and juice

Replace the greybox with real art for the MVP levels, and add game feel. Asset list and status: `docs/ART.md`.

### Art
- [x] Style test: worker sprite and one Reactor Core tile together in the game, palette and proportions approved
- [x] Worker animations: idle, charging, flying, landing, teeter
- [x] Jetpack thrust flame and over-charge warning (shake, blinking red lamp on the jetpack)
- [x] Thrust gauge with 7-segment digits and nozzle angle, charge meter
- [x] Mechanical thrust gauge: the multiplier on number drums that roll to a new number with ticks and a clunk, the angle on a sprung needle over a bigger dial and an odometer
- [x] Reactor Core tileset and background layers
- [x] Checkpoint post on every checkpoint, replacing the green line: its display always shows the multiplier of the screen it starts; its lamp is dark until reached, then green
- [x] Checkpoint lamp pops on: it flickers on with a few sparks as the worker reaches it
- [x] Section exit elevator: the last platform of a section is an elevator the worker rides up, a seamless move to the next section
- [x] Cooling and Ventilation: big water cooling pipes as platforms, running into the background so they need no supports; fans; background tiles
- [ ] Electrified screen walls for Reactor Core and Cooling and Ventilation: each section's own danger look (fence, live cables), with warning signs that vary per level. Done: Reactor Core's coil column with its signs, used in every section for now; to do: Cooling and Ventilation's live cables
- [x] Fail animations: jetpack explosion, wall splat, fall into the reactor
- [ ] Factory collapse in the background, worse each section up (`docs/GDD.md`, The collapsing factory): Reactor Core emergency lights and loose cables, Cooling and Ventilation steam leak, rising gauges and a fallen pipe, dust at every aftershock
- [x] HUD, title screen and menus in m6x11 (the one font, see `docs/ART.md`)
- [ ] Set review: look at all textures together in the game (worker, tilesets, backgrounds, walls, effects, HUD) and fix anything that does not fit the set: palette use, shading and outline style, light direction, detail density, contrast between foreground and background

### Gameplay
- [x] Launch and landing feel (greybox): crouch while charging and before launch, stretch on launch and in fast flight, landing squash, thrust flame, dust puffs on the platform top at launch and landing (sized by landing speed)
- [ ] Game feel: screen shake on hard fails, hit pause before fail animations, spark and steam particles
- [x] Near-miss teeter when landing close to an edge
- [ ] Collapse events: an aftershock (rumble, light shake, dust from the top edge) at random, more often and stronger each section up (a setting per section, presentation only)

### Audio
- [x] Fans: a wind loop
- [x] Rail carts: a rolling rumble
- [x] Elevator: doors, motor, arrival
- [x] Checkpoint posts lighting up
- [x] Section titles: a sting under the card (cut after playtest: it did not belong with the music)
- [ ] Final sound effects for everything in `docs/AUDIO.md`
- [ ] Ambience: the quake, aftershock rumbles, sirens and distant crashes, growing section by section; the steam leak
- [x] Music: the title theme, starting after the first input
- [x] Music and SFX volume settings

## Milestone 4 - Public release on itch.io

Goal: the MVP live as a public itch.io page.

### Gameplay
- [x] Settings menu: volumes, fullscreen
- [ ] Web polish: custom loading screen, audio unlock on first input, works after the browser tab loses focus. Done: the audio unlock (`AudioGate`)

### Writing
- [x] Credits screen, including font and engine licenses (the editor plugins are not exported, so they need none)
- [ ] itch.io page text: description, controls, tags

### Art
- [x] itch.io cover image (630x500), screenshots and a short GIF

### Release
- [ ] Tested in Chrome, Firefox and Edge on desktop
- [ ] itch.io page made public

## Milestone 5 - Full game

Order inside this milestone is decided after the public MVP feedback.

### Gameplay
- [ ] Decide chained jumps (queue-then-go or charge mid-flight) and build it if kept
- [x] Crumbling platforms: break a set time after the worker lands, come back a few seconds later and after a fail (Loading Bay, `docs/GDD.md` 5.8)
- [ ] Later: rare rising-hazard levels
- [x] Moving platforms: slide back and forth on a rail with a pause at each end, carry the worker, never add their speed to a jump; the level solver tries every release moment
- [x] Checkpoints every third screen (a screen's exit can be no checkpoint); the gauge changes only at checkpoints
- [ ] Hazards: steam vents, conveyors, crushers, mid-level multiplier changes
- [x] The surface ends the climb (greybox): no exit elevator in the last section; landing on its top walks the worker away from the shaft, shows a card, then the climb starts over
- [x] The yard: a whole screen outside the dock door, the ending's stage; landing on the surface walks the worker out through the door and the camera pans to it
- [x] Ending sequence: relief, the loading bay caving in, the camera rising into the sky, an end card with the attempts, back to the title screen (`docs/GDD.md`, Ending); with stand-ins until the art and sounds below are made

### Levels
- [x] Control Room: 9 greybox levels teaching moving platforms, three floors with a checkpoint after each (plan in `docs/LEVELS.md`)
- [ ] Playtest checkpoint: play the Control Room, decide what to change
- [x] Reactor Core and Cooling and Ventilation slightly harder: a checkpoint every second screen, the screens between sharing one number, layouts retuned with the solver
- [x] Loading Bay (first planned as the Main Shaft): 7 greybox levels teaching crumbling platforms, the last one the jump onto the dock floor at ground level (plan in `docs/LEVELS.md`)
- [ ] Playtest checkpoint: play the Loading Bay and the ending, decide what to change

### Art
- [x] Control Room: three floors of background tiles (Computer Room, Control Room, Offices) with a concrete floor slab at each checkpoint
- [x] Control Room: one background on every screen (the Computer Room's); the other two floors' walls and the slabs dropped
- [x] Control Room: platforms, designed against the new walls
- [x] Control Room: the moving platform's carriage and rail
- [ ] Control Room: electrified screen walls (sparking busbars)
- [x] Loading Bay: the freight hall's wall (charcoal cladding; wall lamps, small stenciled plates and a crane hook with a crate) and the concrete dock edge platforms with safety stripes
- [ ] Loading Bay: big closed dock doors on the hall wall, a stenciled level number per screen counting down to the dock, daylight from the door above growing each screen. Done: screen 7's row of closed dock bays beside the open door
- [ ] Loading Bay: crumbling ledges (cracked, chunks missing, the shake and the break) and electrified screen walls
- [x] The surface: the golden-hour sky over the factory skyline, seen through screen 7's open dock door
- [x] Relief at the surface: the worker takes off his jetpack, pulls off his mask and sinks to his knees, breathing
- [ ] Loading Bay: the arrival elevator jams (shudder, sparks, doors stuck part open)
- [x] The ending's collapse: the loading bay caving in behind him, the chimney toppling far off
- [x] The surface's sky alive: the smoke plume moving, embers and dust drifting in the low sun, birds flying up at the cave-in and the far birds flying away
- [ ] Collapse details for the Control Room and the Loading Bay (`docs/GDD.md`, The collapsing factory)
- [ ] More fail animation variants

### Audio
- [ ] Crumbling platforms: a crack on landing, grit rising as the time runs out, then the break. Done: the break
- [ ] Sounds for every new hazard and fail
- [ ] Music for each section (long silent rests between plays) and the ending. Done: the bed with its rests, the title theme, the ending's piano (`docs/AUDIO.md`, Music); to do: a layer per section and the melody phrases
- [ ] Near the surface: the rumble and sirens fade as wind and birds come in
- [ ] The Loading Bay's elevator jam, debris falling past, steel groans
- [ ] The ending: the worker's relief, the cave-in, the ending music. Done: the music, the canopy's and the chimney's falls; to do: the jetpack dying, his relief, the cave-in (stand-ins now)

### Writing
- [ ] Ending text

### Release
- [ ] Full game update on itch.io
- [ ] Later: Windows download, touch controls for mobile browsers

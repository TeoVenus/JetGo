# JetGo - Levels

Everything about the levels: the rules every layout follows and the plan for each level. The world and its sections are summed up in `docs/GDD.md` section 7; which levels are built is tracked in `docs/ROADMAP.md`. Items marked **Proposed** still need the owner's OK.

Check every layout with the level solver (`game/tools/level_solver/level_solver.gd`): it fires every shot from every standing spot with the real flight code and reports which platforms each one reaches and how wide the hold windows are.

## 1. How a level is built

- One level is one 640x360 screen, `game/levels/level_NN.tscn`. Levels are grouped in sections (`game/levels/<section>.tres`, a `Section` resource: title, levels in climb order, wall tiles); the play order is the `sections` list in `main.tscn`. Each section is built and climbed on its own. To playtest a later section, set **Start Section** on the `Main` node; it opens with the worker stepping out of the arrival elevator. To start further up a section, set **Start Screen** too: the worker starts on the checkpoint below that screen. Both work in debug builds only; keep them at 1 in commits, a test checks it.
- A fan is a `Fan` node in the level (`game/fan/fan.gd`): its position is the stream's top-left corner, `size` the stream, `blow` up, left or right, `strong` for the strong push. Place its housing (drawn just outside the stream, on the side the air comes from) on a pipe's side, as thick as the pipe, or for an updraft along a pipe's top, no wider than the pipe. A housing standing alone in the air reads as a wall (upright) or a ledge (flat): blow sideways from a screen wall instead, as a big wall vent (`wall_vent`, a stream 112 px tall starting 48 px from the wall it blows away from, i.e. at x 48 or ending at x 592).
- Platforms are multiples of 16 px. The left and right screen walls (16 px each) are electrified and kill; platforms never do (they bounce).
- A moving platform is a `MovingPlatform` (`game/moving_platform/moving_platform.tscn`, see `docs/GDD.md` 5.6): placed at the home end of its way, `travel` px sideways from there (negative: to the left), at `speed`, waiting `pause` seconds at each end; `delay` starts it further into its cycle, so two on one screen can move out of step. In the editor a cyan outline marks the far end. The moving platforms of one screen share one cycle (travel, speed and pause; only `delay` sets them apart), so the screen has one rhythm to read and the solver covers every moment of it (a test checks it). Keep each one's whole way at least 42 px from both screen walls (a test checks it), out from under other platforms by more than the worker's height (48 px), and keep standing spots clear of it.
- A crumbling platform is a `CrumblingPlatform` (`game/crumbling_platform/crumbling_platform.tscn`, see `docs/GDD.md` 5.8): a platform that breaks `crumble_time` after the worker lands on it and comes back later. Keep a solid platform or the start under the first one a player meets, so its first break is safe.
- A screen's exit is a checkpoint unless the level's `checkpoint` is off: then it has no post and is no restart point, and the screen above must keep the same thrust multiplier (the gauge changes only at checkpoints; a test checks it). From the Control Room on, fewer exits are checkpoints (see each section's plan).
- Cooling and Ventilation platforms are coolant pipes (`style` Pipe on the platform). A pipe draws exactly its hitbox and turns into a plate on the wall at both ends, so there is nothing to set; only the flat plates' rims show 4 px around its ends.
- Levels form one continuous climb. Only the first level of a section has its own start platform, with the 56 px left of it kept clear from its top down: the arrival elevator rides up there. Every later level starts on the previous level's exit: its `Start` marker sits at y 300 on the exit's top. A level's exit top is usually at y 80 (a 220 px rise); it may sit lower when the level needs less climb, and the level above starts that much lower.
- **Proposed, in playtest:** the levels of a section are the screens of one climb, all in place from the start; each screen's exit is a checkpoint and the last one is the section's goal (see `docs/GDD.md` section 6). The top 140 px of each screen is the bottom of the next one, so a screen's platforms can block the jumps of the screen below: lay out the whole climb as one piece. Landing on a higher screen early skips the rest of the screen (its checkpoint still counts); the level solver marks it (keep it rare and hard, never easier than the intended route).
- **The camera and the fall line (in playtest):** after every landing the camera frames the worker with his feet 88 px above the bottom of the view and 272 px of view above him (`view_below_feet` in the tuning). The bottom of that view is the fall line of his next jump. Lay platforms out with that view in mind: from each standing spot, every platform a jump can hit must be in its view (the reach overlay marks a landing above the view in red), and a missed jump can fall back at most 88 px.
- Each level sets one thrust multiplier, shown on the gauge. It changes only on a checkpoint (the exits): its signal post (lamp and small display) marks where the number will change, and a fail returns to that checkpoint with its number.
- Levels have no background of their own: one wall of tiles is drawn behind the whole climb (`Background` in `main.tscn`, see `docs/ART.md`). It lays itself out from the levels, keeping plain wall behind every platform, so a layout change needs nothing else. Each catwalk platform is bolted to the nearer screen wall with its `bracket` setting (decoration only), unless it is meant to look free-standing.

## 2. Design rules

- **Every level has a goal (Proposed):** each level is built around one idea the player should leave with. The layout teaches it, text only helps. The first meeting with a new idea is safe, then the level asks for it. Each level adds one new idea and reuses the old ones.
- **Reach:** a full charge reaches about 200 px up and 400 px across at x1.0, and the multiplier scales both (x1.5: 300 and 600). Size the gaps to the screen's multiplier: what is a stretch at x1.0 is an easy hop at x1.5.
- **No one-jump clears:** an exit must never be reachable in one jump from anywhere on the start platform (the previous level's exit, where the first attempt starts). The reliable way is to put the exit directly above the start, covering it: with no mid-air control a flight cannot pass the exit's edge on the way up and come back onto it. In Reactor Core every checkpoint is the same 128x48 slab at x 256-384, so the climb is a central column and each level's route goes out to one side and back in. The level solver checks it.
- **Jump length sets difficulty:** the hold window of a jump is roughly the target's width over the distance, at any multiplier, and a high jump is harder than a flat one. At x1.0 a hop up to 80 px over up to 140 px gives a window of about 13-17 frames; 120 px up, 3-10. Tutorial jumps stay in the comfortable range. Skips (landing past the next platform) should need a window of 3 frames or less.
- **Clear takeoffs:** keep platforms out of the arcs that leave lower platforms (no ledge hanging over a takeoff spot).
- **No dead ends:** no pit without a way out. Holding until the jetpack explodes works as a restart, but no level may need it.
- **Safety signs (Reactor Core):** a `SafetySign` child of the level, placed where it shows while the worker stands on the level's start. It hangs on the back wall, which scrolls at half speed, so it sweeps across the screens around it: it must stay clear of every platform and fan in every resting view, no resting view may show two signs, and no sign repeats (`tests/section_wall_test.gd`).
- **Every jump has a bottom:** the fall line is the bottom of the view the jump left from, so a fall never drops into a part of the climb the player cannot see.

## 3. Reactor Core (5 levels, the tutorial)

One climb up the shaft, laid out as one piece (**Proposed**, in playtest): a central column of checkpoints, each right above the one below, and each level's route out to one side and back in, alternating sides so no level's platforms sit in another's jumps. Outer ledges are low and inner ones high, so no ledge hangs over a takeoff. No hazards beyond the walls: charge, launch, landing spot, the gauge changing, bouncing off platforms, and over-charging.

1. **Lift-off** (x1.0): out to a wide ledge at the right, up to a smaller step back toward the middle, then onto the checkpoint above the start. Hard to fail: the player learns that a longer hold means a longer jump and that the cursor aims, and a jump straight up bonks the checkpoint's underside and drops back, safely. The reactor stands on the left side of the screen, sunk a third below its bottom edge, from the left wall to the elevator shaft beside the start platform: a set piece that shows where the climb starts. It is off the route, where a jump only falls anyway: its vessel sheds the worker off (he slides down its rim and falls) and is never stood on, and its glowing pool is the reactor fail (`game/reactor/`, see `docs/GDD.md` 5.3). A hop back off the vessel can still land on the start platform. The controls hint stands over the start, clear of Step 2 and the aim arrow, until the first launch.
2. **Read the gauge** (x1.6): one ledge out to the left, then up onto the checkpoint. The hold that worked at x1.0 now overshoots toward the electrified left wall. The lesson: read the number at every checkpoint. A NOTICE sign right of the checkpoint backs it up: "CHECK THRUST EVERY JUMP".
3. **Live walls** (x1.2): out right to a ledge 16 px from the right wall, so an overshoot is a wall splat, up to a step in the middle, then onto the checkpoint. The lesson: walls kill, platforms don't, and where you land on a ledge sets up the next jump. No safety sign: one wall splat teaches it, and a sign here was only noise.
4. **Short thrust** (x0.8): a low ledge by the left wall, a step above it, then a short rise to the checkpoint (its top at y 116). Every jump needs more hold than it looks like.
5. **Full power** (x0.6): three steps up the right side and back onto the section's exit (its top at y 96). The jumps need near-full charges, so the player meets the sputter past full naturally and learns to let go in time. It combines everything before it as the section's final exam. A CAUTION sign high on the left, "DO NOT OVERCHARGE", up where it never shares a view with screen 2's sign.

Two skips are accepted, both onto level 3's first ledge, past checkpoint 2, and both no easier than the route: from level 2's start, a near-full jump at the right angle (a hold window of about 4 frames), and from level 2's ledge, a full jump (a hold window of 1-2 frames).

## 4. Cooling and Ventilation (7 levels, `level_06` to `level_12`)

The reactor's cooling plant, its own climb after Reactor Core. The new idea is air: fans whose streams push a flight (see `docs/GDD.md` 5.5). The platforms are big water cooling pipes (see `docs/ART.md`). Each screen teaches one thing about the wind, and the gauge keeps changing under it: the fans do not scale with the multiplier, so the same fan matters more at low thrust. Greybox first, numbers tuned with the solver.

| # | Name | Thrust | Lesson | Layout |
|---|---|---|---|---|
| 1 | **Updraft** | x1.0 | Wind exists and helps | A floor fan blows straight up between the start and a ledge higher than any plain jump reaches. Flying through the column carries the worker up; a miss drops back onto the start, so it is safe. |
| 2 | **Crosswind** | x1.2 | Wind pushes sideways | A wall vent on the left wall blows across the route from a low left ledge to the checkpoint, away from the electric wall: the first meeting is safe. The wind shifts where a jump lands; it is not needed to make it (with the checkpoint at a fixed height, a jump that only reaches with the wind's help needs a full charge). |
| 3 | **Headwind** | x1.5 | Wind can work against you | The route goes back through a stream blowing against the jump: more hold, or aim over or under the band. The higher gauge helps, if read. |
| 4 | **Strong fan** | x0.7 | Low thrust makes wind matter more | A weak jetpack and one strong updraft: the climb is only possible on the air, and the trick is where to enter the column. |
| 5 | **Chimney** | x0.5 | Chaining updrafts | Two short updraft columns stacked up the right side like stepping stones: jump into one, land on its ledge, jump into the next. On the right so nothing hangs over screen 4's column. |
| 6 | **Wall wind** | x1.8 | Wind plus overshoot | High thrust and a wall vent on the right wall blowing left across the jump from the right ledge up to the checkpoint: a careless full jump is blown past it into the left electric wall. Short, precise holds. |
| 7 | **Exhaust shaft** | x1.0 | The exam | Updraft and crosswind on one route, back at x1.0 to test the player's feel for the gauge again. The updraft's fan stands on the left end of screen 6's checkpoint pipe, widened to the left for it (its post on the right end), so a fall down the column lands on the checkpoint; the crosswind is a wall vent on the left wall. The top platform is where the section's exit elevator goes. |

Greybox numbers (quick check with the flight copy; the level solver confirms the routes): every hold window on the route is 6 frames or more, most 8-30. Screens 1, 4 and 5 cannot be cleared without their fans. Fan layout rules learned here:

- **Wide columns:** a jump leaning toward its target drifts out of a narrow updraft before the air has lifted it. Make a column wide enough to carry a leaning jump (screen 4's is 112 px), and put its top near the target.
- **Nothing over a strong updraft:** a column carries a jump far higher than the gauge suggests, so keep platforms (including the next screen's) out of the air above it.

Accepted skips, all no easier than the route: from screen 3's start (left end) and ledge onto screen 4's ledge (hold windows of 4 and 3 frames), from the far left end of screen 7's start, inside the updraft, onto the top (3 frames at nearly full charge; a restart stands clear of the column), and a few one-frame shots.

## 5. Control Room (9 levels, `level_13` to `level_21`)

The plant's computer and office floors, close to the surface. The new idea is moving platforms (see `docs/GDD.md` 5.6): the release gets a *when*. Three floors of three screens; the top of each floor is a checkpoint (after screens 3 and 6; screen 9 is the section's top), and screen 8's exit too, so the last and hardest screen is never chained to the two below it: a fail costs at most three screens, and each floor has one number on the gauge. Each floor is faster, smaller and harder to read than the one below. Each floor has its own wall, a concrete floor slab between them under each checkpoint; the platforms still stand as raised floor sections and the moving ones are rail carts (see `docs/ART.md`).

| Floor | Thrust | Moving platforms | Platforms |
|---|---|---|---|
| 1 Computer Room (screens 1-3) | x0.8 | 40 px/s, 1.5 s pauses | 64-96 wide |
| 2 Control Room (screens 4-6) | x0.7 | 70-80 px/s, 0.6-0.8 s pauses | 32-64 wide |
| 3 Offices (screens 7-9) | x1.0 | 100 px/s, 0.4 s pauses | 32-48 wide |

| # | Name | Lesson | Layout | Hardest jump (solver) |
|---|---|---|---|---|
| 1 | **On the rails** | Jump onto a moving target | A rail slides beside the start; from it up to a ledge by the right wall, then over to the exit. A miss falls back onto the start. | rail to ledge: 8-14 frames |
| 2 | **Ride it** | Riding is the way across | A rail ferries the worker from beside the start to the far left; only from its far end does the small ledge by the left wall come in reach (jump during the pause there), then up to the exit. | rail to ledge: 7 frames, during the 1.4 s pause |
| 3 | **Rail to rail** | Two moving platforms | Low rail, high rail moving toward each other, exit: the first checkpoint. Wait until they come close. | low to high rail: 10-16 frames |
| 4 | **Weak jets** | Low thrust makes the rails the only way up | A low rail out right to a ledge by the right wall, then a high rail back left to the exit. | ledge to high rail: 5-10 frames |
| 5 | **Out of step** | Rails half a cycle apart | The high rail waits at its far end while the low one arrives: jump on its schedule, not yours. | low to high rail: 6-10 frames, 2-3.3 s per 4.8 s |
| 6 | **Narrow** | A 32 px rail, short pauses | A narrow fast rail to a ledge reachable only from the rail's home end: the checkpoint of the second floor. | rail to ledge: 12 frames, 0.5-0.6 s per 3.6 s |
| 7 | **Crosswind** | The air is back | A fast rail carries the worker left into a wall vent's stream blowing toward the left electric wall; up to a ledge by the fence, then the exit. The rail's far end stops mostly clear of the exit above it, so the jump to the ledge has room under the exit. | rail to ledge: 18-20 frames, at the rail's far end |
| 8 | **Fast pair** | Fast rails out of step | Low and high rail at 100 px/s, one second apart. | low to high rail: 8-15 frames |
| 9 | **The top floor** | The exam | A 32 px rail, a 32 px ledge by the right wall, a 32 px high rail, and a headwind from the left wall over the last jump to the top, where the exit elevator waits. | low to high rail: 8 frames |

Accepted skips, all no easier than the route: from screen 3's high rail onto screen 4's low rail, past the first checkpoint (2 frames at nearly full charge), from screen 8's high rail straight up onto screen 9's low rail (8 frames at nearly full charge: wider than a skip should be, but harmless, since that rail is the next step of the route and the checkpoint still counts), and from screen 9's start straight onto its ledge or high rail (1 frame at full charge).

## 6. Loading Bay (7 levels, `level_22` to `level_28`)

**Proposed.** The plant's tall freight hall up to the loading dock, the escape to the surface (`levels/loading_bay.tres`). The new idea is crumbling platforms (see `docs/GDD.md` 5.8): the hold gets a deadline. The arrival freight elevator jams on the way up and the worker steps out onto a dock ledge in the hall. Every platform is a concrete dock edge (`style` Dock, see `docs/ART.md`). One checkpoint, after screen 3: screens 1-3 teach crumbling, screens 4-7 are one stretch with one number on the gauge. Screen 7 is the dock floor at ground level, its great door open on the plant yard: landing on it ends the climb (no exit elevator).

Every screen shows how close the dock is: a big stenciled level number on the hall wall counting down, and more daylight from the door above on each (see `docs/ART.md`).

| # | Name | Lesson | Layout |
|---|---|---|---|
| 1 | **Loose** | A cracked ledge holds only a moment | A crumbling ledge just above the start: if it breaks, he drops back onto the start, safe. From it to a solid ledge, then the exit. |
| 2 | **Keep moving** | Land and go | Two crumbling ledges in a row on short, comfortable hops, then a solid exit. |
| 3 | **Long hold** | The charge eats the time | From a crumbling ledge, the jump to the exit needs a near-full charge: plan it before landing. The checkpoint. |
| 4 | **Hall draft** | The ventilation is back | An updraft from the hall's fan carries the jump from a crumbling ledge up to a ledge out of a normal jump's reach. |
| 5 | **Crosswind** | Air toward the fence | A wall vent's stream blows toward an electric wall over the jump between two crumbling ledges. |
| 6 | **Last racks** | The exam | Three small crumbling ledges up the hall to the dock, no solid rest between. |
| 7 | **Daylight** | Out | Up onto a ledge at the left (the `Lip`), then one jump right onto the dock floor (the exit, `Ground`, y 148), which runs from over the start's right half through the open dock door to the right wall: a wide, clean landing, the reward. The floor's overhang is on purpose: jumps straight up from the start bonk its underside, so the start never skips the Lip but from its very left end at near-full charge (a hold window of 4 frames; falling short drops him a screen). Landing on the floor ends the climb (`docs/GDD.md`, Ending); the ending walks him away from the screen's middle, right, out through the door, so keep the floor past the door wider than the walk. The door (`DockDoor`, `levels/backgrounds/dock_door.png`) stands on the floor at x 420; right of it the golden-hour sky (`Sky`, `levels/backgrounds/surface.png`, mirrored and cut to the yard) sits on the floor's top, 148 px of it in play, clear of the HUD's gauge on the left; the rest is for the ending's rise. |

Thrust: screens 1-3 x1.0, screens 4-7 decided in greybox.

Accepted skips, both harder than the route: from screen 4's top crumbling ledge onto screen 5's first one, past screen 4's exit (full charge, a hold window of 1 frame), and from screen 7's start onto the dock floor (see screen 7, 4 frames).

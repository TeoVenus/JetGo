# JetJetGoGo - Levels

Everything about the levels: the rules every layout follows and the plan for each level. The world and its sections are summed up in `docs/GDD.md` section 7; which levels are built is tracked in `docs/ROADMAP.md`. Items marked **Proposed** still need the owner's OK.

Check every layout with the level solver (`game/tools/level_solver/level_solver.gd`): it fires every shot from every standing spot with the real flight code and reports which platforms each one reaches and how wide the hold windows are.

## 1. How a level is built

- One level is one 640x360 screen, `game/levels/level_NN.tscn`. The play order is the `levels` list in `main.tscn`.
- Platforms are multiples of 16 px. The left and right screen walls (16 px each) are electrified and kill; platforms never do (they bounce).
- Levels form one continuous climb. Only the first level has its own start platform; every later level starts on the previous level's exit: its `Start` marker sits at y 300 and the exit's top at y 80, so each clear scrolls the camera up 220 px while the worker keeps standing.
- The next level appears only on the clear, so it cannot be reached early. The screen's bottom edge is the fall line: a fall never drops into an earlier level.
- Each level sets one thrust multiplier, shown on the gauge.
- Levels have no background of their own: one wall of tiles is drawn behind the whole climb (`Background` in `main.tscn`, see `docs/ART.md`). It lays itself out from the levels, keeping plain wall behind every platform, so a layout change needs nothing else. Each catwalk platform is bolted to the nearer screen wall with its `bracket` setting (decoration only), unless it is meant to look free-standing.

## 2. Design rules

- **Every level has a goal (Proposed):** each level is built around one idea the player should leave with. The layout teaches it, text only helps. The first meeting with a new idea is safe, then the level asks for it. Each level adds one new idea and reuses the old ones.
- **No one-jump clears:** a full charge lobs the worker far above the screen and down almost anywhere, and holding past full fires the same shot for up to a second, so it is easy. An exit must therefore never be reachable in one jump from anywhere on the start platform (the previous level's exit, where the first attempt starts). The reliable way is to put the exit directly above the start: with no mid-air control, a flight cannot go out and come back, so every level is a trip out and back. Otherwise a platform has to block every such lob. The level solver checks it.
- **Jump length sets difficulty:** the hold window of a jump is roughly the target's width over the distance, at any multiplier, so a 460 px jump onto a 112 px ledge is about a 3-frame (50 ms) window. Tutorial jumps stay around 220 px or less.
- **Clear takeoffs:** keep platforms out of the arcs that leave lower platforms (no ledge hanging over a takeoff spot).
- **No dead ends:** no pit without a way out. Holding until the jetpack explodes works as a restart, but no level may need it.
- **Every level has a bottom:** losing whole screens of progress clashes with the "failure is funny and fast" pillar.

## 3. Reactor Core (5 levels, the tutorial)

One climb up the shaft. No hazards: charge, launch, landing spot, the gauge changing, bouncing off platforms, and over-charging.

1. **Lift-off** (x1.0): get used to the jetpack. Three wide steps up and to the right, each a different size, walls far away. Hard to fail; the player learns that a longer hold means a longer jump and that the cursor aims. A pillar hangs from the top of the screen, so a full-charge lob from the start cannot drop onto the exit.
2. **Read the gauge** (x2.0): the first jump is level 1's middle jump mirrored, but the gauge says x2.0, so the hold that just worked overshoots. The lesson: read the number every level. A high hop back to the right, onto the exit right above the start, confirms the new scale.
3. **Live walls** (x1.3): the start and the exit are pressed against the electrified right wall, the exit right above the start. Out to a ledge in the middle and back: overshooting the exit means a wall splat, and where you land on the ledge sets up the jump back. The lesson: walls kill, platforms don't, and the landing spot matters.
4. **Low ceiling** (x0.9): a slab over the way to the left ledge. A flat arc slips under it; a high lob bonks it and the worker drops onto a floor below and carries on. The lesson: the angle is a choice, and bouncing off a platform is safe. A roof over the start, right of the exit, stops a lob from the start reaching the exit (a redesign that requires the bonk is next).
5. **Full power** (x0.6): every jump needs a near-full charge, so the player meets the over-charge warning naturally and learns to let go in time. It also combines everything before it as the section's final exam. No new mechanic. Level 4's slab still shows at the bottom and catches short jumps (kept for now, under playtest).

## 4. Coolant Pumps (7 levels)

Pipes, steam vents, flooded floors. Not planned yet; the MVP needs its first levels (see `docs/ROADMAP.md`).

## 5. Assembly Line (9 levels) and Smokestacks (11 levels)

Milestone 5. Assembly Line: conveyors, robot arms, crushers. Smokestacks: the final climb up the chimneys into open sky, the escape.

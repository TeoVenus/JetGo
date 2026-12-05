# JetJetGoGo - Levels

Everything about the levels: the rules every layout follows and the plan for each level. The world and its sections are summed up in `docs/GDD.md` section 7; which levels are built is tracked in `docs/ROADMAP.md`. Items marked **Proposed** still need the owner's OK.

Check every layout with the level solver (`game/tools/level_solver/level_solver.gd`): it fires every shot from every standing spot with the real flight code and reports which platforms each one reaches and how wide the hold windows are.

## 1. How a level is built

- One level is one 640x360 screen, `game/levels/level_NN.tscn`. The play order is the `levels` list in `main.tscn`.
- Platforms are multiples of 16 px. The left and right screen walls (16 px each) are electrified and kill; platforms never do (they bounce).
- Levels form one continuous climb. Only the first level has its own start platform; every later level starts on the previous level's exit: its `Start` marker sits at y 300 and the exit's top at y 80, so each level rises 220 px.
- **Proposed, in playtest:** the levels of a section are the screens of one climb, all in place from the start; each screen's exit is a checkpoint and the last one is the section's goal (see `docs/GDD.md` section 6). The top 140 px of each screen is the bottom of the next one, so a screen's platforms can block the jumps of the screen below: lay out the whole climb as one piece. Landing on a higher screen early skips its checkpoint; the level solver marks it (keep it rare and hard, never easier than the intended route).
- **The camera and the fall line (in playtest):** after every landing the camera frames the worker with his feet 88 px above the bottom of the view and 272 px of view above him (`view_below_feet` in the tuning). The bottom of that view is the fall line of his next jump. Lay platforms out with that view in mind: from each standing spot, every platform a jump can hit must be in its view (the reach overlay marks a landing above the view in red), and a missed jump can fall back at most 88 px.
- Each level sets one thrust multiplier, shown on the gauge.
- Levels have no background of their own: one wall of tiles is drawn behind the whole climb (`Background` in `main.tscn`, see `docs/ART.md`). It lays itself out from the levels, keeping plain wall behind every platform, so a layout change needs nothing else. Each catwalk platform is bolted to the nearer screen wall with its `bracket` setting (decoration only), unless it is meant to look free-standing.

## 2. Design rules

- **Every level has a goal (Proposed):** each level is built around one idea the player should leave with. The layout teaches it, text only helps. The first meeting with a new idea is safe, then the level asks for it. Each level adds one new idea and reuses the old ones.
- **Reach:** a full charge reaches about 200 px up and 400 px across at x1.0, and the multiplier scales both (x1.5: 300 and 600). Size the gaps to the screen's multiplier: what is a stretch at x1.0 is an easy hop at x1.5.
- **No one-jump clears:** an exit must never be reachable in one jump from anywhere on the start platform (the previous level's exit, where the first attempt starts). The reliable way is to put the exit directly above the start, covering it: with no mid-air control a flight cannot pass the exit's edge on the way up and come back onto it. The level solver checks it.
- **Jump length sets difficulty:** the hold window of a jump is roughly the target's width over the distance, at any multiplier, and a high jump is harder than a flat one. At x1.0 a hop up to 80 px over up to 140 px gives a window of about 13-17 frames; 120 px up, 3-10. Tutorial jumps stay in the comfortable range. Skips (landing past the next platform) should need a window of 3 frames or less.
- **Clear takeoffs:** keep platforms out of the arcs that leave lower platforms (no ledge hanging over a takeoff spot).
- **No dead ends:** no pit without a way out. Holding until the jetpack explodes works as a restart, but no level may need it.
- **Every jump has a bottom:** the fall line is the bottom of the view the jump left from, so a fall never drops into a part of the climb the player cannot see.

## 3. Reactor Core (5 levels, the tutorial)

One climb up the shaft, laid out as one piece (**Proposed**, in playtest): the route zigzags so no screen's platforms sit in another screen's jumps. Each screen's checkpoint is its highest platform. No hazards: charge, launch, landing spot, the gauge changing, bouncing off platforms, and over-charging.

1. **Lift-off** (x1.0): get used to the jetpack. Three steps up and to the right, each a different size, walls far away, onto the checkpoint at the right. Hard to fail; the player learns that a longer hold means a longer jump and that the cursor aims.
2. **Read the gauge** (x2.0): the first jump, out left to a ledge, is screen 1's middle jump mirrored, but the gauge says x2.0, so the hold that just worked overshoots. The lesson: read the number every screen. A long hop up to the checkpoint against the left wall confirms the new scale.
3. **Live walls** (x1.3): the start and the checkpoint are pressed against the electrified left wall, the checkpoint right above the start. Out to a ledge in the middle and back: overshooting the checkpoint means a wall splat, and where you land on the ledge sets up the jump back. The lesson: walls kill, platforms don't, and the landing spot matters.
4. **Low ceiling** (x0.9): the start is a long catwalk with a slab over its far end, on the way to the ledge at the right. A flat arc slips under the slab; a high lob bonks it and the worker drops back onto the catwalk and tries again. The lesson: the angle is a choice, and bouncing off a platform is safe. Then up around the checkpoint's left end.
5. **Full power** (x0.6): every jump needs a near-full charge, so the player meets the over-charge warning naturally and learns to let go in time. Left, left again and up, zigzagging to the section's exit at the top. It also combines everything before it as the section's final exam. No new mechanic.

## 4. Coolant Pumps (7 levels)

Pipes, steam vents, flooded floors. Not planned yet; the MVP needs its first levels (see `docs/ROADMAP.md`).

## 5. Assembly Line (9 levels) and Smokestacks (11 levels)

Milestone 5. Assembly Line: conveyors, robot arms, crushers. Smokestacks: the final climb up the chimneys into open sky, the escape.

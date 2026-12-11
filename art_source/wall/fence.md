# The yard's perimeter fence

Screen 7's right screen wall above the dock floor: the electrified perimeter fence of the plant yard, seen edge-on. During play it kills like every screen wall; when the worker lands on the dock floor its power dies and its gate swings open, and he walks out through it (`game/wall/yard_fence.gd`, opened by `main.gd`). Below the dock floor the wall stays the Reactor Core coil column (`coil_column.md`). All files in `game/wall/sprites/`, built by `fence.py` (in this folder) from the PixelLab picks.

## Concept (PixelLab)

`inpaint_image_pro_flash`, 6 generations each, into the right 16 px of screen 7 above the dock floor, the way the coil column was made: `fence_concept_source.png` is a 64x196 crop of the screen's right edge (x 576-640, y 0-196) with the coil column, its arcs and the HUD painted over with sky; mask x 48, y 0, 16x148 (the dock floor's top is at 148). Context image: the screen from x 448 to 640 with the worker on the floor for scale, bounding box (128, 0, 64, 196), usage "the platformer screen around it: match its pixel scale, chunky shapes, values and flat shading; the worker shows the scale".

Picked, concept A: `fence_concept_pixellab.png` (job `1882445e-0c87-4926-8bc1-570f3cbb9506`, seed 5). Prompt: "The right screen edge of a side-view platformer, standing outdoors on the dock floor in front of the sky: a narrow, tall electrified perimeter security fence of a 1980s nuclear plant, seen edge-on from the side, 16 px wide, from the floor up to the top of the image. A massive dark steel fence post with chunky bolted brackets; on the side facing the room (left) a row of big white ceramic insulators every 24 px carrying live wires, the wires' ends glowing hot red; at the top coils of chunky barbed wire; at the bottom, from the floor up to about 64 px, the heavy frame edge of a steel gate with big hinges and a padlocked latch. Chunky, simple, big readable shapes, dark steel greys with a few rust streaks, flat 2-3 tone shading, light from the top left. Red only on the live wire ends. No text, no stripes, no outline."

Not picked, concept B: a lattice tower with cross braces and angled barbed-wire arms (`fence_concept_b_pixellab.png`, job `4df7294e-6ccb-4999-9855-7bdceba9576e`, seed 17).

## Fence

`fence_right.png`, 16x148: the pick's strip cut out of the sky (every pixel that differs from the source and is not a sky color), the platform color `c0cbdc` taken down to `8b9bb4`. Its red wire ends were faint, so `fence.py` draws a live red clamp (`e43b44`, `a22633` under) on the tip of each of the six insulators. `yard_fence.gd` draws it with its bottom on the dock floor and a high-voltage sign on it.

## Arcs

`fence_arcs_right.png`: 4 frames of 20x148, the fence at x 4 of each frame, played at the coil column's 80 ms. Jagged white bolts with a red edge jump from clamp to clamp, bulging up to 4 px into the room, and sparks spit off the clamps (`ARC_PLAN` in `fence.py`, fixed seed), drawn like the coil column's arcs.

## Gate

`fence_gate_right.png`: 9 frames of 128x148, the fence's post at x 4 of each frame, played once at 10 FPS after a 0.4 s pause when the power dies. Frame 0 is the fence with its clamps dark (rust instead of red); frames 1-8 the gate swinging open away from the viewer on its left hinge until it stands face-on, a tall steel frame with a chain-link panel and a diagonal brace, reaching 120 px into the yard.

`animate_image_pixminimax`, 8 frames, 1 generation: `fence_gate_pixellab.png` (job `207e0ad4-6356-46b8-8b57-ae7f4a82dfc1`), first frame the dead fence on a 128x148 canvas. Prompt (subject "a tall steel security fence gate seen exactly edge-on from the side: a thin dark steel post with ceramic insulators and barbed wire on top, at the left edge", initial pose "closed, seen edge-on as a thin vertical post"): "The tall gate swings open away from the viewer on a hinge at its left edge, turning like a door: as it rotates, its face comes into view and widens to the right, a tall dark steel frame with a chain-link mesh panel and a diagonal brace, until it is fully open, seen face-on, stretching from the left edge across to the right. The bottom stays on the ground line, the top stays at the same height. Ends still, fully open. Same dark steel colors, flat shading." Snapped to the palette; colors outside the fence's role mapped to dark steel and rust (`GATE` in `fence.py`), so no red is left once the power is off.

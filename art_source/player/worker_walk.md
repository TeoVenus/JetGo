# worker_walk.png

The walk, 8 frames of 48x64, left to right (384x64 sheet): one full cycle, a step with each leg, facing right (mirrored to walk left). Played only when the worker walks into and out of the section elevator (`walk` in `worker_frames.tres`, loop, 16 FPS). The clip starts and ends on the idle pose, so the moves from and to idle need no in-between frame. The planted boot slides back about 2.5 px a frame, so `elevator_walk_speed` is 40 px/s to keep it planted.

1. `animate_character` on character `dd37b6de-3768-4d5e-84f8-584c547b1ff7`, mode pixminimax, east, 8 frames, keep first frame, the Endesga 32 subset palette of `worker_idle.md`, start and end frame = `worker_idle.png` padded to 64x64 at x + 8, `initial_pose` "standing upright in profile facing right, arms down at his sides, legs together". Animation group `09cf78ef-b2aa-4dec-a52d-d42a099f29fa` ("walk pixminimax"), job `544ae6c6-f3e5-4120-a0af-41a0852154a9`. Saved as `worker_walk_pixellab.png` (9 frames of 64x92 in a row; the idle frame sits at (8, 14), frame 0 is `worker_idle.png` pixel for pixel).
2. `worker_walk.py` crops frames 1-8 to 48x64. The tank keeps its shape; what changes over it is the near glove swinging back in front of it, so nothing is copied back from the idle frame.

Prompt: "side view in profile facing right the whole time, never turning toward the viewer: a calm, steady walk cycle to the right, one full cycle. Starts with the legs together, steps forward with the front leg (heel down, back leg pushing off), legs pass together again, steps forward with the other leg, and ends back with the legs together in the start pose. The arms swing a little opposite to the legs, the body bobs up 1 px as the legs pass. The jetpack tank on his back stays the same shape and moves only with the body. The hard hat stays on."

Not used:
- The same prompt in mode v3 (group `a9998f3e-91d8-474e-943f-b14015ff3f1c`): the legs smeared instead of stepping.
- The PixelLab "Walking" state (character `4045ad89-fdf9-4ed6-a3fb-a5a8ffe1190a`): a redraw of the worker, taller, with a different jetpack and mask, so frames drawn toward it would not match the game's sprite.

Checked: Endesga 32 only, alpha 0 or 255, boots on the bottom row; in the game walking out of the arrival elevator and into the exit elevator.

# worker_apex.png

One frame, 48x64, facing right: the worker curled up round at the top of the arc, the "uh-oh" moment. The game shows it while the vertical speed is within `APEX_SPEED` (150 px/s) of zero, between the fly loop and the fall loop.

1. `animate_character` on character `dd37b6de-3768-4d5e-84f8-584c547b1ff7`, mode pixminimax, east, 8 frames, keep first frame, Endesga 32 subset palette, start = the launch key pose (frame 3 of `worker_launch.png`, padded to 64x64 at x + 8). Animation group `0b64e4ff-d692-467b-91ae-67a3a49b0325` ("apex and fall"), job `a07f4181-b384-464a-8804-7344bf8ab7dd`. Output canvas 64x96, the start frame sits at y + 16.
2. Used frame 3, cropped to 48x64 at (8, 16), so it keeps the body's height in the frame. Frames 5-8 (arms up) became the start of `worker_fall.md`.

Prompt: "reaching the top of a jump and starting to fall in a panic: the stretched body slows, knees pull up and the body curls round and compact, both arms swing out wide to the sides, then he drops: both arms thrown straight up above the head with hands open, legs dangling, the yellow hard hat lifting a little off the head. The jetpack stays on his back unchanged, the head and respirator mask stay visible"

A first try with `edit_image_pro_flash` on `worker_idle.png` (jobs `20f68f96-306b-478d-ad6c-055409bbda37` apex, `609fd4f5-a54a-4164-b169-a111396bcdac` fall) lost the character: the jetpack turned into a second head and the fall pose lost its head. Animating from our own frames keeps him on model.

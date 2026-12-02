# worker_fly.png

Four "fly up" frames, 48x64 each, left to right (192x64 sheet), facing right, toes on the bottom row like `worker_launch.png`. After the three launch frames the game loops them at 150 ms each while rising fast (vertical speed above `APEX_SPEED`), then `worker_apex.md` and `worker_fall.md` take over: the body stays stretched while both arms flail up and down.

1. `animate_character` on character `dd37b6de-3768-4d5e-84f8-584c547b1ff7`, mode pixminimax, east, 4 frames, keep first frame, start = the launch key pose (frame 3 of `worker_launch.png`, padded to 64x64 at x + 8). Animation group `8bb8459c-b7e4-48c1-9be8-f16f9982ff9b` ("fly up"), job `76df47bd-204a-43f7-a148-f32705381251`. Frames cropped back to 48x64 at (8, 14).
2. Sheet order: generated frames 2, 3 (moved down 1 px so the hat stays inside the canvas) and 4, then the launch key pose, so the loop returns to the stretch.
3. Checked: Endesga 32 only, alpha 0 or 255.

Prompt: "flying upward on a jetpack in a panic: body stays stretched tall and straight, legs dangling straight down, both arms flailing wildly, flapping up and out to the sides and back down, a looping cycle that ends back in the start pose. The jetpack stays on his back unchanged, the body does not move up or down in the frame"

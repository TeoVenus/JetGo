# worker_land.png

Three land frames, 48x64 each, left to right (144x64 sheet), facing right, boots on the bottom row at x 17-32 like `worker_idle.png`. After touching down from a flight (not after a skid stops or a restart) the game plays them once at 8 FPS (125 ms each), then the idle frame: a squash with the arms forward, a deeper squash with the arms tucked in, then rising back up.

1. `animate_character` on character `dd37b6de-3768-4d5e-84f8-584c547b1ff7`, mode pixminimax, east, 8 frames, keep first frame, Endesga 32 subset palette, start = frame 0 of `worker_fall.png`, end = `worker_idle.png` (both padded to 64x64 at x + 8). Animation group `8ecbe128-9aec-4a07-9356-c62a715b3233` ("land side"), job `0ef6f6ac-5f40-42c4-a277-e1f8dd80ed6c`. Output canvas 64x96, the start frame sits at y + 16.
2. Used frames 4 (squash), 5 (squash, arms tucked in) and 7 (rising), cropped to 48x64 at (8, 16). Checked: Endesga 32 only, alpha 0 or 255.

Prompt: "side view in profile facing right the whole time, never turning toward the viewer: landing hard after a fall, the boots slam onto the floor and stay on that spot, the knees bend forward into a deep squat and the body squashes down short, arms swing down in front, then he springs back up a little taller than normal and settles standing still with arms at his sides. The jetpack stays on his back, behind him on the left side of the body, unchanged"

A first try without the profile wording (group `6ad2da45-30d7-4e7f-8b44-94325d524a97`) turned him toward the camera during the squash.

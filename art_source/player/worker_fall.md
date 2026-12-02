# worker_fall.png

Four fall frames, 48x64 each, left to right (192x64 sheet), facing right: arms waving above the head, the hard hat bobbing off the head. The game loops them at 120 ms each while falling (vertical speed above `APEX_SPEED`).

1. Start pose: frame 5 of the "apex and fall" animation (`worker_apex.md`), cropped to 64x64 at (0, 15).
2. `animate_character` on character `dd37b6de-3768-4d5e-84f8-584c547b1ff7`, mode pixminimax, east, 4 frames, keep first frame, Endesga 32 subset palette, start = that pose. Animation group `c9299471-e759-4844-a900-b70772a41487` ("fall"), job `9995e27e-0025-4c03-8d39-3c4b8fbd3e7c`. Output canvas 64x92, the start frame sits at y + 14.
3. Used frames 0-3 (frame 4 is back at the start pose), cropped to 48x64 at (8, 14). Checked: Endesga 32 only, alpha 0 or 255.

Prompt: "falling in a panic, a looping cycle: both arms raised above the head waving frantically, hands spreading apart and coming back together, the yellow hard hat bobbing up a few pixels off the head and back down, legs kicking a little. The body does not move up or down in the frame, the jetpack stays on his back unchanged, ends back in the start pose"

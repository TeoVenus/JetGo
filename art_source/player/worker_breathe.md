# worker_breathe.png

The two breathing frames of the idle loop, 48x64 each, left to right (96x64 sheet): frames 1 and 2 of the clip below, a 1 px and a 2 px rise. The game loops `worker_idle.png` (3 beats), frame 1, frame 2 (2 beats), frame 1 at 4 FPS, 1.75 s a breath (`idle` in `worker_frames.tres`): a calm, casual breath. The jetpack and the boots stay still. Frames 3-6 of the clip (a 3 px rise with the arms lifting) looked like a last gasp and are not used.

1. `animate_character` on character `dd37b6de-3768-4d5e-84f8-584c547b1ff7`, mode v3, east, 8 frames, keep first frame, Endesga 32 subset palette (as in `worker_idle.md`), start and end frame = `worker_idle.png` padded to 64x64 at x + 8, so the clip loops. Animation group `80382342-e4da-4d57-b328-7694340bbaaf` ("idle breathing v3"), job `0e0e2c70-ebd6-4d92-a403-d5448cf78887`. Output canvas 64x92, the start frame sits at y + 14; frames cropped to 48x64 at (8, 14). Frame 8 equals the start.
2. The generated frames move the jetpack and redraw the boots, so in each frame columns 0-14 (the tank) and rows 58-63 (the boots) are copied back from `worker_idle.png`, except the frame's own glove (its cream pixels low on the back side) with a 1 px rim, which stays on top of the tank. Checked: Endesga 32 only, alpha 0 or 255, boots on the bottom row.

Prompt: "side view in profile facing right the whole time, never turning toward the viewer: standing still and breathing in and out, one slow breath. The chest swells and the shoulders and head rise slightly on the inhale, then sink back on the exhale, the arms hang relaxed and sway a little with the breath. The jetpack tank stays completely still, the boots stay planted on the same spot. Ends back in the start pose"

A pixminimax breathing loop (group `cf77d5bb-f8eb-4591-962a-c404eb75cdee`) redrew every pixel each frame and shimmered; not used.

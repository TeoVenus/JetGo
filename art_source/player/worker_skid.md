# worker_skid.png

Two skid frames, 48x64 each, left to right (96x64 sheet), facing right: leaning far back, boots shoved forward and dragging on the floor, arms out for balance. The game loops them at 10 FPS while the worker skids after a burst aimed level or into the ground (`skid` in `worker_frames.tres`), facing the way he slides. A skid is short (at most about 0.15 s with the current tuning), so usually both frames show once.

1. `animate_character` on character `dd37b6de-3768-4d5e-84f8-584c547b1ff7`, mode pixminimax, east, 4 frames, keep first frame, Endesga 32 subset palette (as in `worker_idle.md`), start = `worker_idle.png` padded to 64x64 at x + 8. Animation group `7690e3c4-8142-4bd3-8ea4-2952d7375878` ("skid"), job `82961fa5-5a2b-4396-9445-39efd10aad81`. Output canvas 68x96, the start frame sits at (2, 16).
2. Used frames 2 and 3, cropped to 48x64 at (10, 17), so the boot soles are on the bottom row (frame 1 is a half-lean in-between; frame 4 repeats frame 2). Checked: Endesga 32 only, alpha 0 or 255.

Prompt: "side view in profile facing right the whole time, never turning toward the viewer: skidding to a stop on a metal floor, shoved forward to the right. He leans his whole body far back to the left, both yellow boots pushed out in front of him and dragging flat on the floor, knees slightly bent, arms flung back behind him for balance, a startled look. Hold that leaning skid pose with the arms flapping a little. The boots stay on the floor, the jetpack stays on his back on the left side of the body, unchanged"

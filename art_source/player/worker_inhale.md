# worker_inhale.png

The breathing frame of the idle loop, 48x64, made by hand from `worker_idle.png` (no PixelLab call): every row above row 44 moved up 1 px and row 44 (plain suit) doubled, so the head, hat, chest and jetpack rise while the arms, belt, legs and boots stay put. The game loops `worker_idle.png` (held 1.5 beats) and this frame (1 beat) at 2 FPS, 1.25 s a breath (`idle` in `worker_frames.tres`).

Redo it with Python and Pillow: for y in 0..43, row y = idle row y + 1.

A PixelLab breathing loop (`animate_character`, pixminimax, group `cf77d5bb-f8eb-4591-962a-c404eb75cdee`, job `5d27de28-0b2e-4081-938a-fa2210d13fa3`) was not used: it redrew every frame, 400-500 changed pixels including the boots and the jetpack details, so the loop would shimmer instead of breathe.

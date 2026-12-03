# worker_crouch.png

Four crouch frames, 48x64 each, left to right (192x64 sheet), facing right, feet on the bottom row like `worker_idle.png`. The game shows them while charging, deeper as the power builds; the deepest while waiting out the release debounce.

1. `animate_character` on the PixelLab character `dd37b6de-3768-4d5e-84f8-584c547b1ff7`, mode pixminimax, direction east, 4 frames, start frame = `worker_idle.png` padded to 64x64 (x + 8). Animation group `0bb9d4ce-8909-4bcd-b8c5-53d44c249a6e` ("crouch (pixminimax)"). Frame 0 is the idle sprite; frames 1-4 drop the body 3, 6, 8 and 10 px with the boots in place.
   Prompt: "crouching down: each frame lower than the one before, knees bending more and more, hips sinking toward the heels, back leaning forward, arms swinging back; the last frame is a deep squat. Boots stay planted on the same spot, never leaves the ground, no jump, no standing back up"
2. Frames cropped back to 48x64 at (8, 14), the idle sprite's place in the 64x92 animation canvas.
3. Frames 3 and 4 had a muddy jetpack: redrawn with `edit_image_pro_flash` (method reference, the idle sprite as reference, palette correction), jobs `28c8e2bf-94eb-47ef-899b-75de91f3f301` and `da761d21-0f34-4d25-9df1-f3057e1ae0af`. One off-palette color (`c4ccd8`) snapped to `c0cbdc`.
4. The jetpack lamp in the deepest frame is at x 13-14, y 32-33 (`SPRITE_LAMP` in `player.gd`).
5. The redraw left frame 4 with grey gloves and the back hand behind the jetpack tank. Fixed by hand: frame 3's back hand (x 10-16, y 45-53) copied 2 px lower (frame 4 crouches 2 px deeper), so it sits in front of the tank again, and the front glove (x 33-36, y 48-51) recolored to the glove colors (`c0cbdc` to `ead4aa`, `8b9bb4` to its shadow `3e2731`).
6. The back sleeve in frames 3 and 4 was not closed off like in frames 1 and 2. Fixed by hand with a few `181425` outline pixels that run the elbow line from the harness strap down to the glove, and a cuff over the glove shaded `8b9bb4`.
7. The redraw still gave frames 3 and 4 two tanks side by side, so they no longer matched frames 1-2. Replaced by hand: everything behind the body in frame 1 (jetpack, back arm and glove, left of the harness strap and the hood) copied into frames 3 and 4, 2 and 4 px lower, over their own jetpack, arm and glove. Steps 5 and 6 no longer show in the sheet.

A first try with mode v3 (group `36c7e77b-1e5c-49aa-b16f-f337e7638dd1`, "crouch") stood back up instead of holding the crouch; not used.

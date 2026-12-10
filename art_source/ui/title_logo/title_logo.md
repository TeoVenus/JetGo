# Title logo

"JETGO" over the title menu (`docs/ART.md`, UI: Title logo). Draft, not yet in the game.

Picked: `logo_v3.png` (344x192, the lettering and its exhaust trail inside 2,44 to 332,150), composed with the worker in `logo_worker_c.png` (330x130).

## Tries

1. `logo_v1.png`: `create_image_pro`, 320x96, 10 generations, job `63235a78-0fc4-42bb-9ff7-54ec04c36f52`. Good riveted steel, but it ignored the block-out's layout: the letters overflow the canvas and are cut off. Not used.
2. `logo_v2_raw.png` / `logo_v2.png`: `inpaint_image_pro_flash` inside our exact letters (`prefill.png`, `mask.png`, 256x96, Pro Flash inpaint tops out at 256), 9 generations, job `39994141-8ca6-44d7-8364-db946bf6dd27`. Kept the shapes but blotchy detail and off-palette pixels. Not used.
3. **`logo_v3.png`**: `create_image_pro`, 344x192, 10 generations, job `d8aff7e4-bc6d-4f29-8ce7-f63754015de4` (asset `0e01a628-8373-54ea-be47-6388e723135e`). Reference image `blockout_wide.png` (our letters, m6x11 "JETGO" scaled 6x with a 2 px `181425` outline, centered with a wide margin), usage "letter shapes and layout of JETGO, with the wide empty margin around it; layout only, redraw the letters as riveted steel". Style image `../title_menu/panel_v1.png` (outline, detail, shading). Palette `181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc ffffff 3e2731 733e39 b86f50 f77622 feae34 fee761`.

Prompt (3): "Title logo for a 16-bit side-view pixel-art platformer about a reactor worker escaping a collapsing 1980s nuclear factory with a faulty jetpack. The word "JETGO" in big chunky blocky 80s arcade capital letters, the letter shapes of the reference block-out, the whole word fully visible and centered with a wide empty transparent margin on every side: nothing touches the canvas edges. The letters are thick riveted industrial steel plates, lit from the top left: a pale chrome highlight band along the top of each letter, mid steel body, darker steel at the bottom, a 2 px dark purple-black outline around every letter and a pale steel rim just inside it. A yellow and black diagonal hazard stripe band across the lower third of every letter, like factory safety paint. A few rivets, dents, scuffs and small rust spots. A short streak of grey jetpack exhaust smoke and a few orange sparks trail in from the left toward the J. Chunky, grimy, warm, 80s industrial, readable, comic. Crisp hard pixel edges, flat shading with 2-3 tones, no anti-aliasing, no dithering, no glow, transparent background, no other text."

Checked (3): Endesga 32 only, alpha 0 or 255, no enclosed holes but the O's counter (and one stray pixel at 31,89 to fill).

## The worker

Not part of the image: in the game the logo's worker is the real `worker_fly` animation with the `thrust_flame` sprite, so his flame flickers. `logo_worker_c.png` is the still for judging: fly frame 0 at (10, 20) of the 344x192 canvas, the big flame frame 0 at the fly animation's flame spot (+6, +37), left of the J over the exhaust trail. In front of the letters his white suit melted into the steel.

In `../title_menu/mockup_v2.png` (a light dim) the letters' darker steel (`3a4466`) melted into the back wall; in the game the title dims the screen 60 % toward `181425` (`ui/title/title_screen.gd`, DIM) and the letters read at 1x. The stray pixel is filled in `game/ui/title/sprites/title_logo.png` (the letters cropped to 330x106).

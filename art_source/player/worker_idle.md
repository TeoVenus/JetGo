# worker_idle.png

The worker, 48x64, side view facing right, made with PixelLab from the outfit reference `art_source/reference/worker/worker_outfit_photo.png` (white hazmat suit, yellow hard hat, black full-face respirator, yellow boots).

1. `create_image_pro`, 48x64, 16 candidates, job `4e154f06-6c76-4272-943f-6e9165c63b39` (asset `d1496375-5374-5384-84c2-e3b1b070ebcf`). Picked candidate 0. Palette (Endesga 32 subset): `181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc ffffff fee761 feae34 f77622 ead4aa e4a672 e8b796 c28569 2ce8f5 3e2731 733e39`.
2. `edit_image_pro_flash` on candidate 0 to make the jetpack readable (mid steel tank, yellow hazard band, dial, lamp, nozzle), job `41d74016-b5aa-4a6b-b3a5-c9c8da6c1853` (image `825b57df-5a2d-56c2-b346-cea1a0bdbd32`), with palette correction.
3. Off-palette near colors snapped to Endesga 32 (`1a1729`->`181425`, `515f7f`->`5a6988`, `eacba4`->`ead4aa`, `f7ab46`->`feae34`, `472b33`->`3e2731`).
4. Moved on the canvas without changing pixels: down 8 px, left 1 px, so the feet are on the bottom row centered on x 24 (they span x 17-32). The jetpack lamp is at x 11-12, y 27-28 (`SPRITE_LAMP` in `player.gd`).

PixelLab character for animations: `dd37b6de-3768-4d5e-84f8-584c547b1ff7` ("Reactor worker", side view, east and west). Its own east/west rotations are redrawn and not used; animations start from this sprite (`animate_character` with `custom_start_frame_url`, direction east).

Prompt (step 1):

> Single game character sprite, side view facing right, full body, standing idle, feet planted at the bottom center. A short, stocky reactor worker in a baggy white hazmat coverall suit with the hood up, a yellow hard hat, a black full-face respirator mask with round filter cartridges and a clear visor, cream rubber gloves, yellow rubber boots. On his back a dented dark steel jetpack: a tank with straps, one exhaust nozzle pointing down, a small pressure dial and a small dark warning lamp on top. Chunky, readable 16-bit platformer sprite, comic and lovable, 1 px dark purple-black outline, light from the top left, flat shading with 2-3 tones per material, no dithering, no anti-aliasing, transparent background, no text.

# Catwalk platform (Reactor Core)

A steel access bridge seen from the side, lit from the top left like the wall behind it: a pale deck edge on top, flat riveted steel plates between bolted posts (27-28 px apart), the bottom rail the darkest part, no glow. Built into the 9-slice `game/platform/platform_catwalk.png` by `platform_catwalk.py` from `platform_catwalk_relit.png` (a 55 px repeating middle, one plain panel row repeated to make it 32 px tall).

## Relit version (in the game)

The first bridge below was drawn on the former reactor pool background: lit from below with a cyan underglow and grimy vertical stripes, so it did not sit on the plain wall. Its glow was recolored to steel (cyan `2ce8f5` `0099db` to `3a4466`, `124e89` to `262b44`), then the drawing was redrawn by an edit:

- Tool: `edit_image_pro_flash`, 128x32, text method, `use_color_palette_correction`, 6 generations. Source: `platform_catwalk_pixellab.png` with the glow recolored. Kept as `platform_catwalk_relit.png`.
- Job / image id: `3c9261c6-df4e-4424-8fab-c8a606ed7666` (image `ad9d7baa-b882-5649-9e2d-63726999d462`).
- The color correction held it to the source's colors, but three came back a shade off Endesga 32 (`242840` `afbccf` `7c453c`); `platform_catwalk.py` snaps them to `262b44` `c0cbdc` `733e39`.
- Prompt:

> Redraw this side-view steel access bridge (catwalk) platform so it sits on a dark riveted steel wall lit from the top left. Keep its design: the pale steel deck edge along the very top as the brightest part, the heavy top and bottom rails, the thick bolted vertical posts at the same places, the plain end plates. Make the bridge fill the whole canvas height: deck edge on the top row, bottom rail on the bottom row, and the plates between the posts taller. Relight it from the top left: upper edges and left sides of rails, posts and plates lighter, bottom edges and right sides darker, the bottom rail the darkest part. Plates as flat riveted steel panels with a row of small rivets near their edges, not vertical stripes. Rust only as a few short streaks under some bolts. No glow, no colored light, no markings, flat 2-3 tone shading, no outline, solid with no holes, transparent around it.

It kept the bridge 22 px tall, so the script still repeats a panel row. The edit lost nearly all rust, so `platform_catwalk.py` draws a few short drips by hand under the top rail (`DRIPS`).

A fresh `create_image_pro` try (job `e71defae-3d48-42a7-9474-9c70ba5a639f`, 128x32, palette, the wall tile as style image, the old bridge as a structure reference, 10 generations) was dropped: no deck edge, see-through gaps between posts and plates, posts 36 px apart.

## First version (reactor pool background)

Reference: `art_source/reference/platforms/access_bridge_crop.png`, the stair bridge cut from the user's reactor pool photo. Style image: the former level 1 background, `art_source/backgrounds/reactor_core_01.png`.

- Tool: `create_image_pro`, 128x32, transparent, 10 generations, 4 candidates; candidate 2 kept as `platform_catwalk_pixellab.png`.
- Job / image id: `b3c3b85d-b1e0-408e-a17b-70b8254854c1` (asset `5e12f586-1447-5df1-ae64-26df77b6e63b`).
- Style image: the level 1 background, `style_copy` outline, detail, shading.
- Palette: `c0cbdc 8b9bb4 5a6988 3a4466 262b44 181425 b86f50 733e39 3e2731 124e89 0099db 2ce8f5 feae34` (platform, rust and reactor glow roles, yellow for the stencil).
- Reference image usage: "the access bridge's structure: heavy flat steel bars joined by bolted posts. Redraw as a straight horizontal bridge seen from the side".
- Prompt:

> 16-bit pixel art side-view game platform, 128x32: one straight horizontal old steel access bridge (catwalk) inside a nuclear reactor shaft, seen exactly from the side, filling the whole canvas edge to edge as a solid rectangle. Top 2-3 px: the walking deck edge in pale steel, the brightest part of the sprite, slightly worn and chipped. Below it the bridge's side beam: two heavy flat steel rails joined by thick bolted vertical posts every 32 px, dark blue-grey steel plate between them, uneven rivets. Grimy and old like the background: rust bleeding down from the bolts in irregular streaks, dented plates, worn paint. Lit from below by the cyan-blue glow of the reactor pool: a thin cyan rim light along the underside and the lower edges of the rails and posts, the top half in cooler darker steel. Each end has a bolted end plate with only a small worn, scratched yellow stencil mark. Flat shading with 2-3 tones per material, no outline, transparent background, no railing above the deck, no characters, no text.

## Earliest version (clean bridge)

A clean bridge (job `77ed0bea-0a2a-40bf-8ad8-30a69a26df12`, the background as a plain reference, not a style image). Too clean and evenly lit: it looked pasted on the background.

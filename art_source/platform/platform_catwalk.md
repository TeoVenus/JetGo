# Catwalk platform (Reactor Core)

A grimy steel access bridge seen from the side, drawn in the background's style: a pale deck edge on top, a beam of rusty steel plates between heavy bolted posts (about 32 px apart), rust drips, a small worn stencil on each end plate, and a thin cyan line along the underside where the reactor glow below catches it. Built into the 9-slice `game/platform/platform_catwalk.png` by `platform_catwalk.py` (a 64 px repeating middle, one plain panel row repeated to make it 32 px tall).

Reference: `art_source/reference/platforms/access_bridge_crop.png`, the stair bridge cut from the user's reactor pool photo. Style image: the former level 1 background, `art_source/backgrounds/reactor_core_01.png`.

- Tool: `create_image_pro`, 128x32, transparent, 10 generations, 4 candidates; candidate 2 kept as `platform_catwalk_pixellab.png`.
- Job / image id: `b3c3b85d-b1e0-408e-a17b-70b8254854c1` (asset `5e12f586-1447-5df1-ae64-26df77b6e63b`).
- Style image: the level 1 background, `style_copy` outline, detail, shading.
- Palette: `c0cbdc 8b9bb4 5a6988 3a4466 262b44 181425 b86f50 733e39 3e2731 124e89 0099db 2ce8f5 feae34` (platform, rust and reactor glow roles, yellow for the stencil).
- Reference image usage: "the access bridge's structure: heavy flat steel bars joined by bolted posts. Redraw as a straight horizontal bridge seen from the side".
- Prompt:

> 16-bit pixel art side-view game platform, 128x32: one straight horizontal old steel access bridge (catwalk) inside a nuclear reactor shaft, seen exactly from the side, filling the whole canvas edge to edge as a solid rectangle. Top 2-3 px: the walking deck edge in pale steel, the brightest part of the sprite, slightly worn and chipped. Below it the bridge's side beam: two heavy flat steel rails joined by thick bolted vertical posts every 32 px, dark blue-grey steel plate between them, uneven rivets. Grimy and old like the background: rust bleeding down from the bolts in irregular streaks, dented plates, worn paint. Lit from below by the cyan-blue glow of the reactor pool: a thin cyan rim light along the underside and the lower edges of the rails and posts, the top half in cooler darker steel. Each end has a bolted end plate with only a small worn, scratched yellow stencil mark. Flat shading with 2-3 tones per material, no outline, transparent background, no railing above the deck, no characters, no text.

## Earlier version

A clean bridge (job `77ed0bea-0a2a-40bf-8ad8-30a69a26df12`, the background as a plain reference, not a style image). Too clean and evenly lit: it looked pasted on the background.

# Catwalk platform (Reactor Core)

A steel access bridge seen from the side: bright deck edge on top, a side beam of two flat rails joined by bolted posts, yellow-painted end plates. Built into the 48x48 9-slice `game/platform/platform_catwalk.png` by `platform_catwalk.py` (one post per 16 px middle piece, panel rows repeated to make it 32 px tall).

Reference: `art_source/reference/platforms/access_bridge_crop.png`, the stair bridge cut from the user's reactor pool photo.

- Tool: `create_image_pro`, 128x32, transparent, 10 generations, 4 candidates; candidate 0 kept as `platform_catwalk_pixellab.png`.
- Job / image id: `77ed0bea-0a2a-40bf-8ad8-30a69a26df12` (asset `318e2f5e-76f9-531f-8a2f-251f3ec96cb7`).
- Palette: `c0cbdc 8b9bb4 5a6988 3a4466 262b44 b86f50 733e39 feae34 f77622` (platform roles plus the yellow end-cap paint).
- Reference images: the bridge crop ("the access bridge's structure: flat steel bars joined by bolted posts and bolt heads. Redraw as a straight horizontal bridge seen from the side") and the level 1 background ("match its grimy 80s reactor steel look, but the platform must be clearly brighter than it").
- Prompt:

> 16-bit pixel art side-view game platform, 128x32: one straight horizontal steel access bridge (catwalk) seen exactly from the side, filling the whole canvas edge to edge as a solid rectangle. Top 3 px: the flat walking deck, a bright pale steel edge along the whole top, the brightest part of the sprite. Below it the bridge's side beam: two long horizontal flat steel bars (a top rail and a bottom rail) joined by short vertical bolted posts evenly every 16 px, with dark steel plate filling between them (solid, no holes), round bolt heads at every joint. A thin darker shadow band along the bottom edge. Each end of the bridge has a chunky bolted end plate with a small strip of worn yellow safety paint. Grimy, chunky, 80s industrial, a few small rust streaks, flat shading with 2-3 tones, light from the top left, no outline, transparent background, no railing above the deck, no characters, no text.

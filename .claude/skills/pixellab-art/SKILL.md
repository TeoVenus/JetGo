---
name: pixellab-art
description: How this project makes art with the PixelLab MCP tools (mcp__pixellab__*). Load it before the first PixelLab call of a session, for any sprite, animation, tile, prop, effect or UI image, and also before free calls such as pixelart_workbench or search_help.
---

# Making JetGo art with PixelLab

PixelLab generates and edits pixel art. It does not know this project: these are the project's rules for using it. The art rules themselves live in `docs/ART.md` (hard rules, color roles, sizes, animation lists); read its section for the asset before generating it.

## Before a paid call

- **Know the tool.** Tool options, sizes and prices change. Get the current reference with `search_help(tool="<name>")` (free), not from memory. For "which tool or workflow fits", ask `search_help(question=...)`, naming Godot 4 and a side-view platformer. Full docs: https://api.pixellab.ai/mcp/docs (large; read only the part you need).
- **Check the balance** with `get_balance`. The account is on a trial with a small number of generations. Say what a call costs before making it, and ask the user first for anything over 5 generations or any batch of calls.
- **One asset at a time, style test first.** Follow `docs/ART.md` section 9: a style test (one approved character or object and one platform) before anything else in a new style. Show the user each result before building on it.
- Never call delete tools without the user asking. They are immediate.

## What every request must carry

- **Side view.** `view="side"` (or the tool's side-scroller option). The worker faces right; the game mirrors him.
- **Exact size from `docs/ART.md`**, e.g. the worker on a 48x64 canvas, debris 16x16, 9-slice platforms 48x48. Pick the size at generation. Never scale pixel art afterwards; if a tool cannot produce the size, ask the user.
- **The Endesga 32 palette** as hex, on every tool that accepts a palette (some need `mode="pro"`; `search_help` says which):
  `181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc ffffff 3e2731 733e39 be4a2f d77643 e4a672 ead4aa b86f50 a22633 e43b44 ff0044 f77622 feae34 fee761 63c74d 3e8948 265c42 193c3e 124e89 0099db 2ce8f5 68386c b55088 f6757a e8b796 c28569`.
  Pass only the colors of the asset's role from the color roles table in `docs/ART.md` when the tool allows it: no red outside hazards, no green outside the exit.
- **Style words from `docs/ART.md`:** 1 px `181425` outline (worker, debris, foreground objects; none on platforms and backgrounds), light from the top left, flat shading with 2-3 tones, no dithering on sprites, transparent background. Add the tone words (chunky, grimy, warm, 80s industrial) and the character description from `docs/ART.md`.
- **Consistency:** once an asset is approved, use it as the style reference (style image or `style_character_id`) for later ones.

## Before anything goes into the game

Generated art is a draft until it passes every check, done with `pixelart_workbench` (free):

1. **Palette:** `extract-palette <id>`; every color must be in the list above. Fix off-palette pixels with `edit ... map_colors` or `reduce_colors` with the palette, then check again.
2. **Grid and cleanliness:** `lint <id>` and `score <id>`; fix strays with `repair` or exact `edit` changes. No soft edges, no mixed pixel sizes.
3. **Alpha:** only fully transparent or fully opaque pixels.
4. **Size and pivot:** the exact canvas from `docs/ART.md`; for the worker, feet on the bottom row at the horizontal center, the same pixel in every frame.
5. **Look at it** with `inspect <id> --scale 8`, and judge it against the questions in `docs/ART.md` section 9, step 2 (readable at 1x, pops on `181425`).

## Saving into the project

- Download the final PNG from the result's no-auth URL (`curl -o`) straight into the feature's folder in `game/`, named in `snake_case` (e.g. `game/player/sprites/worker_idle.png`). Sheets: one per animation, frames left to right, with the frame size noted in `docs/ART.md`. Add a character's animation to its SpriteFrames (e.g. `game/player/sprites/worker_frames.tres`: frames as AtlasTexture regions, speed in FPS, loop), so it can be seen and tuned in the editor's SpriteFrames panel.
- Keep the source: save the PixelLab id(s) and the prompt used in `art_source/<feature>/<asset>.md`, so the asset can be regenerated or edited later.
- After adding files, run a filesystem scan in Godot (MCP `filesystem_manage`) and check the import uses nearest filtering. Scan before any script `preload`s the new file: a preload written first leaves a stale "no resource loaders" error in VS Code until the script is edited again. Put it in the game and take a screenshot at 1x and 4x before calling it done.
- Update the asset's row in `docs/ART.md` (status, file, source).

## When something worked or failed

If a PixelLab gotcha cost time, add one line here, so the next session does not hit it again.
- Big pose changes (apex, fall) with `edit_image_pro_flash` on the idle sprite lose the character (extra heads, missing head). Make new poses with `animate_character` mode pixminimax from one of our own frames (`custom_start_frame_url`, 1 generation) and pick frames from the clip.
- `animate_character` can turn a side-view character toward the camera in mid-clip (it did on a landing squash). Start the prompt with "side view in profile facing right the whole time, never turning toward the viewer".
- `create_sidescroller_tileset` has no palette (pro takes only a style image). It returns a 16-tile corner (dual-grid) set: "lower" corners are solid, each tile sits half a tile off the cell grid. The plain `/image` download is empty; use `spritesheet_url` from `/metadata` (4x4 sheet, bounding boxes per tile) or `?layout=godot`. Its blocks leave the bottom 4 px transparent, and pro with a level screenshot as style came back in ~100 off-palette navy colors with a motif repeating every 16 px (job `cb226585`, not used).
- `edit_image_pro_flash` with `use_color_palette_correction` can still return colors a shade off the source palette (catwalk relight: `242840` for `262b44`); snap them before use. Relighting an existing asset with it (6 generations) kept the design where a fresh `create_image_pro` lost it.
- `create_tiles_pro` with `tile_feature="tileset"` at 64 px charged 15 generations, not 10. As a straight-on wall its all-wall tile came out much plainer than the edge tiles and one value step darker (job `7cbf147b`, not used).
- Map Workshop sidescroller maps only have four preset backgrounds (no custom ones) and `inpaint_map` refuses them, so backgrounds are made with `create_tiles_pro` or image tools, not there.
- Subtle loops (idle breathing): `animate_character` mode v3 with our frame as both `custom_start_frame_url` and `end_frame_url` loops cleanly (pixminimax shimmered). It still moves and redraws parts that should stay still, so copy those back from the source frame in every frame (see `art_source/player/worker_breathe.md`).
- `vfx_workbench` with an animated `--sprite` wraps parts like `on_fire` around the union of all its frames, not each frame: a clip whose pose changes a lot (standing to lying) gets a fixed arch of fire. Render such a clip in pieces of similar poses (see `art_source/player/worker_zap.md`).
- A narrow strip that must match existing art (the 16 px screen walls): `inpaint_image_pro_flash` into the edge of the real background tile, with a context image of tiles plus a pasted platform and worker, came back at the right scale and values (6 generations); generating at 16x32 from scratch gave ladders and doors. Redraw noisy 1 px detail in code from the pick.
- Tier 1 runs at most 8 jobs at once; a 9th call is refused (not queued). Wait with `wait_for_jobs`, then send it. Inpainted furniture (filing cabinet, water cooler) came back as bright as a platform despite "dark, low contrast": check every feature's colours and snap them (`art_source/backgrounds/control_room/snap_features.py`).
- `correct_pixelart` (0.1 generations) on our clean palette art (worker frames, 2026-12-10): no shape changes and at most 19 pixels redrawn, but it shifted almost every pixel a shade, about 900 off-palette colors per frame. Use it only on blurry or upscaled generations, and snap to the palette after.
- Props that must match a scene and come out as clean sprites: `inpaint_image_pro_flash` on a crop of the real screen with the masked area made transparent, the full screen as `context_image`, `no_background` and output "Modify current layer, only changes" (5-9 generations). `remove_complex_background` keeps only one subject (canopy, crate and forklift asked at once came back as the forklift alone): use it for one object, `remove_simple_background` for a group. To redraw an object from an earlier inpaint, pass that picture as the context. Sides must be multiples of 4. Cutting objects out of an opaque inpaint by its difference from the source fails (the sky is redrawn too, and warm props match the skyline). See `art_source/ending/dock.md`.
- Props at the worker's scale: `create_1_direction_object` with a 32 px style crop of the real platform and wall gives 64 candidates for 10 generations (a 64 px crop: 16, and too big for the 48 px worker). Candidates copy the crop's floor strip, a wall line or stripes beside the object: cut them in a script (`art_source/props/build_props.py`). Inpainting props into the real ending seam copied the fence instead (18 generations, not used).

# Title menu

The title menu panel over the live first screen (`docs/GDD.md`, UI). In the game (`game/ui/menu/`), not yet approved.

## panel_v1.png (224x192)

PixelLab `create_ui_asset`, 10 generations, asset `d668bf50-68c8-4b26-a6dc-60c41a45081f` (template, not split yet).

- Palette: `181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc ffffff 3e2731 733e39 b86f50 feae34 fee761` (Endesga 32, UI subset).
- Style image: `game/ui/thrust_gauge/sprites/thrust_gauge.png`.
- Pieces (on the 512x439 editor grid): the panel `0,0 512x439 r12`; three unlabeled button windows `110,{70,180,290} 360x80 r4`; three lamps, circles at `62,{110,220,330} r18`.
- Prompt: "Title menu panel for a 16-bit side-view pixel-art platformer set in a collapsing 1980s nuclear factory: a battered industrial control-room panel seen straight on, chunky riveted steel housing with a screw in each corner, a few scuffs, lit from the top left (pale top and left edges, darker bottom and right edges), 1 px dark purple-black outline around the outside. Inside it, three stacked empty rectangular push-button slots, each a recessed flat black glass window in a thin steel bezel, completely empty (the game writes the words), and left of each button a small round indicator lamp, unlit dark. Chunky, grimy, warm, 80s industrial, readable. Crisp hard pixel edges, flat shading with 2-3 tones, no anti-aliasing, no dithering, no glow, no text anywhere, transparent background outside the panel."

Checked: Endesga 32 only (`181425 262b44 3a4466 3e2731 5a6988 8b9bb4 c0cbdc`, one `ffffff`), alpha 0 or 255. Button windows' black glass at rows 42-67, 82-107, 122-147.

`mockup_v2.png`: the panel and the logo over a game screenshot (`style_screenshot.png`, Loading Bay screen 5) dimmed, the words in m6x11 16 px, the selected button's lamp and text lit `fee761`.

## In the game

`build_panel.py` cuts the panel into `game/ui/menu/sprites/`: `menu_panel_top.png` (175x21), `menu_panel_row.png` (175x40, the first button row: lamp, bezel, glass) and `menu_panel_bottom.png` (175x19), and makes `menu_lamp_lit.png` (7x7, the lamp in `fee761` with a `ffffff` glint). `game/ui/menu/menu_panel.gd` stacks them, one row per button, and draws the words. Rerun the script after changing the panel; its measures are shared with `menu_panel.gd`.

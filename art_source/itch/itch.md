# itch.io page art

The art for the game's itch.io page, built by `build_itch.py` (run it from the repository root) into `out/`, ready to upload. Its docstring lists each file and its size.

## The captures

Every picture is the game's own pixels: frames from the running game in `captures/`, the title logo and the ending's sky.

- `reactor_core_flight.png` (the cover and the first screenshot): the first screen with the HUD and the controls hint hidden, the worker launched at the cursor (470, 60) after a 0.6 s charge, the 8th frame saved (every second physics frame) after the release.
- `launch/g_000..069.png` (the GIF): the first screen, the HUD and hint hidden, after the section's name card had gone. 10 frames standing, the charge (the solver's shot from the start, `level_solver.gd -- 1.1`: 36 degrees, held 41 frames), the flight onto Step1 and the landing. Every second physics frame, so 30 a second.
- `cooling_ventilation.png`, `control_room.png`, `loading_bay.png`: section shots (`tools/section_shots`) of 2.3 (the ledge), 3.3 (the high rail) and 4.5 (the left loose platform).

The game frames were saved from the running game (`get_viewport().get_texture().get_image().save_png(...)` through the Godot AI game eval) with the game's `save_path` pointed at a scratch file first, so the captures never touched the saved progress.

## The page

itch's theme editor, set to the game's palette:

| Setting | Value |
|---|---|
| Background color | `#181425` |
| Background image | `out/background.png`, top center, no repeat |
| Content column color | `#262b44` |
| Text | `#c0cbdc` |
| Links and buttons | `#feae34` (the hard hat's yellow) |
| Header (banner) | `out/banner.png` |

The game embeds at 1280x720 (the game's 640x360 doubled, so the browser never blurs it), with the fullscreen button on and "click to launch" (its sound starts only after the first input anyway). Cover: `out/cover.png`. Screenshots: `out/screenshot_1..4.png`; `out/launch.gif` goes in the description.

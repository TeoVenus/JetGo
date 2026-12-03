# JetJetGoGo

One-button 2D pixel-art platformer for the web: a reactor worker climbs out of a collapsing 80s factory with a faulty jetpack. Built solo with AI assistance in Godot. Design lives in `docs/GDD.md`.

## Game rules that shape code

- One gameplay input action, `jet` (left mouse button, Space; touch later): hold to charge, release to launch. The nozzle aims at the mouse cursor (whole degrees, clamped to the tuning's aim range, full circle by default) while standing or charging. Only a press made while standing, at least the tuning's settle time after landing or a restart, starts a charge; earlier presses (in flight included) are ignored until pressed again. No walking, no mid-air control, no restart key. The only other action is `pause` (Esc). Debug builds add `toggle_tuning_panel` (F1).
- Gameplay reads `jet` from input events in `_unhandled_input`, never from the global `Input` state, so clicks on UI or in the tuning panel window never charge the jetpack. Tests simulate it with `Input.parse_input_event` (an `InputEventAction`), not `Input.action_press`.
- Launch physics is deterministic: the same charge, multiplier and angle always give the same flight. Randomness is allowed only in presentation (e.g. which fail animation plays).
- Launch speed = power x level thrust multiplier x base thrust, at the aimed angle, where power follows the tuning's charge curve: slow through low and medium, rushing at the top (charge is linear in hold time; the meter shows power). A release only launches once it outlasts the tuning's debounce time (a re-press continues the charge), because worn mouse switches chatter. Holding past full fires at full within a grace window, then the jetpack explodes (a fail).
- The thrust multiplier is per-level data set on the level scene, never computed in player code. The gauge always shows the true multiplier.
- The player stops exactly where they land on a platform top: no sliding, no snapping. Bursts aimed level or downward: a hold up to the tuning's safe time is a skid (the ground takes the vertical part, the player slides with friction until it stops or runs off the edge); a longer hold is a slam fail.
- A fail plays its animation, then the level restarts automatically at its start platform. No lives, no game over. Only an attempt counter per level. A fall never drops into an earlier level.
- Hitting a platform's side or underside bounces the worker off and they fall (not a fail). Only the screen walls, the screen bottom and hazards kill.
- Levels are single 640x360 screens forming one continuous climb: each level after the first starts on the previous level's exit, and a clear scrolls the camera up while the worker keeps standing. The next level appears only on the clear; the screen's bottom edge is the fall line.
- Base resolution 640x360, viewport stretch with integer scaling, nearest-neighbor filtering, 16 px grid. Compatibility renderer (web export).
- Palette: only Endesga 32 colors (see `docs/GDD.md`). Fonts: m5x7 (text), m6x11 (headings). Gauge digits are a custom 7-segment sprite, not a font.
- Balance numbers (charge and its curve, debounce, aim range, flight, ground bursts) live in `game/shared/tuning/tuning.tres`, read through `Tuning.current()`, never hardcoded in scripts. Tuning variables have no script defaults so every value is saved in the file. The F1 panel builds a slider for each `@export_range`. Per-level values (the multiplier) stay on the level scenes.
- Web: audio starts only after the first player input (browser autoplay rules).
- Gore is cartoon slapstick (soot, skeleton flash, boots left behind), never realistic.

## Layout

- `game/` - the Godot project (`project.godot`). Godot only sees this folder.
- `game/addons/` - third-party plugins (the Godot AI MCP bridge, GdUnit4). Do not edit.
- `game/tools/` - command-line debug tools, never part of the game (exclude from exports).
- `game/tests/` - GdUnit4 test suites (`*_test.gd`), never part of the game (exclude from exports).
- `art_source/` - working files (.aseprite, .kra, .blend, .psd) and sound settings. Outside the Godot project so they are never imported or exported; export finished assets into the project.
- `docs/GDD.md` - game design document: what the game is. Source of truth for mechanics and style.
- `docs/ROADMAP.md` - feature checklist by milestone.
- `docs/ART.md` - visual asset list and status.
- `docs/ART_BRIEF.md` - art director's brief: color roles, sprite sizes, animation lists, how assets are made.
- `docs/AUDIO.md` - sound list and how sounds are made (settings in `art_source/audio/`, rendered with `npm run render`).

## Project structure (Godot's recommended organization)

Organize by feature, not by file type: keep assets close to the scenes that use them.

- Each game object or feature gets a folder holding its scene, script, sprites and sounds together, e.g. `player/player.tscn`, `player/player.gd`, `player/sprites/worker_idle.png`, `player/sounds/land_1.wav`. Images go in a `sprites/` subfolder and sounds in `sounds/` once a feature has more than a few; the scene and scripts stay at the top.
- Assets used by two or more features go in `shared/` (`shared/audio/`, `shared/fonts/`, `shared/shaders/`, `shared/themes/`).
- Global singletons (autoloads) go in `autoload/`. Levels in `levels/`, menus and HUD in `ui/`.
- Files and folders in `snake_case`; node names in `PascalCase`.
- Godot links resources by path: move or rename files from the Godot editor (or the MCP tools) so references update, never with raw file operations.

## Workflow

- Next task: `docs/ROADMAP.md`, the first open box in the requested track (Gameplay, Levels, Art, Audio, Writing, Release) of the current milestone.
- `main` is always playable. No work directly on `main`.
- One branch per playable step (usually one roadmap item; small related changes such as setup or docs ride along): `feature/<name>`, `fix/<name>` or `docs/<name>`, branched from up-to-date `main`.
- Commit often on the branch. Push and open a PR with `gh` only when the step is playable or the user asks. The user playtests; squash-merge only when the user approves.
- A feature PR ticks its own box in `docs/ROADMAP.md`, updates the status in `docs/ART.md` / `docs/AUDIO.md`, and updates `docs/GDD.md` if the design changed.

## Architecture

Fill in as it forms. Keep rules in one place:

- One node owns the game rules: current level, attempt counter, fail and restart, level complete, camera pan to the next level. It is `main.gd`; the play order is its `levels` list in `main.tscn`.
- A level is `levels/level_NN.tscn`: a `Level` root (thrust multiplier), a `Start` marker on the start platform top, and `Platform` children, exactly one with `exit` set. Only the first level has its own start platform; later levels put `Start` on the previous exit's top (start at y 300, exit top at y 80, so each clear scrolls 220 px) and `main.gd` positions them to match. Keep platforms out of the arcs that leave lower platforms (no ledge hanging over a takeoff spot). No exit may be reachable in one jump from anywhere on the start platform (see "No one-jump clears" in `docs/GDD.md`).
- The player only charges, flies and lands, and reports through signals (e.g. launched, landed, failed with a fail kind). It never restarts levels or counts attempts.
- Presentation (sounds, effects, fail animations, background collapse) listens to those signals and never decides rules.

## Godot

- Make scene and node changes through the Godot AI MCP tools so the open editor stays in sync; save scenes after editing.
- Verify by running the game (logs, screenshots, simulated input), not just by reading code. GDScript with static typing.
- `godot` (4.7, a launcher in `C:\Tools\Godot`, on the user PATH) runs Godot from the shell. Tests: from `game/`, `addons\gdUnit4\runtest.cmd --headless -a res://tests --ignoreHeadlessMode` (needs `GODOT_BIN`, set to the launcher; the two "Remote Debugger" errors at its start are expected). Tests drive the real `main.tscn` with `jet` input events and count physics frames, so results are exact. Add a test for every gameplay rule you add or change, and see it fail once on broken code before trusting it.
- Before any PixelLab tool call (`mcp__pixellab__*`), load the `pixellab-art` skill.
- Check level layouts with the level solver (`game/tools/level_solver/level_solver.gd`, usage at its top): every shot from every standing spot with the real flight code, which platforms each reaches and how wide the hold windows are. Rerun it after any level or flight change.
- After creating a script with a new `class_name`, run a filesystem scan before anything else uses it.

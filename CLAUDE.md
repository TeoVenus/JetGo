# [Game title]

[One line: genre, dimension, platform], built solo with AI assistance in Godot. Design lives in `docs/GDD.md`.

## Game rules that shape code

Fill in once the GDD settles them, one line each. Examples:

- Tile size and grid rules.
- Base resolution, scaling and filtering, renderer (Compatibility keeps web export possible).
- Palette: only colors listed in the GDD.
- Balance numbers (speeds, timings, lives) live in one tuning data file, never hardcoded in scripts.

## Layout

- `game/` - the Godot project (`project.godot`). Godot only sees this folder.
- `game/addons/` - third-party plugins (e.g. the Godot AI MCP bridge). Do not edit.
- `art_source/` - working files (.aseprite, .kra, .blend, .psd) and sound settings. Outside the Godot project so they are never imported or exported; export finished assets into the project.
- `docs/GDD.md` - game design document: what the game is. Source of truth for mechanics and style.
- `docs/ROADMAP.md` - feature checklist by milestone.
- `docs/ART.md` - visual asset list and status.
- `docs/AUDIO.md` - sound list and how sounds are made (settings in `art_source/audio/`, rendered with `npm run render`).

## Project structure (Godot's recommended organization)

Organize by feature, not by file type: keep assets close to the scenes that use them.

- Each game object or feature gets a folder holding its scene, script, sprites and sounds together, e.g. `player/player.tscn`, `player/player.gd`, `player/player_idle.png`, `player/jump.wav`.
- Assets used by two or more features go in `shared/` (`shared/audio/`, `shared/fonts/`, `shared/shaders/`, `shared/themes/`).
- Global singletons (autoloads) go in `autoload/`. Levels in `levels/`, menus and HUD in `ui/`.
- Files and folders in `snake_case`; node names in `PascalCase`.
- Godot links resources by path: move or rename files from the Godot editor (or the MCP tools) so references update, never with raw file operations.

## Workflow

- `main` is always playable. No work directly on `main`.
- One branch per playable step (usually one roadmap item; small related changes such as setup or docs ride along): `feature/<name>`, `fix/<name>` or `docs/<name>`, branched from up-to-date `main`.
- Commit often on the branch. Push and open a PR with `gh` only when the step is playable or the user asks. The user playtests; squash-merge only when the user approves.
- A feature PR ticks its own box in `docs/ROADMAP.md`, updates the status in `docs/ART.md` / `docs/AUDIO.md`, and updates `docs/GDD.md` if the design changed.

## Architecture

Fill in as it forms. Keep rules in one place: one node owns the game rules (hits, lives, progression); actors only move and report through signals. Presentation (sounds, effects) listens to those signals and never decides rules.

## Godot

- Make scene and node changes through the Godot AI MCP tools so the open editor stays in sync; save scenes after editing.
- Verify by running the game (logs, screenshots, simulated input), not just by reading code. GDScript with static typing.
- After creating a script with a new `class_name`, run a filesystem scan before anything else uses it.

# JetGo

One-button 2D pixel-art platformer for the web: a reactor worker climbs out of a collapsing 80s factory with a faulty jetpack. Built solo with AI assistance in Godot.

## Docs

Read the document for the area you work in before starting; it holds every detail.

- `docs/GDD.md` - the rundown: what the game is and how it plays. Source of truth for the design.
- `docs/ROADMAP.md` - every step, by milestone.
- `docs/LEVELS.md` - how levels are built, the design rules every layout follows, each level's plan.
- `docs/ART.md` - everything visual: direction, hard rules, palette and color roles, sprite specs, asset list and status, how art is made.
- `docs/AUDIO.md` - everything sound: principles, sound list and status, how sounds are made.

## Rules that shape code

The mechanics are in the GDD and pinned by the tests in `game/tests/`. These shape how the code is written:

- One gameplay input action, `jet` (left mouse button, Space): hold to charge, release to launch, the nozzle aims at the cursor. The only other actions are `pause` (Esc) and, in debug builds, `toggle_tuning_panel` (F1). No walking, mid-air control or restart key.
- Gameplay reads `jet` from input events in `_unhandled_input`, never from the global `Input` state, so clicks on UI or in the tuning panel window never charge the jetpack.
- Launch physics is deterministic: the same hold, multiplier and angle always give the same flight. Randomness only in presentation (e.g. which fail animation plays).
- Balance numbers live in `game/shared/tuning/tuning.tres`, read through `Tuning.current()`, never hardcoded. Tuning variables have no script defaults, so every value is saved in the file; the F1 panel builds a slider for each `@export_range`. The thrust multiplier is per-level data on the level scene, never computed in code; the gauge always shows the true value.
- 640x360, viewport stretch with integer scaling, nearest-neighbor filtering, 16 px grid, Compatibility renderer (web export). Colors drawn in code come from the color roles in `docs/ART.md` (Endesga 32 only).
- Web: audio starts only after the first player input.

## Architecture

- One node owns the game rules: current section and screen, attempt counter, fail and restart, checkpoints, the move to the next section, and the view the worker stands in, whose bottom is the fall line. It is `main.gd`; the play order is its `sections` list in `main.tscn` (`Section` resources in `levels/`, each with its title, levels and wall tiles). Sections load one at a time. The camera (`camera/climb_camera.gd`) frames that view and follows flights; its `view_for` is the one place the view is computed, so the game and the level tools agree.
- A level is `levels/level_NN.tscn`: a `Level` root (thrust multiplier), a `Start` marker on the start platform top, and `Platform` children, exactly one with `exit` set. Geometry and design rules: `docs/LEVELS.md`.
- The player only charges, flies and lands, and reports through signals (launched, landed, failed with a fail kind...). It never restarts levels or counts attempts.
- Presentation (sounds, effects, fail animations, background collapse) listens to those signals and never decides rules.

## Layout and project structure

- `game/` - the Godot project. `game/addons/` - editor plugins, all excluded from the export: `godot_ai` (Godot AI MCP bridge) and `gdUnit4` are third-party, do not edit; `level_reach` (shot preview in the level editor) is ours. `game/tools/` - command-line debug tools and `game/tests/` - GdUnit4 suites (`*_test.gd`), both never part of the game (exclude from exports).
- `art_source/` - working files (.aseprite, PixelLab notes, art scripts) and sound settings, outside the Godot project so they are never imported or exported.
- Organize by feature: each game object gets a folder with its scene, scripts, `sprites/` and `sounds/` (e.g. `player/player.tscn`, `player/sprites/worker_idle.png`). Shared assets in `shared/`, autoloads in `autoload/`, levels in `levels/`, menus and HUD in `ui/`.
- Files and folders in `snake_case`; node names in `PascalCase`.
- Godot links resources by path: move or rename files from the Godot editor (or the MCP tools) so references update, never with raw file operations.

## Workflow

- Next task: `docs/ROADMAP.md`, the first open box in the requested track (Gameplay, Levels, Art, Audio, Writing, Release) of the current milestone.
- `main` is always playable. No work directly on `main`.
- One branch per playable step (usually one roadmap item; small related changes such as setup or docs ride along): `feature/<name>`, `fix/<name>` or `docs/<name>`, branched from up-to-date `main`.
- CI (`.github/workflows/ci.yml`) runs the tests and builds the web version on every PR and push to `main`; the build is a download on the run's page (Artifacts), for playtesting without Godot. A PR is ready only when its checks are green.
- Commit often on the branch. Push and open a PR with `gh` only when the step is playable or the user asks. The user playtests the branch in the editor (F5); squash-merge on GitHub only when the user approves. The repository folder stays on the branch: local `main` is never needed.
- A PR keeps the docs true: it ticks its roadmap box, updates the status in `docs/ART.md` / `docs/AUDIO.md`, `docs/LEVELS.md` if a level changed, and `docs/GDD.md` if the design changed.

## Godot

- Make scene and node changes through the Godot AI MCP tools so the open editor stays in sync; save scenes after editing.
- Verify by running the game (logs, screenshots, simulated input), not just by reading code. GDScript with static typing.
- `godot` (4.7, a launcher in `C:\Tools\Godot`, on the user PATH) runs Godot from the shell. Tests: from `game/`, `addons\gdUnit4\runtest.cmd --headless -a res://tests --ignoreHeadlessMode --fixed-fps 60` (needs `GODOT_BIN`, set to the launcher; the two "Remote Debugger" errors at its start are expected). Tests drive the real `main.tscn`, send `jet` with `Input.parse_input_event` (an `InputEventAction`) and count physics frames, so results are exact. `--fixed-fps 60` runs game time as fast as the CPU allows (about 6x faster than real time), but audio and anything timed by `Time.get_ticks_msec` follow the real clock: a test stops a sound instead of counting frames for it to end, and waits real time with `OS.delay_msec`. Add a test for every gameplay rule you add or change, and see it fail once on broken code before trusting it. The suite also fails on any GDScript error or warning in the project (`tools/script_check`, runnable alone with `-d`); a Problems entry in VS Code that this check does not report is a stale language-server result: save the file to refresh it.
- Check level layouts with the level solver (`game/tools/level_solver/level_solver.gd`, usage at its top; arguments are sections or `section.level`, e.g. `2.3`). Rerun it after any level, fan or flight change. `--fast` checks a screen in seconds instead of minutes, for trying layouts; finish with a full run.
- Play a later screen without climbing to it: run with `-- --start=4.7` (section 4, screen 7), from the shell (`godot --path game -- --start=4.7`) or in the editor's Project Settings > Editor > Run > Main Run Arguments (clear it before committing `project.godot`). Never put a start in `main.tscn`: the tests and tools run it.
- See art and layouts with section shots (`game/tools/section_shots/section_shots.gd`, usage at its top): a screenshot of every resting view (the worker on each platform) of the chosen sections or levels, plus one sheet per section. Use it to check any visual change across a section instead of playing up to it.
- See the ending with ending shots (`game/tools/ending_shots/ending_shots.gd`, usage at its top): it drops the worker onto the dock floor and saves a screenshot every 0.25 s through the walk, the pan and the ending's scene to the end card (real time, about 35 s), plus a sheet of one shot a second. Use it to check ending art and timing.
- Before any PixelLab tool call (`mcp__pixellab__*`), load the `pixellab-art` skill.
- After creating a script with a new `class_name`, run a filesystem scan before anything else uses it.
- The open editor keeps loaded resources (`.tres`, scenes) in memory and saves them with the next scene save: a change written to such a file on disk is silently reverted. Change loaded resources through the editor-side MCP tools, and `git diff` the file after saving.
- Work in the repository folder, the one the editor has open, so the user can playtest the branch. Switch its branch only while the editor is closed (it loses classes the other branch lacks and writes stale files back): ask the user to close it (never kill it), `git fetch` and `git switch -c <branch> origin/main`, then reopen it with `godot -e --path game`.

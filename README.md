# Game start template

Starting point for a new Godot game built with Claude Code: design docs, project rules for Claude, Git LFS for assets, and a sound pipeline.

## What's inside

| Path | What it is |
|---|---|
| `CLAUDE.md` | Project rules Claude Code reads every session: layout, folder structure, branch workflow, Godot conventions. Fill in the game-specific parts. |
| `docs/GDD.md` | Game design document: what the game is. |
| `docs/ROADMAP.md` | Feature checklist by milestone. |
| `docs/ART.md` | Visual asset list with status (✅ 🟡 ⬜). |
| `docs/AUDIO.md` | Sound list with status, and how sounds are made. |
| `art_source/audio/` | Sound renderer: settings files in `sfx/*.json` become `.wav` files in the game (`npm run render`). |
| `.gitattributes` | Line endings, and Git LFS for images, audio, 3D models and fonts. |
| `.gitignore` | Godot cache, exports, Node modules, local Claude settings. |

## Starting a new game

1. Create the repo from this template:
   `gh repo create my-game --template TeoVenus/game-start-example-repo --private --clone`
   (or the green **Use this template** button on GitHub).
2. Run `git lfs install` once on the machine, if not done before.
3. Create the Godot project in a `game/` folder (that is where `CLAUDE.md` and the sound renderer expect it). If you pick another folder name, update both.
4. Install the Godot AI plugin into `game/addons/` and connect it to Claude Code.
5. With Claude: fill in the GDD (pitch, pillars, core loop), then the game-specific parts of `CLAUDE.md`, then plan the roadmap.

# [Game title] - Art

Production tracker for every visual asset in the game. Art direction (style, palette, resolution) lives in `docs/GDD.md` section 8; this file lists the individual assets and their status.

**Status:** ✅ Final · 🟡 Draft (in the game, not final yet) · ⬜ To do

## Principles

- **Readability first.** The player and every danger must be readable at a glance, at game speed, on every background.
- **One palette.** Only colors from the palette in the GDD. Consistency beats detail.
- **Judge in the game.** An asset is only final once it looks right in motion, next to everything else.
- **Source files are kept.** Every asset's working file (`.aseprite`, `.kra`, `.blend`, `.psd`) lives in `art_source/`, mirroring the game folders; only exported files go into the Godot project.

## Characters and objects

| Status | Asset | Size (px) | Animations (frames) | File | Source |
|:---:|---|---|---|---|---|
| ⬜ | | | | | |

## Environment and tiles

| Status | Asset | Size (px) | Notes | File | Source |
|:---:|---|---|---|---|---|
| ⬜ | | | | | |

## UI and effects

| Status | Asset | Size (px) | Notes | File | Source |
|:---:|---|---|---|---|---|
| ⬜ | | | | | |

## Workflow

1. **Style test first.** Make one character and one background tile, put them in the game together, and adjust palette and proportions before making anything else.
2. **Key poses, then in-betweens.** For each animation, draw the extreme poses first, check the timing in the game, then fill in the frames between them.
3. **Export** sprite sheets or single frames into the feature's folder in the Godot project (e.g. `player/player_idle.png`), with nearest-neighbor filtering for pixel art.

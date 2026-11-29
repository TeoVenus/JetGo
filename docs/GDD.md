# [Game title] - Game Design Document

> Status: v0.1 concept.
> **Proposed** marks a suggestion that still needs the designer's confirmation. **TBD** marks an open decision.
> Keep this document about the game itself, short enough to update every week (5-15 pages). Rules that shape the code also get a one-line summary in `CLAUDE.md`. Detailed asset lists live in `docs/ART.md` and `docs/AUDIO.md`.

## 1. Pitch

- **Title:**
- **One-sentence pitch:** What the player does and why it is fun, in one sentence.
- **Hook:** The one thing that makes people want to play (and replay).
- **Genre:**
- **Dimension:** 2D / 3D, pixel art / ...
- **Platform:** Windows first? See section 11.
- **Target session length:**

## 2. Design pillars

Two to four short rules. When a feature idea conflicts with a pillar, the pillar wins.

1. **[Pillar].** What it means in practice.
2. **[Pillar].**
3. **[Pillar].**

## 3. Core loop

The repeating cycle of play in one line, then broken down by time scale.

- **Moment to moment (seconds):**
- **Level / round (minutes):**
- **Run / session:**

## 4. Player and controls

| Action | Keyboard | Gamepad (later) |
|---|---|---|
| | | |

- How movement works, input feel (buffering, repeat), camera.

## 5. Mechanics

One subsection per mechanic: how it works and how it should feel. Balance numbers (speeds, timings, health) go in the tuning data file, not here; "about 0.1 s, tunable" is enough.

### 5.1 [Mechanic]

## 6. Progression and goals

- **Win:**
- **Fail:**
- **Carry-over:** What persists between levels and between runs.
- **Score:**

## 7. World and content

- **Setting:**
- **Levels:** How many, how they differ, target time per level.

## 8. Art style

Art direction only; the asset list and its status are in `docs/ART.md`.

- **Visual direction:** The feel in a few words, plus references.
- **Tile / sprite size:**
- **Base resolution:** For pixel art, use integer scaling and nearest-neighbor filtering (e.g. 320x180 scales to 1280x720, 1920x1080, 2560x1440).
- **Palette:** A fixed palette (e.g. from [Lospec](https://lospec.com/palette-list)), with a role for each color.
- **Readability rule:** What must always stand out against what.

## 9. Audio

Audio direction only; the sound list and its status are in `docs/AUDIO.md`.

- **Sound effects:** Style and how they are made.
- **Music:** Style, looping, how it reacts to gameplay.

## 10. UI and feel

- **HUD:**
- **Screens:** Title, pause, game over, win, ...
- **Font:**
- **Game feel:** Squash and stretch, hit pause, screen shake, particles, ...

## 11. Scope and platforms

- **MVP:** The smallest version that proves the game is fun.
- **Prototype approach:** Greybox first (plain shapes), real art only once the core feels good.
- **Platforms:**
- **Out of scope for now:**

## 12. Open questions

-

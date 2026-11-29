# JetJetGoGo - Audio

Production tracker for every sound in the game. Audio direction lives in `docs/GDD.md` section 9; this file lists the individual sounds and their status.

**Status:** ✅ Final · 🟡 Draft (in the game, not final yet) · ⬜ To do

## Principles

- **Gameplay first.** Sounds carry information (you jumped, you got hit, you won), so they stay clear and never get buried under music.
- **Frequent sounds are quiet and soft.** A sound that plays hundreds of times per session needs variants that never repeat back to back and slight random pitch, or it becomes tiring.
- **Consistent style.** Generated from settings files in `art_source/audio/`, so any sound can be regenerated and tweaked.
- **One meaning per sound.** Different events never share a sound.

## Sound effects

List every moment that needs a sound before making any. Mark the ones the player hears most often; they matter most.

| Status | Sound | Plays when | Character | File |
|:---:|---|---|---|---|
| ⬜ | Charge (frequent) | while holding `jet` | rattling sputter, pitch rising with charge | |
| ⬜ | Launch (frequent) | on release | loud, satisfying burst | |
| ⬜ | Land (frequent) | landing on a platform | metallic clank, a few variants | |
| ⬜ | Teeter | landing near an edge | wobbly, comic | |
| ⬜ | Over-charge warning | held past full | rising whine with beeping | |
| ⬜ | Explosion | jetpack explodes | cartoon boom | |
| ⬜ | Wall splat | hitting a wall | comic splat | |
| ⬜ | Fall into the reactor | falling off the bottom | long falling whistle, then a splash | |
| ⬜ | Gauge glitch | level start | electronic flicker and click | |
| ⬜ | Level complete | reaching the exit platform | short rising jingle | |
| ⬜ | Camera pan | moving up to the next level | soft whoosh | |
| ⬜ | UI click | menu buttons | short blip | |
| ⬜ | Rumble | background collapse events | low rumble | |
| ⬜ | Siren | ambience | distant 80s factory alarm | |
| ⬜ | Distant crash | debris falling in the background | muffled metal crash | |

## Music

| Status | Track | Plays when | Character | File |
|:---:|---|---|---|---|
| ⬜ | Main theme | title screen and MVP levels | looping 80s synth with an industrial beat, sits under the effects | |
| ⬜ | Section tracks | one per section (Milestone 5) | same style, more intense higher up | |

## Making and changing a sound

Each sound is a small settings file in `art_source/audio/sfx/<name>.json`. It names the output file inside the Godot project and holds one or more layers: an sfxr sound, a short melody played on an sfxr instrument, or a "swoosh" (smooth filtered air). The format is documented at the top of `render.mjs`.

1. Edit the JSON. Each `sfxr` or `instrument` block uses the same 0-1 slider values as [sfxr.me](https://sfxr.me), so it can be pasted there to audition and tweak by ear.
2. Render from `art_source/audio/` (first time: `npm install`):
   `npm run render` for all sounds, or `npm run render -- <name>` for one.
3. Godot reimports the `.wav` when the editor regains focus.

Rendering is deterministic: an unchanged settings file gives an identical `.wav`. The script reports length, loudness, time to peak and brightness (spectral centroid, share above 6 kHz) for each sound. Every sound is normalized to the same peak; loudness in the game is set by each player's `volume_db`. Route players through `Music` and `SFX` buses.

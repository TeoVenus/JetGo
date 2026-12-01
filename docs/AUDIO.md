# JetJetGoGo - Audio

Production tracker for every sound in the game. Audio direction lives in `docs/GDD.md` section 9; this file lists the individual sounds and their status.

**Status:** ✅ Final · 🟡 Draft (in the game, not final yet) · ⬜ To do

## Principles

- **Gameplay first.** Sounds carry information (you jumped, you got hit, you won), so they stay clear and never get buried under music.
- **Frequent sounds are quiet and soft.** A sound that plays hundreds of times per session needs variants that never repeat back to back and slight random pitch, or it becomes tiring.
- **Consistent style.** Generated from settings files in `art_source/audio/`, so any sound can be regenerated and tweaked.
- **One meaning per sound.** Different events never share a sound.

## Sound palette

The worker's jetpack is one worn little burner in a dented steel tank, and every sound it makes comes from the same two ingredients, so they read as one machine:

- **The burner:** soft putts (a low-passed square thump plus muffled sfxr noise). The charge is a loop of putts, the launch ends with two of the same putts coughing.
- **The steel:** short, damped sine partials, like a strike on a thick plate. A dull ring, never a bright clang or ping.

Shared rules: rounded onsets (peak after 5 ms or more), energy between 60 Hz and 2 kHz, nothing above 6 kHz. The frequent sounds (charge, launch, land) are a second layer, mixed around -11 to -16 dB with strength scaling below that; the rare, comic moments (fails, level complete) get to be louder. Each definition's `brief` is the sound designer's description of what it should sound like.

## Sound effects

List every moment that needs a sound before making any. Mark the ones the player hears most often; they matter most.

| Status | Sound | Plays when | Character | File |
|:---:|---|---|---|---|
| 🟡 | Charge (frequent) | while holding `jet` | soft sputtering burner loop, pitch and putt rate rising with power | `player/charge.wav` |
| 🟡 | Launch (frequent) | on release | soft, round "fwump" with two cough putts, louder for stronger launches | `player/launch.wav` |
| 🟡 | Land (frequent) | landing on a platform | cushioned boot "tunk" on a steel grate, 3 variants, louder for harder landings | `player/land_1..3.wav` |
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

Each sound is a small settings file in `art_source/audio/sfx/<name>.json`. It holds a `brief` (what the sound should be, in a sound designer's words), names the output file inside the Godot project and holds one or more layers, each with an optional delay and mix level: an sfxr sound, a short melody played on an sfxr instrument, or a "swoosh" (smooth filtered air). `loop_seconds` makes a seamless loop (set its import Loop Mode to Forward). The format is documented at the top of `render.mjs`.

1. Edit the JSON. Each `sfxr` or `instrument` block uses the same 0-1 slider values as [sfxr.me](https://sfxr.me), so it can be pasted there to audition and tweak by ear.
2. Render from `art_source/audio/` (first time: `npm install`):
   `npm run render` for all sounds, or `npm run render -- <name>` for one.
3. Godot reimports the `.wav` when the editor regains focus.

Rendering is deterministic: an unchanged settings file gives an identical `.wav`. The script reports length, loudness, time to peak and brightness (spectral centroid, share above 6 kHz) for each sound. Every sound is normalized to the same peak; loudness in the game is set by each player's `volume_db`. Route players through the `Music` and `SFX` buses (`game/default_bus_layout.tres`). The worker's sounds are played by `player/player_sfx.gd`.

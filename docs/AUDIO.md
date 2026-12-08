# JetGo - Audio

Everything about the game's sound: the principles, the palette of sounds, the list of sounds and music with their status, and how sounds are made.

**Status:** ✅ Final · 🟡 Draft (in the game, not final yet) · ⬜ To do

## Principles

- **Gameplay first.** Sounds carry information (you jumped, you got hit, you won), so they stay clear and never get buried under music.
- **Frequent sounds are quiet and soft.** A sound that plays hundreds of times per session needs variants that never repeat back to back and slight random pitch, or it becomes tiring.
- **Consistent style.** Generated from settings files in `art_source/audio/`, so any sound can be regenerated and tweaked.
- **One meaning per sound.** Different events never share a sound.
- **Silent until the first input.** Browsers block audio until the player interacts, so nothing plays (music included) before the first click or key.

## Sound palette

The worker's jetpack is one worn little diesel burner in a dented steel tank, and every sound it makes comes from the same two ingredients, so they read as one machine:

- **The burner:** soft putts (a low-passed square thump plus muffled sfxr noise). The charge is a loop of putts revving up, the launch is the same engine opening its throttle (a run of putts slowing down, ending in two coughs), and a fail is the engine dying in its own way.
- **The steel:** short, damped sine partials, like a strike on a thick plate. A dull ring, never a bright clang or ping.

Shared rules: rounded onsets (peak after 5 ms or more), energy between 60 Hz and 2 kHz, nothing above 6 kHz. The frequent sounds (charge, launch, land, bonk) are a second layer, mixed around -11 to -16 dB with strength scaling below that; the rare, comic moments (fails, level complete) get to be louder. Each definition's `brief` is the sound designer's description of what it should sound like.

## Sound effects

List every moment that needs a sound before making any. Mark the ones the player hears most often; they matter most.

| Status | Sound | Plays when | Character | File |
|:---:|---|---|---|---|
| 🟡 | Charge (frequent) | while holding `jet` | soft sputtering burner loop, pitch and putt rate rising with power | `player/sounds/charge.wav` |
| 🟡 | Launch (frequent) | on release | the diesel opening its throttle: a run of chugging putts slowing down over a soft "whoomp", then two coughs. Three strengths picked by power (a blip, a part rev, a full rev), pitched to carry on from the charge | `player/sounds/launch_small.wav`, `launch_medium.wav`, `launch_full.wav` |
| 🟡 | Thrust (frequent) | while the thrust flame burns, from the launch to just before the apex | a rocket "wrooom" under the launch putts: a deep rumbling roar with a little burner crackle, loop. The game plays it louder and higher at a strong launch and drops its level and pitch as the climb slows, fading out with the flame | `player/sounds/thrust.wav` |
| 🟡 | Land (frequent) | landing on a platform | cushioned boot "tunk" on a steel grate, 3 variants, louder for harder landings | `player/sounds/land_1..3.wav` |
| 🟡 | Bonk (frequent) | hitting a platform's side or underside | a small, dry "tok" (helmet on a steel plate), no ring so it never reads as a landing; the quietest sound, softer for softer hits. One sound for side hits and head bonks, 3 variants | `player/sounds/bonk_1..3.wav` |
| ⬜ | Teeter | landing near an edge | wobbly, comic | |
| 🟡 | Over-charge warning | from the start of the warning (held past full and its grace) until the release or the blast | the tank about to burst: its relief valve screaming, a breathy two-tone whistle around 1 kHz (a kettle, not a smoke alarm) fluttering as the valve chatters, a loop the game raises in pitch and level as the blast nears; over it a dull square alarm "bip" on every flash of the red warning lamp, so the beeps speed up from 6 to 20 a second like a cartoon bomb. Silent the moment the button is released | `player/sounds/overcharge_whine.wav`, `overcharge_beep.wav` |
| 🟡 | Explosion | jetpack explodes | a big round cartoon boom (crack, deep thump, rumbling roar and a rush of air), the burst tank ringing dully, two scrap tinks, then the hard hat's hollow tok as it lands on the boots (with its bounce), timed to the explosion animation. About 1 s | `player/sounds/explode.wav` |
| 🟡 | Wall zap | hitting an electrified wall | a comic electrocution timed to the zap animation: nothing steady or evenly repeating (a held pitch, an even buzz or pulse rings like a bowed string): a spark snap, then irregular bursts of crunchy electric noise ("kzt-KZZT-zt"), each a different length and grit, with crackling sparks, then the fire catching (a soft "fwoomp", a low roar, a few crackles). Over it, the worker's voice: a strained, stuttering "nnnghhh" through clenched teeth, then a pained, falling "AHHh" trailing off into a sigh. About 1.4 s, ends before the restart | `player/sounds/wall_zap.wav`, `wall_voice.wav` |
| ⬜ | Slam | a full-power burst into the floor | a heavy steel thud as he is slammed down, a scraping skid, then the engine roaring as it blasts him down out of the screen. For now it reuses the hardest landing thud, the fall's plunge and the thrust roar (or the wall zap when he slides into a fence) | |
| ⬜ | Restart | the worker reappears after a fail | a starter motor cranks and the diesel catches | |
| 🟡 | Fall | falling off the bottom of the screen | a cartoon plunge, no jingle (the most common fail must never sound like a verdict): the engine's last putt, a soft slide-whistle drop fading as the worker falls away, then a faint distant clank in the scrap heap below. About 0.7 s, 3 variants | `player/sounds/fall_1..3.wav` |
| 🟡 | Reactor plunge | falling into the reactor's pool | a round cartoon "sploosh": a heavy splash, a deep "gloop" sliding down as he goes under, the glowing water fizzing softly, then two small "blub" bubbles. About 0.9 s | `reactor/sounds/plunge.wav` |
| 🟡 | Reactor hum (ambient loop) | always on Reactor Core's first screen, after the first input | a deep, steady electrical hum around 110 Hz with a softer octave and a low churn of water, one slow swell per 2.4 s loop. The game fades it in as the worker comes near the reactor (loudest -14 dB within 60 px of the pool, silent past 420 px) | `reactor/sounds/hum.wav` |
| ⬜ | Level complete | reaching the exit platform | short rising jingle | |
| ⬜ | UI click | menu buttons | short blip | |
| ⬜ | Fan | a fan's stream on screen | a wind loop, louder near the stream, strong streams deeper and rougher | |
| ⬜ | Rail cart | a moving platform rolls | a rolling rumble on the rail, a clunk at each end stop | |
| ⬜ | Elevator | the section elevator | the doors sliding, the hoist motor while it rides, an arrival clunk | |
| ⬜ | Checkpoint post | its lamp lights | a relay clack and a short hum as the lamp comes on | |
| ⬜ | Section title | a section's title card | a short sting under the card | |
| ⬜ | Crumbling platform | landing on one, its countdown, its break | a crack on landing, grit trickling louder as the time runs out, then the break as it drops away | |
| ⬜ | Rumble | background collapse events | low rumble | |
| ⬜ | Siren | ambience | distant 80s factory alarm | |
| ⬜ | Distant crash | debris falling in the background | muffled metal crash | |

## Music

| Status | Track | Plays when | Character | File |
|:---:|---|---|---|---|
| ⬜ | Main theme | title screen and MVP levels | (**Proposed**) looping 80s synth with an industrial beat, sits under the effects, fades in after the first click | |
| ⬜ | Section tracks | one per section (Milestone 5) | same style, more intense higher up | |

## Making and changing a sound

Each sound is a small settings file in `art_source/audio/sfx/<name>.json`. It holds a `brief` (what the sound should be, in a sound designer's words), names the output file inside the Godot project and holds one or more layers, each with an optional delay and mix level: an sfxr sound, a short melody played on an sfxr instrument, a "swoosh" (smooth filtered air), a "crackle" (random clicks: sparks or fire), "zaps" (irregular bursts of crunchy noise: electric shocks) or a "voice" (a formant-synthesized voice gliding between vowels, for the worker's grunts and yells). Any layer can pulse with a `tremolo`. `loop_seconds` makes a seamless loop (set its import Loop Mode to Forward). The format is documented at the top of `render.mjs`.

1. Edit the JSON. Each `sfxr` or `instrument` block uses the same 0-1 slider values as [sfxr.me](https://sfxr.me), so it can be pasted there to audition and tweak by ear.
2. Render from `art_source/audio/` (first time: `npm install`):
   `npm run render` for all sounds, or `npm run render -- <name>` for one.
3. Godot reimports the `.wav` when the editor regains focus.

Rendering is deterministic: an unchanged settings file gives an identical `.wav`. The script reports length, loudness, time to peak and brightness (spectral centroid, share above 6 kHz) for each sound. Every sound is normalized to the same peak; loudness in the game is set by each player's `volume_db`. Route players through the `Music` and `SFX` buses (`game/default_bus_layout.tres`). The worker's sounds are played by `player/player_sfx.gd`.

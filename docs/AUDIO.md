# JetGo - Audio

Everything about the game's sound: the principles, the palette of sounds, the list of sounds and music with their status, and how sounds are made.

**Status:** ✅ Final · 🟡 Draft (in the game, not final yet) · ⬜ To do

## Theme

One tired, comic machine in a grimy 80s plant. The jetpack is a worn diesel that putts and coughs, the steel is dull and thick (no bright clangs), and every fail is a cartoon (a slide whistle, a sploosh, a round boom, a stuttering yell). Warm and low, rounded, a little lo-fi: the world is collapsing and the hero's gear is junk, but nothing sounds threatening. Industrial, but warm and a bit ridiculous, never grim or harsh. Everything new (ambience, music, cues) keeps to this.

## Principles

- **Gameplay first.** Sounds carry information (you jumped, you got hit, you won), so they stay clear and never get buried under music.
- **Frequent sounds are quiet and soft.** A sound that plays hundreds of times per session needs variants that never repeat back to back and slight random pitch, or it becomes tiring.
- **Consistent style.** Generated from settings files in `art_source/audio/`, so any sound can be regenerated and tweaked.
- **One meaning per sound.** Different events never share a sound.
- **Ambience leads, music stays sparse.** It is a retry game: one screen can take dozens of attempts, and a looping track heard that often becomes the most tiring thing in it. The collapsing factory is the soundtrack during play; music sits under it and rests often (see the mix below).
- **One key.** Every sound with a clear pitch (hums, motors, whistles, horns, tonal cues) sits in the score's key, **B♭ minor** (B♭ C D♭ E♭ F G♭ A♭), so the factory and the music never grind: the reactor hum is B♭, the hoist D♭, the level-complete revs and whistle D♭ major (the relative major). Noise (air, fans, thrust, clicks) has no pitch and needs none.
- **Nothing nags.** A sound that repeats while the player is busy (a loop, a beep, an alarm) wears thin fast: the over-charge whine and its beeps were cut for that. Prefer one clear event over a repeating signal.
- **Silent until the first input.** Browsers block audio until the player interacts, so nothing plays (music included) before the first click or key. Sounds that play on their own wait for the `AudioGate` autoload (`game/autoload/audio_gate.gd`), which also starts the ones that come into play later.

## Sound palette

The worker's jetpack is one worn little diesel burner in a dented steel tank, and every sound it makes comes from the same two ingredients, so they read as one machine:

- **The burner:** soft putts (a low-passed square thump plus muffled sfxr noise). The charge is a loop of putts revving up, the launch is the same engine opening its throttle (a run of putts slowing down, ending in two coughs), and a fail is the engine dying in its own way.
- **The steel:** short, damped sine partials, like a strike on a thick plate. A dull ring, never a bright clang or ping.

Shared rules: rounded onsets (peak after 5 ms or more), energy between 60 Hz and 2 kHz, nothing above 6 kHz. The frequent sounds (charge, launch, land, bonk) are a second layer, mixed around -11 to -16 dB with strength scaling below that; the rare, comic moments (fails, level complete) get to be louder. Each definition's `brief` is the sound designer's description of what it should sound like.

## The mix: three layers

Loudest to quietest: the worker's own sounds and the cues the player acts on, then the machinery, then the room tone, with music under all of it.

- **Cues (they cut through):** sounds that mean something for play: the jetpack, the fails, a checkpoint post lighting up, a crumbling platform's countdown. Never buried.
- **Machinery (mid level, tied to what is on screen):** things the player can see and time against: fans, rail carts, the elevator. Louder near the worker, quieter further away, like the reactor hum.
- **Room tone (quiet, constant):** where you are: the reactor's hum, the fans' air, and the collapse events (rumbles, distant sirens and crashes) that come at random, so the bed never reads as a loop. It changes section by section and fades out toward the surface, where wind and birds take over.
- **Music (under the ambience):** a quiet bed under each section and, now and then, a short phrase of the title melody (see Music). It gets the spotlight only where no one is jumping: the title screen, the section title cards and the ending.

## Sound effects

List every moment that needs a sound before making any. Mark the ones the player hears most often; they matter most.

| Status | Sound | Plays when | Character | File |
|:---:|---|---|---|---|
| 🟡 | Charge (frequent) | while holding `jet` | soft sputtering burner loop, pitch and putt rate rising with power | `player/sounds/charge.wav` |
| 🟡 | Launch (frequent) | on release | the diesel opening its throttle: a run of chugging putts slowing down over a soft "whoomp", then two coughs. Three strengths picked by power (a blip, a part rev, a full rev), pitched to carry on from the charge | `player/sounds/launch_small.wav`, `launch_medium.wav`, `launch_full.wav` |
| 🟡 | Thrust (frequent) | while the thrust flame burns, from the launch to just before the apex | a rocket "wrooom" under the launch putts: a deep rumbling roar with a little burner crackle, loop. The game plays it louder and higher at a strong launch and drops its level and pitch as the climb slows, fading out with the flame | `player/sounds/thrust.wav` |
| 🟡 | Land (frequent) | landing on a platform | cushioned boot "tunk" on a steel grate, 3 variants, louder for harder landings | `player/sounds/land_1..3.wav` |
| 🟡 | Bonk (frequent) | hitting a platform's side or underside | a small, dry "tok" (helmet on a steel plate), no ring so it never reads as a landing; the quietest sound, softer for softer hits. One sound for side hits and head bonks, 3 variants | `player/sounds/bonk_1..3.wav` |
| 🟡 | Teeter | landing near an edge | comic and wobbly, quiet: the loose tank wobbling on his back (a low warbling "wub-wub-wub"), two small boot scuffs and a faint rattle, no ring or thud. About 0.8 s; a charge cuts it short | `player/sounds/teeter.wav` |
| ⬜ | Over-charge warning | held past full | open. A relief-valve whine with an alarm beep on every flash of the warning lamp was tried and cut: too annoying. The shake and the blinking lamp carry the warning for now | |
| 🟡 | Explosion | jetpack explodes | a big round cartoon boom (crack, deep thump, rumbling roar and a rush of air), the burst tank ringing dully, two scrap tinks, then the hard hat's hollow tok as it lands on the boots (with its bounce), timed to the explosion animation. About 1 s | `player/sounds/explode.wav` |
| 🟡 | Wall zap | hitting an electrified wall | a comic electrocution timed to the zap animation: nothing steady or evenly repeating (a held pitch, an even buzz or pulse rings like a bowed string): a spark snap, then irregular bursts of crunchy electric noise ("kzt-KZZT-zt"), each a different length and grit, with crackling sparks, then the fire catching (a soft "fwoomp", a low roar, a few crackles). Over it, the worker's voice: a strained, stuttering "nnnghhh" through clenched teeth, then a pained, falling "AHHh" trailing off into a sigh. About 1.4 s, ends before the restart | `player/sounds/wall_zap.wav`, `wall_voice.wav` |
| 🟡 | Slam | a full-power burst into the floor | a heavy steel thud as he is slammed down (deeper than any landing, the plate's dull ring, a puff of dust), then a gritty scraping skid as he shoots off. The thrust roar and the fall's plunge follow as the engine blasts him down out of the screen (or the wall zap when he slides into a fence) | `player/sounds/slam.wav` |
| 🟡 | Fall | falling off the bottom of the screen | a cartoon plunge, no jingle (the most common fail must never sound like a verdict): the engine's last putt, a soft slide-whistle drop fading as the worker falls away, then a faint distant clank in the scrap heap below. About 0.7 s, 3 variants | `player/sounds/fall_1..3.wav` |
| 🟡 | Reactor plunge | falling into the reactor's pool | a round cartoon "sploosh": a heavy splash, a deep "gloop" sliding down as he goes under, the glowing water fizzing softly, then two small "blub" bubbles. About 0.9 s | `reactor/sounds/plunge.wav` |
| 🟡 | Reactor hum (ambient loop) | always on Reactor Core's first screen, after the first input | a deep, steady electrical hum on B♭2 (116.5 Hz, the score's key) with a softer octave and a low churn of water, one slow swell per 2.4 s loop. The game fades it in as the worker comes near the reactor (loudest -14 dB within 60 px of the pool, silent past 420 px) | `reactor/sounds/hum.wav` |
| 🟡 | Level complete | landing on a section's top platform (the exit elevator ahead; a screen's exit gets the checkpoint post's cue instead) | "clocking out", not a jingle (a synth jingle was tried and cut: too annoying): the diesel's two happy little revs, then a factory's shift-end steam whistle answering from the plant, a soft, warm two-tone "hooo" (E4 and G#4). About 1.2 s | `shared/audio/sounds/level_complete.wav` |
| 🟡 | Fan (machinery loop) | every fan, after the first input | a breathy rush of air through a grille with a faint blade chop for a small duct fan; a strong duct fan and the big wall vent rumble: lower, rougher, with a faster chop and a loose louver rattling, so a small fan and a big one are told apart without looking. One loop per fan, starting at a random point so several blend into one bed. Louder the closer the worker is to its stream (loudest within 24 px, silent past 320 px; each kind has its own level on the sound board) | `fan/sounds/fan_weak.wav`, `fan/sounds/fan_strong.wav` |
| 🟡 | Rail cart (machinery) | a moving platform rolls and stops, after the first input | a low steel-on-rail rumble loop with a wheel flutter, a faint grind and grit while it slides (fading in as it sets off, out as it stops, a little higher for a faster cart), and a soft, heavy "clunk" with a short rattle and no ring each time it reaches an end of its rail: the "jump now" moment, 3 close variants (the clicks' gap and pitch, the whir's start and slide), never the same twice in a row. Louder the closer the worker is (loudest within 24 px, silent past 320 px, like a fan); each has its level on the sound board | `moving_platform/sounds/cart_roll.wav`, `moving_platform/sounds/cart_stop_1..3.wav` |
| 🟡 | Elevator | the section elevator, after the first input | machinery: the doors' rattling slide ending in a soft bump (fitted to the door time), the hoist motor's low strained drone while it rides with the cable creaking (a loop, fading in as it sets off and out as it stops), and a heavy "thunk" as it arrives. It carries the player across the fade between sections, like a scene change in a film. It only moves with the worker inside, so no fade with distance | `elevator/sounds/elevator_doors.wav`, `elevator_motor.wav`, `elevator_arrive.wav` |
| 🟡 | Checkpoint post | its lamp lights (a new restart point) | cue: a relay's dull "clack" and a short rising hum as the lamp comes on. Relief ("safe"), not a reward jingle | `platform/sounds/checkpoint.wav` |
| 🟡 | Menu move | the lit lamp moves to another button (mouse or keys), only after the first input | UI, the quietest sound, heard many times in a row: a tiny, soft, dry relay tick, about 25 ms, no pitch or ring | `ui/menu/sounds/menu_move.wav` |
| 🟡 | Menu select | a menu button chosen | UI: the steel panel's push button going in, a soft, solid "thock" (a dull click on a short low knock, then a tiny latch), about 90 ms, never a beep | `ui/menu/sounds/menu_select.wav` |
| 🟡 | Menu back | Esc in a menu (back a page, or resume from pause) | UI: the select sound's partner, a step lower and softer, the button springing back out, about 70 ms | `ui/menu/sounds/menu_back.wav` |
| 🟡 | Try counter | a fail: the HUD's odometer wheels roll to the next try | UI, heard after every death, so slight and never mocking: a small dry ratchet like a hand tally counter, two soft detent ticks as the wheel turns and a muted "tk" as it settles, about 0.26 s, no pitch or ring | `ui/try_counter/sounds/try_counter_roll.wav` |
| 🟡 | Pause | the pause menu opens | UI: a heavy knife switch thrown ("ka-chunk") and the factory's power sinking away, a low tone falling 110 to 55 Hz, about 0.4 s | `ui/pause/sounds/pause.wav` |
| 🟡 | Crumbling platform break | the moment one breaks, with or without the worker on it | cue, heard wherever the worker is: a heavy, gritty "KRRUNCH" (two quick crunches of concrete and rusted weld letting go), a dull thump of the slab dropping, a short groan of the deck sagging, then the rubble rattling away below, thinning out, and a last faint clatter far down. About 0.9 s, 3 close variants (the crunches' pitch and gap, the groan, the rubble), never the same twice in a row | `crumbling_platform/sounds/break_1..3.wav` |
| ⬜ | Crumbling platform crack and countdown | landing on one, its countdown | cue: a gritty crack on landing, then sand and pebbles trickling louder and faster as the time runs out. The player hears how much time is left without looking at the ledge | |
| 🟡 | Quake | the opening (New climb), as the quake hits | the earthquake: a deep jolt (a thump falling from about 70 Hz with a crunch of concrete) and a long rolling rumble surging in slow waves, loose steel rattling and rubble pattering, a smaller second jolt at 1.5 s, rolling off over about 4.5 s. The one big, scary moment, and it is over fast | `intro/sounds/quake.wav` |
| 🟡 | Lights out | the opening, as the power cuts | two dull heavy relay clacks and the lights' mains hum winding down from about 120 Hz, about 0.4 s | `intro/sounds/lights_off.wav` |
| 🟡 | Emergency lights | the opening, as the lights come back | one relay clack and the emergency circuit humming up from about 90 Hz to 130 Hz, lower and wearier than the checkpoint lamp | `intro/sounds/lights_on.wav` |
| 🟡 | Klaxon | the opening, once, as the beacon starts | a tired 80s diaphragm horn far up the shaft, one blast: a buzzy two-tone 'AAAHH-onk' (about 220 and 277 Hz, filtered soft) swelling in, holding about a second and sagging away. Urgent but warm, never a shrill siren | `intro/sounds/klaxon.wav` |
| 🟡 | Wrench | the opening's first moment, on each swing of the worker's wrench (silent under the title) | a quick dull run of ratchet clicks and a short muffled steel tunk, about 0.2 s, quieter than any gameplay sound | `intro/sounds/wrench.wav` |
| ⬜ | Rumble | an aftershock (a collapse event, with a light shake and dust) | room tone: a low rumble, 3 variants. Rare and faint in Reactor Core, more often and closer each section up, from below in the Loading Bay (`docs/GDD.md`, The collapsing factory) | |
| ⬜ | Siren | ambience | an 80s factory alarm: none in Reactor Core (only the quake's klaxon), one far away in Cooling and Ventilation, nearer and several at once in the Control Room, dying out in the Loading Bay | |
| ⬜ | Steel groan | ambience, Control Room and Loading Bay | the building under strain: a long low creak of steel, rare, never during the jetpack's frequent sounds | |
| ⬜ | Distant crash | debris falling in the background | muffled metal crash. In the Loading Bay a pallet or crate falls past: a short whoosh as it passes, then the crash far below a beat later, fainter | |
| ⬜ | Steam leak | Cooling and Ventilation, near the leaking pipe | machinery: a thin steady hiss, louder near it, like a fan | |
| ⬜ | Elevator jam | the Loading Bay's arrival | machinery: the hoist motor straining and slowing, a grinding screech and a jolt as the cabin stops short, a crackle of sparks, then the doors jerking open with a rattle and a clunk. Comic, not scary | |
| ⬜ | Jetpack dies | the ending, as he stands in the yard | the worn diesel's last breath: a few slowing putts, a cough and a clunk as it gives out for good. Stand-in: the small launch (`player/sounds/launch_small.wav`) | |
| ⬜ | Relief | the ending, as he kneels | the worker's voice, the same man as the wall zap: a long tired exhale through the removed mask, then a small breathless laugh | |
| ⬜ | Loading bay cave-in | the ending, behind the kneeling worker | a deep groan of steel, the roof giving way with a long rumbling crash inside the hall, a whoomph of dust out of the door. Stand-in: the opening's quake (`intro/sounds/quake.wav`) | |
| 🟡 | Canopy fall | the ending, in the cave-in | the dock's steel canopy torn off the wall: a groaning screech of bolts as it lets go, then a heavy, dull sheet-steel crash onto the rubble with a shivering rattle of corrugated sheet | `ending/sounds/canopy_fall.wav` |
| 🟡 | Chimney fall | the ending, far off on the horizon after the cave-in | distant and muffled across the yard: a dull crack as its base gives way, a low groan of masonry leaning over, then a deep far-off boom as it lands (on the sprite's last frames), a patter of bricks and a low rumble settling | `ending/sounds/chimney_fall.wav` |
| ⬜ | Near the surface | the Loading Bay's upper screens and the yard | room tone: the rumble and sirens fade as wind and birds come in, the clearest sign that the climb is nearly over | |

## Music

The music is made with Suno (outside the render pipeline below) and plays on the `Music` bus. Download a track's stems (or the whole track) into a folder in `art_source/audio/music/`, as WAVs (decode MP3 stems to WAV first) (out of git, they are large). A small settings file there says what the game gets from them: which stems go into each output at what level, and which stretch of the song loops; `python make_loop.py <file>.json` renders the outputs as Ogg Vorbis into the Godot project (a tenth of the size, for the web build), and `--find` suggests loop points where the music sounds most alike. The format is at the top of `make_loop.py`; `five_note.json` (one stretch of a song, two outputs from different stems: the title theme and the bed) is the example. Set each `.ogg`'s import Loop on.

**The score:** super minimal, so the ambience leads: in a retry game a tune with a hook wears out fast, and a beat fights the stop-and-go play (the player charges for uneven times, waits on a fan, fails, goes again; a steady pulse keeps going and the game always feels off it). So: **no drums, no felt tempo** anywhere in the score, everything in **B♭ minor**.

**One motif, told by its instruments.** A short melody of 4-5 notes, played freely and slowly so it needs no groove, its shape the game's one gesture: rising (the charge), a small leap and a settling fall (the launch, the landing). It is the whole score's thread:

| | Instruments | The motif |
|---|---|---|
| Title | the core: warm analog pad, deep sustained bass, soft FM electric piano | in full on the electric piano, once, then long space |
| Play | pad and bass only, under the factory (whose pitched sounds share the key) | only as rare phrases, cut from the title's electric piano |
| Ending | the synths and the factory drop out: a solo acoustic piano | in full, slower, ending on a major chord: the only time the score leaves the minor |

**The core, three instruments:** a warm analog polysynth pad (Juno-style, slow attack, chorus) for the harmony; a deep analog bass holding long low notes; and a soft, mellow FM electric piano (DX7-style) for the motif. The electric piano is the bridge: a keyboard instrument made by a machine inside the factory, the real piano outside it. Later additions stay optional and few: a slow quiet analog arpeggio as the Control Room's layer, perhaps a warm cello or string swell under the ending's last chord.

**Order of work:** the title theme first, since it fixes the motif, the key and the core's sound; everything else comes from it. The beds are its pad and bass stems; the phrases are its electric piano cut into few-second pieces; the ending is a Suno cover of it as a solo piano. Ask Suno for each instrument in its own role so its stem splitter keeps them apart (electric piano in the keyboard stem, pad in the synth stem, bass in the bass stem).

Suno prompt for the title theme (Style; Exclude styles; Lyrics with the structure tags; Instrumental on):

- **Style:** `instrumental, slow ambient 80s synth, B♭ minor, 70 BPM, free and spacious, warm Juno-60 analog pad with slow attack and chorus, deep sustained analog bass holding long low notes, soft mellow DX7 FM electric piano playing one short gentle five-note melody that rises and settles back down, long pauses between phrases, no drums, no percussion, no beat, lo-fi tape warmth, melancholic but hopeful, calm, minimal`
- **Exclude styles:** `drums, percussion, beat, arpeggiator, guitar, vocals, choir, orchestral, cinematic, build-up, EDM, lead synth solo`
- **Lyrics:** `[Intro: pad and bass only]` `[Theme: electric piano melody, sparse, slow]` `[Interlude: pad and bass only, very quiet]` `[Theme: electric piano melody, softer]` `[Outro: pad fades out]`

Generate several, pick the one whose melody is simplest and most hummable alone, then download its stems into `art_source/audio/music/`.

Two layers play during the climb (`shared/audio/game_music.gd`), both under the ambience, both on the sound board (`section_music_volume`, `music_phrase_volume`):

- **The bed:** each section's quiet loop (`Section.music`): background support, never the main attraction, no melody, no beat, no build-up. It runs the whole climb of its section and crossfades into the next section's. Beds of one song are layers cut from the same stems and the same stretch of it: the next starts where the last one is, so going up the song keeps its place and only changes a layer: the plan is the bass alone in Reactor Core (under the hum), the pad joining in Cooling and Ventilation, the arpeggio (if it comes) in the Control Room, and thinning again in the Loading Bay as wind takes over near the surface, leading into the ending's silence. A fail never touches it: retries keep the music going. It comes and goes, so it never wears out: after `music_bed_play_time` it fades slowly out (`music_bed_rest_fade_time`), keeps its place in the song while silent for `music_bed_rest_time`, then fades back in; a new section always brings it back.
- **Phrases:** short pieces of the motif (a few seconds each, `GameMusic.phrases`, cut from the title theme's electric piano), heard rarely: a moment after a checkpoint lights, after a section's title card, or on their own after a random 90-180 s (`music_phrase_min_gap`, `music_phrase_max_gap`), never sooner than the shortest gap after the last, never the same one twice in a row. A phrase can fall in the bed's rest, alone over the factory: that is fine.

| Status | Track | Plays when | Character | File |
|:---:|---|---|---|---|
| 🟡 | Title theme | the title screen, from its first click (browsers block audio until then); fades in with the title and out when the climb begins | The core's first piece (Suno, 'Five-Note Melody', B♭ minor, 69 BPM, no drums): the pad with the FM electric piano a little under it, 32 bars (111 s) looped on the bar. Aimed at (see the score): the motif once on the electric piano, then 20-30 s of pad and bass over the distant factory before it may come back, mixed under the factory's hum. This take's electric piano plays all through, chords and running lines, not a sparse motif with long pauses; its bass lasts only the first 70 s, so it stays out. Earlier, a bouncy comic chiptune theme and a mellow 80s synth loop were tried and cut | `ui/title/sounds/title_theme.ogg` (`art_source/audio/music/five_note.json`) |
| 🟡 | Section beds | during play, one per section (`Section.music`) | the title theme's pad alone (its synth stem), the same 32 bars, so it is the same song with the melody taken out: no melody, no beat; the same bed in every section for now, a layer per section to come (see the bed). Before it: an older main theme's keyboard and drums, whose beat fought the play | `shared/audio/music/main_bed.ogg` (`art_source/audio/music/five_note.json`) |
| ⬜ | Phrases | now and then during play (`GameMusic.phrases`) | three or four few-second pieces of the motif, cut from the new title theme's electric piano stem | |
| 🟡 | Ending | the yard, after the cave-in and a silence, as the camera rises (`ending/yard.gd`) | Suno 'JetGoEnd', a solo piano cover of the five-note piece: its last phrase only, played once, from the breath before it, an F major chord resolving onto a long open B♭ fifth that rings under the end card. The yard starts it 0.5 s before the rise and the rise lasts 14 s, so the B♭ lands as the card comes in. Aimed at: the motif plain and sparse, ending on B♭ major; this take plays fuller and has no major chord anywhere, so its open fifth (neither major nor minor) is the landing. On its own slider, `ending_music_volume` | `ending/sounds/ending_music.ogg` (`art_source/audio/music/ending.json`, a `cut`) |

## Making and changing a sound

Each sound is a small settings file in `art_source/audio/sfx/<name>.json`. It holds a `brief` (what the sound should be, in a sound designer's words), names the output file inside the Godot project and holds one or more layers, each with an optional delay and mix level: an sfxr sound, a short melody played on an sfxr instrument, a "swoosh" (smooth filtered air), a "crackle" (random clicks: sparks or fire), "zaps" (irregular bursts of crunchy noise: electric shocks) or a "voice" (a formant-synthesized voice gliding between vowels, for the worker's grunts and yells). Any layer can pulse with a `tremolo`. `loop_seconds` makes a seamless loop (set its import Loop Mode to Forward). The format is documented at the top of `render.mjs`.

1. Edit the JSON. Each `sfxr` or `instrument` block uses the same 0-1 slider values as [sfxr.me](https://sfxr.me), so it can be pasted there to audition and tweak by ear.
2. Render from `art_source/audio/` (first time: `npm install`):
   `npm run render` for all sounds, or `npm run render -- <name>` for one.
3. Godot reimports the `.wav` when the editor regains focus.

Rendering is deterministic: an unchanged settings file gives an identical `.wav`. The script reports length, loudness, time to peak and brightness (spectral centroid, share above 6 kHz) for each sound. Every sound is normalized to the same peak; loudness in the game is set on the sound board: the **Audio** group of `game/shared/tuning/tuning.tres`, one level (dB) per sound, which the F1 tuning panel shows as sliders while playing (heard at once; Save writes the file). A new sound gets its slider there, never a fixed `volume_db`. Route players through the `Music` and `SFX` buses (`game/default_bus_layout.tres`): the player's settings turn those whole buses up and down and mute the `Master` bus (`autoload/game_settings.gd`), so never set a bus volume anywhere else. The worker's sounds are played by `player/player_sfx.gd`, the climb's moments (checkpoint, level complete, section title) by `shared/audio/game_sfx.gd`, and the elevator's by `elevator/elevator.gd`; the menus' by `ui/menu/menu_panel.gd` and `ui/pause/pause_menu.gd`.

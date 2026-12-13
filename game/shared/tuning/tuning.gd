class_name Tuning
extends Resource
## All balance numbers in one place (see CLAUDE.md). Gameplay code reads the
## shared instance through Tuning.current(), so a live tuning panel can edit
## values at runtime and every reader sees the change on its next frame.
## Per-level values (the thrust multiplier) live on the level scenes.
##
## The variables have no defaults on purpose: Godot only writes values that
## differ from the script default, so with defaults here a Save could leave
## tuning.tres without numbers. tuning.tres is the single source of truth.

const PATH := "res://shared/tuning/tuning.tres"

static var _current: Tuning

@export_group("Charge")
## Seconds of holding `jet` to go from empty to full charge.
@export_range(0.2, 5.0, 0.05, "suffix:s") var charge_time: float
## How fast launch power (the meter) fills at the start of a charge, relative
## to an even fill (1). Reach grows with the square of the power, so above 1
## the reach spreads evenly over the hold; a click stays a tiny nudge.
@export_range(0.0, 3.0, 0.05, "suffix:x") var charge_start_rate: float
## How fast launch power fills at the top of a charge, relative to an even
## fill. Above 1 the top rushes past and long jumps get much harder to time
## than short ones.
@export_range(0.0, 3.0, 0.05, "suffix:x") var charge_top_rate: float
## Seconds a release must last before the jetpack launches. A re-press within
## it continues the charge, so a chattering mouse switch cannot cut a hold
## short. Charge and aim are taken from the moment of release.
@export_range(0.0, 0.3, 0.01, "suffix:s") var debounce_time: float
## Seconds the worker must stand after a landing (or a restart) before a press
## can start a charge. A press made earlier, in the air included, is ignored
## until released and pressed again, so a click aimed at the landing moment
## never fires a stray tiny jump.
@export_range(0.0, 0.5, 0.01, "suffix:s") var land_settle_time: float
## Seconds past full during which the jetpack shows no warning yet. Past full
## the power already falls back (the jetpack sputters, see
## Player.charge_ratio), so full power is a peak to time.
@export_range(0.0, 2.0, 0.05, "suffix:s") var grace_time: float
## Seconds past full after which the jetpack explodes (a fail).
@export_range(0.1, 5.0, 0.05, "suffix:s") var explode_time: float

@export_group("Aim")
## Lowest launch angle the mouse can aim, in degrees counterclockwise from
## horizontal-right. 0 is level right, -90 straight down on the right side.
@export_range(-90.0, 90.0, 1.0, "suffix:°") var min_aim_angle_deg: float
## Highest launch angle the mouse can aim. 180 is level left, 270 straight
## down on the left side. -90 to 270 is the full circle.
@export_range(90.0, 270.0, 1.0, "suffix:°") var max_aim_angle_deg: float

@export_group("Flight")
## Launch speed at full charge with a x1.0 level multiplier. Sets the reach
## of a full jump: straight up it rises base_thrust² / (2 x gravity), and it
## must stay inside the view above the feet (see view_below_feet), so a jump
## at x1.0 never hits anything the player could not see.
@export_range(10.0, 2000.0, 5.0, "suffix:px/s") var base_thrust: float
## Downward acceleration during flight.
@export_range(10.0, 3000.0, 10.0, "suffix:px/s²") var gravity: float
## Slowdown of a skid, the slide after a burst aimed level or into the ground
## short of full (more power skids farther; once the charge has reached full
## it is a slam).
@export_range(0.0, 5000.0, 10.0, "suffix:px/s²") var skid_friction: float
## Share of the speed the worker keeps when bouncing off a platform's side or
## underside (a skid bounces off a side too). Low, so a bounce knocks them
## back and they fall.
@export_range(0.0, 1.0, 0.05) var bounce_keep: float

@export_group("Wind")
## Push of a weak fan's stream on a flight through it, as a share of
## gravity, the same at every thrust multiplier (see docs/GDD.md, Fans): it
## nudges a jump. Always below 1, so an updraft only slows the fall and every
## flight comes back down (a stream stronger than gravity would hold the
## worker in the air for good).
@export_range(0.0, 0.95, 0.01) var fan_weak_lift: float
## Push of a strong fan's stream, as a share of gravity: it makes or breaks a
## jump. Below 1 for the same reason.
@export_range(0.0, 0.95, 0.01) var fan_strong_lift: float

@export_group("Landing")
## How close to a drop a stop counts as a near miss, in pixels from the
## worker's middle to the platform's edge (or past it): landing or skidding to
## a stop there, he teeters, arms windmilling, before he steadies. Only for
## show: it never changes a jump.
@export_range(0.0, 8.0, 1.0, "suffix:px") var teeter_edge_distance: float
## Seconds he teeters before he steadies into idle. A charge cuts it short.
@export_range(0.0, 3.0, 0.05, "suffix:s") var teeter_time: float

@export_group("Crumbling platforms")
## Seconds a crumbling platform holds after the worker lands on it, then it
## breaks and he drops (see docs/GDD.md, Crumbling platforms). Longer than a
## full charge plus the release debounce and the settle time, so every jump
## can still be made from it (a test checks it).
@export_range(0.5, 4.0, 0.05, "suffix:s") var crumble_time: float
## Seconds a broken crumbling platform stays gone before it is back (later
## while the worker is where it would be).
@export_range(0.5, 10.0, 0.1, "suffix:s") var crumble_return_time: float

@export_group("Ending")
## Seconds the camera takes to pan from the shaft to the yard (ending/yard.gd)
## as the worker walks out through the dock door.
@export_range(0.5, 10.0, 0.1, "suffix:s") var ending_pan_time: float
## Seconds the ending's card stays, between its fades, before the climb
## starts over.
@export_range(1.0, 20.0, 0.5, "suffix:s") var ending_time: float

@export_group("Rules")
## Seconds between a fail and the level restart (the fail animation slot).
## Short, so failing and trying again stays snappy.
@export_range(0.0, 3.0, 0.05, "suffix:s") var restart_delay: float
## Seconds between a jetpack explosion and the restart: longer than
## restart_delay, because the blast happens on the spot and its animation
## (player/sprites/worker_explode.png) needs the time to read. A fall has
## already shown its plunge before the fail.
@export_range(0.0, 3.0, 0.05, "suffix:s") var explode_restart_delay: float
## Seconds between a wall splat and the restart: the zapped worker sticks to
## the fence for PlayerFx.ZAP_STICK_TIME, then drops off it burning
## (player/sprites/worker_zap.png) and leaves the screen in about 1.1 s from
## the top of a level. Long enough to see him go, short enough that a fail
## never holds up play.
@export_range(0.0, 3.0, 0.05, "suffix:s") var wall_restart_delay: float
## Seconds between a slam (a full-power burst into the floor) and the
## restart: he is slammed down, shoots off the platform and is blasted down
## out of the screen by his own jetpack (PlayerFx), out of view in about 1 s
## from the widest platform at the top of a level.
@export_range(0.0, 3.0, 0.05, "suffix:s") var slam_restart_delay: float
## Seconds between a slam toward an electric fence (too close to drop past)
## and the restart: he slides into the fence and the wall splat plays out, so
## about wall_restart_delay plus the slide.
@export_range(0.0, 3.0, 0.05, "suffix:s") var slam_fence_restart_delay: float
## Seconds between falling into the reactor's pool and the restart: he sinks
## with a splash, the pool flares, and his hard hat bobs up to the surface
## (Reactor), which needs the time to read.
@export_range(0.0, 3.0, 0.05, "suffix:s") var reactor_restart_delay: float
## Seconds the worker stands still on a checkpoint (or on a platform of
## another screen) before that screen's gauge takes over, so the landing reads
## clearly.
@export_range(0.0, 2.0, 0.05, "suffix:s") var level_clear_delay: float
## Seconds of the fade out and of the fade in between two sections, after
## the elevator has left.
@export_range(0.0, 2.0, 0.05, "suffix:s") var section_fade_time: float
## Seconds the section's name card stays fully shown at the top of the screen
## when a section starts, between its fades.
@export_range(0.0, 6.0, 0.1, "suffix:s") var section_title_time: float
## Seconds the section's name card takes to fade in, and again to fade out.
@export_range(0.0, 2.0, 0.05, "suffix:s") var section_title_fade_time: float
## Seconds the controls hint on the first screen takes to fade in when the
## game starts, and again to fade out after the first launch.
@export_range(0.0, 2.0, 0.05, "suffix:s") var controls_hint_fade_time: float
## Seconds the try counter's wheels take to roll to the next number after a
## fail (they overshoot a little and settle, like a real drum).
@export_range(0.05, 1.0, 0.05, "suffix:s") var try_counter_roll_time: float
## Seconds the thrust gauge's drums spin from one multiplier to the next,
## through every number between, before they drop into place with a clunk.
@export_range(0.05, 1.5, 0.05, "suffix:s") var gauge_roll_time: float
## How fast the worker walks into and out of the section elevator. 40 keeps
## his boots planted: the walk animation moves them 2.5 px a frame at 16 FPS.
@export_range(10.0, 200.0, 5.0, "suffix:px/s") var elevator_walk_speed: float
## Seconds the elevator doors take to shut behind him.
@export_range(0.0, 2.0, 0.05, "suffix:s") var elevator_door_time: float
## Seconds the elevator takes to rise out of view.
@export_range(0.1, 4.0, 0.05, "suffix:s") var elevator_rise_time: float

@export_group("Camera")
## Pixels of the view below a standing worker's feet: after every landing the
## camera pans so his feet sit this high above the bottom of the view. The
## rest of the view, above him, is where his jumps go. The bottom edge is the
## fall line of his next jump.
@export_range(16.0, 200.0, 4.0, "suffix:px") var view_below_feet: float
## Seconds the camera takes to frame the worker after a landing.
@export_range(0.05, 2.0, 0.05, "suffix:s") var camera_pan_time: float
## Pixels kept between the worker's head and the top of the view while a
## flight rises past it: the camera rises with him, so whatever he hits is on
## screen.
@export_range(0.0, 120.0, 4.0, "suffix:px") var camera_top_margin: float

@export_group("Audio")
## Each sound's loudest level in dB, on the SFX bus (music on the Music
## bus): the sound board for playtesting (docs/AUDIO.md, the mix). Read when
## a sound plays and every frame for the loops and music, so a change is heard
## at once. Sounds that vary (a softer launch, a lighter landing) go quieter
## from here.
## The charge loop's rev while `jet` is held.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var charge_volume: float
## The launch at full power.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var launch_volume: float
## The thrust roar at full strength.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var thrust_volume: float
## The hardest landing.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var land_volume: float
## The hardest bonk off a platform's side or underside.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var bonk_volume: float
## The fall fail.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var fall_volume: float
## The slam fail's explosion.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var explode_volume: float
## The wall fail's electric jolt, and the worker's yell over it.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var wall_zap_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var wall_voice_volume: float
## The reactor's hum right by the pool, and its splash.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var reactor_hum_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var reactor_plunge_volume: float
## A fan's air in or right by its stream: a small duct fan (weak), a strong
## duct fan and the big wall vent (both the rumbling loop).
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var fan_weak_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var fan_strong_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var fan_wall_vent_volume: float
## A rail cart's rumble while it slides, and its clunk at the end stop.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var cart_roll_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var cart_stop_volume: float
## A crumbling platform breaking away.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var crumble_break_volume: float
## The worker teetering on an edge after a near miss.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var teeter_volume: float
## The slam fail's thud and skid (the roar and plunge after it have their own).
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var slam_volume: float
## A checkpoint post's lamp lighting up.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var checkpoint_volume: float
## The jingle on reaching a section's top.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var level_complete_volume: float
## The elevator: its doors, the hoist motor while it rides, the arrival thunk.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var elevator_doors_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var elevator_motor_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var elevator_arrive_volume: float
## The menus: the lit lamp moving, a button pushed (a choice), a button let
## go (Esc, back), and the big switch as the pause menu opens.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var menu_move_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var menu_select_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var menu_back_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var pause_volume: float
## The try counter's wheels ratcheting to the next number after a fail.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var try_counter_volume: float
## The thrust gauge's drums rolling to a new multiplier: a tick as each
## number passes, the clunk as they drop into place.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var gauge_tick_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var gauge_clunk_volume: float
## The intro: the quake's jolt and rumble (the one big scary moment), the
## relays cutting the lights and the emergency lights coming on, the klaxon,
## and the worker's wrench on the valve.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var quake_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var intro_lights_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var klaxon_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var wrench_volume: float
## The ending: the dock's canopy crashing down in the cave-in, and the
## factory's chimney falling far off on the horizon.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var canopy_fall_volume: float
## The ending: his jetpack toppling over onto the asphalt.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var jetpack_drop_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var chimney_fall_volume: float
## The title theme, on the Music bus.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var title_theme_volume: float
## The ending's piano, on the Music bus.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var ending_music_volume: float
## How long music takes to fade in or out.
@export_range(0.0, 5.0, 0.1, "suffix:s") var music_fade_time: float
## A section's music bed, under the ambience, and the title theme's phrases
## heard now and then over it, on the Music bus.
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var section_music_volume: float
@export_range(-40.0, 0.0, 0.5, "suffix:dB") var music_phrase_volume: float
## The shortest and longest wait between two phrases; a checkpoint or a new
## section brings the next one sooner, but never sooner than the shortest.
@export_range(10.0, 600.0, 5.0, "suffix:s") var music_phrase_min_gap: float
@export_range(10.0, 600.0, 5.0, "suffix:s") var music_phrase_max_gap: float
## The bed comes and goes: it plays this long, fades out over the rest fade,
## stays silent for the rest time, then fades back in. A new section always
## brings it back. A rest time of 0 never rests.
@export_range(10.0, 600.0, 5.0, "suffix:s") var music_bed_play_time: float
@export_range(0.0, 300.0, 5.0, "suffix:s") var music_bed_rest_time: float
@export_range(0.5, 20.0, 0.5, "suffix:s") var music_bed_rest_fade_time: float


## The shared tuning instance every gameplay script reads.
static func current() -> Tuning:
	if _current == null:
		_current = load(PATH)
	return _current

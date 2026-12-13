# Lamps

The emergency lamps hanging under the platforms (`docs/ART.md`, section 5, Lamps). In the game: `game/lamp/sprites/<name>.png`, placed as `HangingLamp` nodes (`game/lamp/hanging_lamp.gd`) in the level scenes. Their light is drawn in code; only the fixtures are PixelLab art.

## How they were made (2026-12-13)

PixelLab `create_1_direction_object`, view `sidescroller`, 10 generations, 64 candidates (`raw/reactor_core/frame_0..63.png`), with a 32 px crop of a catwalk's underside and the wall as the style image (`raw/style32_reactor_core.png`).

- Object: `09946c8f-dade-4932-8f86-4049753aae9d` (left in review: no frames selected or dismissed).
- Palette: `181425 262b44 3a4466 5a6988 8b9bb4 3e2731 733e39 be4a2f f77622 feae34 fee761`.
- Description: "small caged amber emergency lamp hanging under a steel catwalk in a 1980s nuclear plant's reactor shaft, side view, a dark steel bulkhead lamp with a wire cage over a glowing amber glass dome, flat shading 2-3 tones, 1 px dark outline, lit from the top left, chunky grimy 80s industrial, sized to scale for a worker 48 px tall". Item descriptions: "caged amber bulkhead lamp hanging on a short steel conduit, glass dome facing down"; "caged amber emergency lamp on a short chain, round wire cage"; "flat steel lamp housing with a caged amber bulb underneath, bolted to a bracket"; "amber emergency lamp with a rusty steel shade and a wire guard"; "small rotating-style amber beacon lamp mounted upside down on a bracket"; "caged amber pendant lamp on a cable, conical steel shade"; "rectangular steel emergency light box with an amber lens on its underside"; "caged amber bulb in a heavy cast steel fitting with bolts".

Picks, each cropped to its opaque pixels and nothing else (both are palette-clean with binary alpha as generated):

| Sprite | Candidate | Size |
|---|---|---|
| `shade_lamp.png` | 28: a conical steel shade on a bent conduit | 18x27 |
| `cage_lamp.png` | 24: a caged amber bulkhead lamp on a chain | 16x27 |
| `clamp_lamp.png` | 47: a bulb under a clamp, hung under the Cooling and Ventilation's pipes | 20x24 |
| `ceiling_lamp.png` | 45: a small caged ceiling lamp, for the Control Room | 14x12 |
| `high_bay_lamp.png` | 2: a wide high-bay lamp, for the Loading Bay | 26x23 |

The last three came from the same Reactor Core call (added 2026-12-13): no new generations. Each section's wall and light colors are in `docs/ART.md` (5, Lamps).

## The light

Not generated: `HangingLamp.masks` draws it as two masks around the bulb, a small hot spot and a wider dim pool with dithered edges, a cone (most fixtures) or all round (the cage). The lamp's `wall` picks the colors for the wall behind it. `PaletteLight` (`game/shared/light/`) turns every pixel under a mask into its lit Endesga 32 color. An amber ring between the two tiers was tried and dropped: on the wall's steel the amber map gives rust `733e39`, the drips' color, and the light read as a stain.

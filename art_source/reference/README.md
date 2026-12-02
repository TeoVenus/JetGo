# Reference art

Drop reference images here before an asset is generated. Claude looks in the asset's folder and uses what it finds as a guide for PixelLab. Nothing here goes into the game.

Any image format and size works (PNG, JPG, WEBP; concept art, sketches, screenshots of other games, photos). Name files so the role is clear, for example `worker_concept_side.png` or `mood_reactor_hall.jpg`. A short `notes.md` next to the images can say what to take from each one ("the hat shape from this, the colors from that").

| Folder         | Asset (see `docs/ART.md`)                            | Useful references                                                                        |
| -------------- | ---------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| `worker/`      | The player: the reactor worker with his jetpack (first) | Concept art of the worker, ideally a side view facing right; the jetpack on its own; poses (crouch, flying, falling) |
| `platforms/`   | Catwalk, machine block, start and exit platforms     | Grates, catwalks, riveted steel, the exit hatch or sign                                  |
| `walls/`       | Electrified screen walls and warning signs           | Electric fences, live cables, 80s warning signs                                          |
| `backgrounds/` | Reactor Core (and later sections) background layers  | Reactor halls, control rooms, cooling towers, the blue reactor glow                     |
| `effects/`     | Thrust flame, dust, explosion, sparks, debris        | Pixel-art effects you like                                                               |
| `ui/`          | Gauge with 7-segment digits, charge meter, HUD, menus | 80s control panels, 7-segment displays                                                  |
| `style/`       | The whole game's look                                | Pixel-art games or screenshots whose style you want; mood boards                         |

## How the references are used

- **Concept art** (any size, a drawing or painting): PixelLab designs the character or object from it. It keeps the look, not the pose or size.
- **Pixel-art style reference** (a small sprite, at most the asset's size, e.g. 48x64 for the worker): PixelLab copies its pixel style, outline and shading.
- Every result still has to pass the art brief's checks (`docs/ART_BRIEF.md`: Endesga 32 palette, size, outline and light rules) before it goes into the game.

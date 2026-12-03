# Reactor Core electric fence

The left and right screen walls of the Reactor Core section: a 16x32 fence tile, a 4-frame arc overlay and two warning signs. All files in `game/wall/sprites/`, built by `fence_reactor.py` and `warning_signs.py` in this folder.

## Design concept (PixelLab)

`create_image_pro`, 64x128, opaque, Endesga 32 hazard and steel colors (`181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc ffffff 3e2731 733e39 a22633 e43b44 ff0044`), 4 candidates, job `4b3b71ae-9580-48f0-a381-08c9bbcf2e3b`: `fence_reactor_concept_pixellab.png`. Taken from it: riveted dark steel posts, chain-link mesh, red and white hazard stripes, white ceramic insulators, white arcs with a red edge.

Prompt: "Side-view 2D platformer pixel art, close-up of a heavy electrified containment fence in a 1980s nuclear reactor, seen straight on, filling the whole canvas edge to edge, dark background. Thick riveted dark steel vertical posts, heavy horizontal steel crossbars, a dense diamond chain-link wire mesh between them, chunky white ceramic insulators on the posts, a red and white striped hazard panel and a small red lightning-bolt high-voltage warning sign bolted on. The fence is live: jagged bright white electric arcs with red glow jump between the insulators and crackle across the mesh, small white sparks flying off. Deadly, grimy, chunky 80s industrial, comic arcade style. Dark steel blues and greys, red hazard accents, 1 px dark purple-black outline, light from the top left, flat shading 2-3 tones, crisp hard pixels, no anti-aliasing, no dithering, no text."

A first try at the exact 16x32 tile size (job `e602a3b8-be2d-4f49-880a-aa3564ff9a0b`, 64 candidates) gave ladders and doors on a pale background: too small for the model. So the tile is drawn in code (`fence_reactor.py`) from the concept.

## Tile

16x32, drawn by `fence_reactor.py`. Left wall from the screen edge inward: steel post (x 0-4) with hazard stripes (rows 4-17) and rivets, chain-link mesh (x 6-12), the live red busbar on the play side (x 14-15). A crossbar and a white insulator hold the busbar at rows 22-29. The right tile is mirrored with the light kept top left.

## Arcs (PixelLab VFX)

Made in PixelLab's `vfx_workbench` (free), saved to My effects as "Reactor fence arcs" (effect `30b0436f-84c4-48f7-b318-2c684d3aa39e`, last step `c1e8c7bb-7d79-40e1-86d4-a47407e1a769`). Built around the fence tiled three times, shifted so an insulator sits at y 0, 32, 64 and 96: three `bolt` layers run insulator to insulator along the busbar, two jump from the busbar to the post, and two small spark bursts spit out of the insulators into the room. Ramp `a22633 e43b44 ffffff`, no outline, 4 frames, loop, `flicker` 1 so each bolt is a new shape every frame, each bolt lit in its own quarter of the loop.

Export: `fence_reactor_arcs_pixellab.png` (the game pack's `whole.png`, 2x2 frames of 16x94 cropped to the effect). `fence_reactor.py` puts each frame back on its 20x96 canvas and writes the left and right sheets (4 frames of 20x96). Frame row 0 lies on tile row 26 and the sheet repeats every 96 px; frame x 16-19 (mirrored on the right) is where sparks spit up to 4 px into the room.

## Warning signs (PixelLab, redrawn)

`create_image_pro`, 16x16, transparent, 64 candidates each, colors `181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc ffffff a22633 e43b44`: high voltage (job `20e90397-dc29-4b54-b9cd-db63a52ee81f`, candidate 24 picked) and skull (job `4c2ff6e0-78c2-403b-ad20-999cc114ea66`, candidate 32 picked), in `warning_signs_pixellab.png`. Right designs but muddy edges at 16 px, so `warning_signs.py` redraws them clean at 12x12.

Prompts: "A tiny 16x16 pixel art high voltage warning sign bolted onto a fence, seen straight on, filling the canvas: a square white enamel metal plate with a thick red border and a bold red zigzag lightning bolt in the middle, two tiny dark rivets, slightly dented and grimy, 1980s industrial safety sign. 1 px dark purple-black outline around the plate, light from the top left, flat shading, crisp hard pixels, no anti-aliasing, no text, transparent background." The skull sign: the same with "a square red metal plate with a white border and a bold white cartoon skull with crossed bones in the middle ... comic not scary".

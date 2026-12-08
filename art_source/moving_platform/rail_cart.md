# Rail cart (moving platforms)

Every moving platform is a small motorized rail cart, drawn in code by `game/moving_platform/cart_art.gd` at exactly the size of its hitbox (all are 24 px tall, 32 to 80 px wide). The look comes from a PixelLab concept; the code rebuilds it so every width is laid out whole. Before it, the moving platforms were the greybox catwalk on a rail through their middle.

## Concept (PixelLab)

- Tool: `create_image_pro`, 128x128, transparent, 10 generations, 4 candidates (the kept one is `carriage_concept_1.png`; all four are shown on the three Control Room walls in `carriage_concepts_on_walls.png`). Candidate 1 picked by the user: a bright diamond tread deck that reads as "stand here" and looks nothing like the raised floor's tiles, a plain riveted body and two big wheels; the simplest silhouette, so it holds at 32x24. 2 was a closed box van, 3 an open motor frame (muddy when small), 4 a ribbed mine cart (too Reactor Core).
- Job / image id: `16e8ebdd-fe20-4ac9-a753-dad3b12ad55e` (asset `199fd0ce-5b81-5337-8250-c8340002034a`).
- Palette: `181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc 3e2731 733e39`.
- Style image: `carriage_style.png`, a 128x128 crop of the game (the worker on a raised floor section over the Offices wall), `style_copy` outline, detail, shading.
- Prompt:

> 16-bit pixel art, exact side view, a game platform for a 2D platformer on a transparent background: a small motorized rail shuttle cart that slides back and forth along a horizontal steel rail in a 1980s nuclear plant control room, seen exactly from the side, 96 px wide and 32 px tall, centered on the canvas. A thick dark steel rail runs straight across the whole canvas from the left edge to the right edge, behind the cart, through the middle of its height. On top of the cart, a flat steel deck plate with a diamond tread pattern, 4 px thick, its very top edge the brightest line of the whole image (this is where the player stands). Under the deck, a boxy dark steel chassis that wraps around the rail, with two big round grooved wheels near each end gripping the rail (hubs with bolts), a small motor housing with vent slots in the middle between them, a few rivets along the edges and a little rust at the bottom corners. Both ends of the cart square with bumper blocks. The cart fills its rectangle edge to edge, nothing above the deck, no legs, no people. Chunky, a little grimy, lit from the top left, flat shading with 2-3 tones per material, no outline, no dithering, no text, no red, no green, no lit lamps.

All four candidates put the cart on top of the rail instead of around it, so the rail moved from the platform's middle to under its wheels.

## In code

- No outline (the concept copied the worker's; platforms have none), and the body one step darker than in the concept (`5a6988`, not `8b9bb4`), so only the deck's top row is the brightest thing.
- Deck: a `c0cbdc` top row, a `8b9bb4` tread with raised diamonds (`c0cbdc` over `5a6988`, every 4 px, rows offset), a `5a6988` lip; the left end lit, the right in shade.
- Body: inset 3 px from each end, a `262b44` shadow under the deck, lit left side, shaded right side and bottom, panel seams about every 20 px, evenly spaced, rivets, a little rust low in the corners.
- Bumpers: 3x5 blocks filling the inset at each end, at the body's middle.
- Wheels: a hand-drawn 10x10 pattern (`WHEEL_PIXELS`): a `181425` tire, a steel rim lit top left, a `262b44` groove, a `5a6988` hub with a `c0cbdc` cap. Drawn as circles they read as grey blobs at this size. A `c0cbdc` mark in the groove steps a quarter turn every 8 px rolled (`wheel_mark`), so the wheels turn with the cart and stop when it waits.
- Motor grille: between the wheels where there is room (not on 32 px carts), a steel box with dark slots.
- Rail: its top 2 px above the cart's bottom (`RAIL_RISE`), so the wheels sit in it; end stops 4x8.

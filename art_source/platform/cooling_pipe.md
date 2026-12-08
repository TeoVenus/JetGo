# Coolant pipe platform (Cooling and Ventilation)

Every Cooling and Ventilation platform is a big steel coolant pipe, drawn in code by `game/platform/pipe_art.gd` (a platform with `style` Pipe). The look comes from a PixelLab concept; the code rebuilds it so any length and thickness is lit the same way.

## Reference

`art_source/reference/platforms/cooling_pipes_photo.png`: the user's water-cooled PC (thick tubes with smooth 90 degree bends, chrome fittings, glowing coolant). The user chose an opaque steel pipe with the coolant seen through glass windows, and, after a first try with elbows running up or down into the wall read as solid pipe, every pipe drawn exactly the size of its hitbox, its ends turning into the wall behind.

## Concept (PixelLab)

- Tool: `create_image_pro`, 128x128, transparent, 10 generations, 4 candidates; the user picked candidate 3 (`cooling_pipe_concept_3.png`, the others were removed) (clean steel, chrome flanges with bolts, a wide window with bubbles).
- Job / image id: `1eb4e02c-662b-48a0-927f-41ad3f01e0a9` (asset `c6e647b8-87c9-5244-b269-95866bc65b64`).
- Palette: `181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc ffffff 3e2731 733e39 b86f50 124e89 0099db 2ce8f5`.
- Reference image: the photo above (512x384), usage "the look of the cooling tubes: thick tubes with smooth 90 degree bends, chrome fittings, glowing cyan coolant (take shapes and mood, not its purple colors)".
- Style image: the plain Reactor Core wall tile with a piece of the catwalk on it, `style_copy` outline, detail, shading.
- Prompt:

> 16-bit pixel art, side view, a big industrial water cooling pipe for a 2D platformer, on a transparent background. A thick horizontal steel pipe exactly 32 px tall runs across the middle of the canvas. At its left end it bends 90 degrees upward in a smooth elbow and runs straight up off the top edge of the canvas; at its right end it bends 90 degrees downward in a smooth elbow and runs straight down off the bottom edge. Opaque brushed steel tube, round cylinder shading lit from the top left: a pale bright highlight line along the very top edge of the horizontal pipe (the brightest part), mid grey-blue body, dark underside. Heavy chrome flange rings with small bolts where the elbows join the straight pipe. In the middle of the horizontal pipe, one short glass sight window showing glowing cyan coolant liquid with a few small bubbles inside, framed by steel bands. The vertical runs beyond the elbows are one value step darker, fading into the background. Chunky, grimy 1980s industrial plant, a few short rust streaks, flat shading 2-3 tones per material, no outline, no dithering, no text.

## In code

The concept's verticals came back lit from the right, it has a dark outline (platforms have none) and its pipe is a fixed 26 px, so it is not cut up. `pipe_art.gd` takes from it the steel ramp, the flanges and the window, and shades each pixel from the round surface's direction under a light from the top left:

- Steel `262b44 3a4466 5a6988 8b9bb4 c0cbdc`, the whole pipe inside the platform's rectangle.
- Elbows: at both ends the pipe turns away from the viewer into the wall in about a third of its thickness (6 to 14 px), welded from 30 degree segments each lit as one piece, with a seam two steps darker between them; the outer side rounds off by half the elbow's length at the top and bottom edge. The last segment is a step darker, the wall's shade, with a `181425` gap where it goes in.
- Wall plates: a round steel plate on the wall behind each end, centered on where the elbow goes in, `5a6988` with a 1 px `181425` outline, a bevel lit at the top left (`8b9bb4`, `3a4466` at the bottom right) and `262b44` bolts every 45 degrees; its rim shows 4 px around the pipe. Drawn behind everything but the wall. Picked by the user over a dark mouth alone, a chrome rim at the tip and a shadow on the wall, which all still read as a tank's end.
- Flanges: a ring one step brighter with dark seams and a bolt on each side, where each elbow joins the straight pipe and around the window.
- Window: `2ce8f5` surface line, `0099db` coolant, `124e89` at the bottom, `181425` frame lines; bubbles drawn by `platform.gd` rise at 10 FPS.

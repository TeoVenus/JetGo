"""Builds game/ending/sprites/sky_plume.png: the smoke plume over the ruins
in the yard's sky, moving (art_source/ending/sky_life.md, The plume). A loop of
FRAMES frames of the plume's patch of game/levels/backgrounds/surface.png
(CROP), in rows of COLUMNS: inside the plume (PLUME, feathered) each row of
pixels slides sideways in slow waves that travel up the column, wider toward
its top, so the smoke sways and seems to rise. Only whole pixels of the sky's
own art move, nothing is redrawn. A frame keeps only the pixels that differ
from the sky (the rest transparent), so it lies over the sky in place.

Usage, from the repository root:
    python art_source/ending/build_plume.py
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SKY = ROOT / "game" / "levels" / "backgrounds" / "surface.png"
OUT = ROOT / "game" / "ending" / "sprites" / "sky_plume.png"

# The plume's patch of the sky: left, top, right, bottom.
CROP = (0, 88, 168, 304)
# The plume's outline in the patch, the buildings under it left out.
PLUME = [(0, 10), (24, 10), (38, 28), (62, 42), (88, 58), (104, 74), (116, 94), (126, 116),
         (138, 140), (150, 160), (152, 166), (66, 166), (64, 140),
         (40, 132), (0, 124)]
# How far the mask's edge fades, px.
FEATHER = 4
FRAMES = 32
COLUMNS = 8
# The waves: px from crest to crest, and the sway at the bottom and top of
# the plume, px.
WAVELENGTH = 26.0
SWAY_BOTTOM = 0.6
SWAY_TOP = 2.2
BOTTOM_Y = 166
TOP_Y = 10


def weights(size: tuple[int, int]) -> Image.Image:
    """The plume's mask, 0-255, feathered at its edge."""
    mask = Image.new("L", size)
    ImageDraw.Draw(mask).polygon(PLUME, fill=255)
    return mask.filter(ImageFilter.BoxBlur(FEATHER))


def frame(sky: Image.Image, mask: Image.Image, t: float) -> Image.Image:
    """The patch at time t (0..1 over the loop), only its moved pixels."""
    w, h = sky.size
    src = sky.load()
    m = mask.load()
    out = Image.new("RGBA", (w, h))
    dst = out.load()
    for y in range(h):
        up = min(max((BOTTOM_Y - y) / (BOTTOM_Y - TOP_Y), 0.0), 1.0)
        sway = SWAY_BOTTOM + (SWAY_TOP - SWAY_BOTTOM) * up
        wave = math.sin(2 * math.pi * (y / WAVELENGTH + t))
        for x in range(w):
            shift = round(sway * wave * m[x, y] / 255)
            sx = min(max(x - shift, 0), w - 1)
            if src[sx, y] != src[x, y]:
                dst[x, y] = src[sx, y]
    return out


def main() -> None:
    sky = Image.open(SKY).convert("RGBA").crop(CROP)
    mask = weights(sky.size)
    w, h = sky.size
    sheet = Image.new("RGBA", (w * COLUMNS, h * -(-FRAMES // COLUMNS)))
    for i in range(FRAMES):
        sheet.paste(frame(sky, mask, i / FRAMES), ((i % COLUMNS) * w, (i // COLUMNS) * h))
    sheet.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()

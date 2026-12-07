"""Cleans the PixelLab glazed tile wall into the Cooling and Ventilation plain tile.

The generated tile is a 4x4 grid of 32 px glazed tiles, each cell with its own
grout on every side, so whole cells can be swapped without touching the
tile's edges. This removes the dark drips (cells in the second column, rows
2 to 4, replaced by the clean cell at column 3, row 2) and turns the stray
purple specks into the bevel color, so the wall has no stains and one glaze.

Usage, from the repository root:
    python art_source/backgrounds/cooling_ventilation_clean.py \
        art_source/backgrounds/cooling_ventilation_wall_pixellab.png \
        game/levels/backgrounds/cooling_ventilation_wall.png
"""

import sys

from PIL import Image

CELL = 32
# (column, row) of the cells to replace, and the clean cell they copy.
STAINED = [(1, 1), (1, 2), (1, 3)]
CLEAN = (2, 1)
SPECK = (0x68, 0x38, 0x6C, 255)
BEVEL = (0x3A, 0x44, 0x66, 255)


def main(source: str, target: str) -> None:
    image = Image.open(source).convert("RGBA")
    clean = image.crop((CLEAN[0] * CELL, CLEAN[1] * CELL, (CLEAN[0] + 1) * CELL, (CLEAN[1] + 1) * CELL))
    for column, row in STAINED:
        image.paste(clean, (column * CELL, row * CELL))
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            if pixels[x, y] == SPECK:
                pixels[x, y] = BEVEL
    image.save(target)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

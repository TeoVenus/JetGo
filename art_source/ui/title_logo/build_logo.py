"""Builds the game's title logo from the PixelLab pick (logo_v3.png).

Keeps the letters only: clears the exhaust cloud and sparks left of the J
(everything left of the J's stem between its top bar and its hook) and crops
to the letters.

Run from the repository root: python art_source/ui/title_logo/build_logo.py
"""
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parents[2] / "game" / "ui" / "title" / "sprites" / "title_logo.png"

# The letters and the cloud inside logo_v3.png.
CROP = (2, 44, 332, 150)
# In the crop: the cloud lies left of the J's stem outline (x 67), between
# the bottom of the J's top bar (row 23) and the top of its hook (row 71).
CLOUD = (0, 24, 67, 71)


def main() -> None:
    logo = Image.open(HERE / "logo_v3.png").convert("RGBA").crop(CROP)
    left, top, right, bottom = CLOUD
    for y in range(top, bottom):
        for x in range(left, right):
            logo.putpixel((x, y), (0, 0, 0, 0))
    logo.crop(logo.getbbox()).save(OUT)


if __name__ == "__main__":
    main()

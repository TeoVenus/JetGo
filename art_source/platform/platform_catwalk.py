"""Builds the catwalk platform 9-slice (48x48, 16 px slices) from the PixelLab drawing.

Source of game/platform/platform_catwalk.png. The PixelLab bridge segment
(platform_catwalk_pixellab.png, 128x32 with the drawing at x 3-124, y 4-29,
see platform_catwalk.md) is cut into a left end, a repeating middle with one
bolted post, and a right end, and made 32 px tall by repeating its panel rows.
Run from this folder with Pillow installed:

    python platform_catwalk.py
"""
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent.parent / "game" / "platform" / "platform_catwalk.png"
SLICE = 16
RUST = {(0xB8, 0x6F, 0x50), (0x73, 0x3E, 0x39)}
POST_PERIOD = 28  # posts in the source drawing stand 28 px apart

src = Image.open(HERE / "platform_catwalk_pixellab.png").convert("RGBA")
# Rows of the source, top to bottom: deck and top rail, the plain panel rows
# twice (26 drawn rows become 32), bottom rail and shadow.
ROWS = list(range(4, 16)) + list(range(16, 22)) * 2 + list(range(22, 30))


def column(x0: int, clean_rust: bool = False) -> Image.Image:
    """A 16 px wide, 32 px tall strip of the bridge starting at source x0."""
    im = Image.new("RGBA", (SLICE, len(ROWS)))
    for ny, sy in enumerate(ROWS):
        for x in range(x0, x0 + SLICE):
            c = src.getpixel((x, sy))
            if clean_rust and c[:3] in RUST:
                # A rust spot in the repeating piece would repeat every 16 px:
                # take the same pixel of the post one period to the left.
                c = src.getpixel((x - POST_PERIOD, sy))
            im.putpixel((x - x0, ny), c)
    return im


left, middle, right = column(3), column(58, clean_rust=True), column(109)
tex = Image.new("RGBA", (3 * SLICE, 3 * SLICE))
for i, piece in enumerate((left, middle, right)):
    tex.paste(piece.crop((0, 0, SLICE, 16)), (i * SLICE, 0))       # deck
    tex.paste(piece.crop((0, 12, SLICE, 28)), (i * SLICE, 16))     # panel, for tall platforms
    tex.paste(piece.crop((0, 16, SLICE, 32)), (i * SLICE, 32))     # bottom rail
assert not any(px[:3] in RUST for px in tex.crop((16, 0, 32, 48)).getdata())
tex.save(OUT)
print("wrote", OUT)

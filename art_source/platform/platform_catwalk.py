"""Builds the catwalk platform 9-slice from the PixelLab drawing.

Source of game/platform/platform_catwalk.png: 96x43, a 16 px left end, a 64 px
repeating middle (two bolted posts, so posts stand 32 px apart) and a 16 px
right end; rows 16 (deck), 11 (repeating), 16 (bottom rail).
game/platform/platform.gd draws it.

The PixelLab bridge (platform_catwalk_pixellab.png, see platform_catwalk.md) is
21 px tall (x 2-125, y 5-25). Platforms are 32 px tall, so one plain panel row
(EXTEND_ROW) is repeated 11 times: posts and rust drips run vertically, so
they just get longer, and nothing repeats as a pattern. The texture's middle
row is only those repeated rows, so tall platforms stretch the same way.
Run from this folder with Pillow:

    python platform_catwalk.py
"""
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent.parent / "game" / "platform" / "platform_catwalk.png"
SLICE = 16
X0, X1 = 2, 126          # the drawing's columns
EXTEND_ROW = 19          # the panel row repeated to make the bridge 32 px tall
EXTRA = 11
END_W = 12               # end plate width
STENCIL_ROWS = range(12, 19)  # rows of the yellow stencil on the end plates
# Source rows, top to bottom: deck, top rail and panel (5-19), the repeated
# row, bottom rail and cyan underglow (20-25).
ROWS = list(range(5, 20)) + [EXTEND_ROW] * EXTRA + list(range(20, 26))
assert len(ROWS) == 32
MIDDLE_X = 40            # repeating 64 px piece: posts at +16 and +48
RIGHT_X = 110            # right end, 16 px

src = Image.open(HERE / "platform_catwalk_pixellab.png").convert("RGBA")
deck = src.getpixel((3, 5))  # the pale deck edge color

bridge = Image.new("RGBA", (X1 - X0, len(ROWS)))
for ny, sy in enumerate(ROWS):
    for x in range(X0, X1):
        end_plate = x < X0 + END_W or x >= X1 - END_W
        if end_plate and sy in STENCIL_ROWS:
            sy = EXTEND_ROW  # the plain plate: the stencil read as a red X
        c = src.getpixel((x, sy))
        if c[3] == 0 or (ny == 1 and X0 < x < X1 - 1):
            # Chips in the deck edge would be holes in a solid platform, and
            # a 2 px edge (rows 0-1) reads at game speed where 1 px did not.
            c = deck
        bridge.putpixel((x - X0, ny), c)
assert bridge.getchannel("A").getextrema() == (255, 255)


def strip(x: int, w: int) -> Image.Image:
    return bridge.crop((x - X0, 0, x - X0 + w, len(ROWS)))


pieces = [strip(X0, SLICE), strip(MIDDLE_X, 64), strip(RIGHT_X, SLICE)]
tex = Image.new("RGBA", (SLICE + 64 + SLICE, SLICE + EXTRA + SLICE))
x = 0
for piece in pieces:
    w = piece.width
    tex.paste(piece.crop((0, 0, w, 16)), (x, 0))                  # deck and top rail
    tex.paste(piece.crop((0, 15, w, 15 + EXTRA)), (x, 16))        # repeated row, for tall platforms
    tex.paste(piece.crop((0, 16, w, 32)), (x, 16 + EXTRA))        # bottom rail and underglow
    x += w
tex.save(OUT)
print("wrote", OUT)

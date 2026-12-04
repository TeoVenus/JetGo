"""Builds the catwalk platform 9-slice from the PixelLab drawing.

Source of game/platform/platform_catwalk.png: 87x42, a 16 px left end, a 55 px
repeating middle (two bolted posts, so posts stand 27-28 px apart) and a 16 px
right end; rows 16 (deck), 10 (repeating), 16 (bottom rail).
game/platform/platform.gd draws it.

The relit PixelLab bridge (platform_catwalk_relit.png, see platform_catwalk.md)
is 22 px tall (x 2-125, y 4-25). Platforms are 32 px tall, so one plain panel
row (EXTEND_ROW) is repeated 10 times: posts just get longer and the plates
taller. The texture's middle row is only that row, so tall platforms stretch
the same way. Run from this folder with Pillow:

    python platform_catwalk.py
"""
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent.parent / "game" / "platform" / "platform_catwalk.png"
SLICE = 16
X0, X1 = 2, 126          # the drawing's columns
EXTEND_ROW = 16          # the panel row repeated to make the bridge 32 px tall
EXTRA = 10
END_W = 12               # end plate width
STAIN_ROWS = range(13, 22)   # rows of the rust marks on the end plates
PLAIN_ROW = 11               # a plain end plate row, drawn over those marks
# Source rows, top to bottom: deck (4-5), top rail and panels (6-15), the
# repeated row, bottom of the panels and bottom rail (17-25).
ROWS = list(range(4, 16)) + [EXTEND_ROW] * (EXTRA + 1) + list(range(17, 26))
assert len(ROWS) == 32
MIDDLE_X = 20            # repeating 55 px piece: posts at +14 and +41, the
MIDDLE_W = 55            # next one at +69 (x 89) where the drawing has it
RIGHT_X = X1 - SLICE     # right end, 16 px
# The edit was held to the source's colors, three of which sit a shade off
# Endesga 32; snap them to the palette.
SNAP = {
    (0x24, 0x28, 0x40, 255): (0x26, 0x2B, 0x44, 255),
    (0xAF, 0xBC, 0xCF, 255): (0xC0, 0xCB, 0xDC, 255),
    (0x7C, 0x45, 0x3C, 255): (0x73, 0x3E, 0x39, 255),
}

src = Image.open(HERE / "platform_catwalk_relit.png").convert("RGBA")
deck = SNAP[src.getpixel((40, 4))]  # the pale deck edge color

bridge = Image.new("RGBA", (X1 - X0, len(ROWS)))
for ny, sy in enumerate(ROWS):
    for x in range(X0, X1):
        end_plate = x < X0 + END_W or x >= X1 - END_W
        if end_plate and sy in STAIN_ROWS:
            sy = PLAIN_ROW  # no marks on the end plates: they read as a red X
        c = src.getpixel((x, sy))
        c = SNAP.get(c, c)
        if c[3] == 0 or (ny == 1 and X0 < x < X1 - 1):
            # Gaps in the deck edge would be holes in a solid platform, and a
            # 2 px edge (rows 0-1) reads at game speed where 1 px did not.
            c = deck
        bridge.putpixel((x - X0, ny), c)
assert bridge.getchannel("A").getextrema() == (255, 255)

# A bit of rust drawn by hand: short drips running down from the top rail's
# bolts, (source column, length). Rust `733e39`, the tip `3e2731`. The middle
# piece (x 20-74) repeats, so its drips repeat every 55 px.
RUST, RUST_TIP = (0x73, 0x3E, 0x39, 255), (0x3E, 0x27, 0x31, 255)
DRIP_TOP = 3             # first plate row under the top rail
DRIPS = [(7, 3), (24, 4), (25, 2), (47, 3), (70, 5), (71, 2), (118, 4)]
for sx, length in DRIPS:
    for i in range(length):
        bridge.putpixel((sx - X0, DRIP_TOP + i), RUST_TIP if i == length - 1 else RUST)


def strip(x: int, w: int) -> Image.Image:
    return bridge.crop((x - X0, 0, x - X0 + w, len(ROWS)))


pieces = [strip(X0, SLICE), strip(MIDDLE_X, MIDDLE_W), strip(RIGHT_X, SLICE)]
tex = Image.new("RGBA", (sum(p.width for p in pieces), SLICE + EXTRA + SLICE))
x = 0
for piece in pieces:
    w = piece.width
    tex.paste(piece.crop((0, 0, w, 16)), (x, 0))                  # deck and top rail
    tex.paste(piece.crop((0, 15, w, 15 + EXTRA)), (x, 16))        # repeated row, for tall platforms
    tex.paste(piece.crop((0, 16, w, 32)), (x, 16 + EXTRA))        # bottom rail
    x += w
tex.save(OUT)
print("wrote", OUT)

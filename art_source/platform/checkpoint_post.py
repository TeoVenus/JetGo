"""Builds the checkpoint post, game/platform/checkpoint_post.png: two 32x48
frames side by side, lamp off and lamp lit, from the PixelLab drawing
checkpoint_post_pixellab.png (see checkpoint_post.md).

The drawing gives the caged lamp, the pipe pole and the foot plate. The
script then:
- paints the rust on the pole and the foot plate over with plain steel,
- redraws the instrument box between them: a steel frame with the same 2 px
  bezel on every side of the display, lit from the top left like the thrust
  gauge, around flat black `181425` glass at exactly the spot
  game/platform/checkpoint_post.gd draws its digits on (WINDOW),
- makes the second frame with the lamp's glass lit green `63c74d` /
  `3e8948` and a white glint, the cage kept.

All coordinates below are on one 32x48 frame. Run:
    python art_source/platform/checkpoint_post.py
"""

from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
SOURCE = HERE / "checkpoint_post_pixellab.png"
OUT = HERE.parents[1] / "game/platform/checkpoint_post.png"

FRAME = (32, 48)


def rgba(hex_color: str) -> tuple[int, int, int, int]:
    return (*bytes.fromhex(hex_color), 255)


OUTLINE = rgba("181425")
STEEL_LIGHT = rgba("c0cbdc")
STEEL = rgba("8b9bb4")
STEEL_SHADE = rgba("5a6988")
# The box, outline included, inclusive: centered on the pole (x 16), its
# bottom outline on the pole's top.
BOX = (5, 14, 27, 32)
# The display window, inclusive: two 6x11 digits and a point with a 1 px
# margin (checkpoint_post.gd, FIRST_DIGIT, SECOND_DIGIT, POINT).
WINDOW = (8, 17, 24, 29)
# Rust on the pole and the foot plate, and the steel it becomes.
RUST = {
    (0x73, 0x3E, 0x39): STEEL_SHADE,
    (0x3E, 0x27, 0x31): rgba("262b44"),
    (0xB8, 0x6F, 0x50): STEEL_SHADE,
}
# The lamp's glass: the dark pixels inside its cage.
LAMP = (14, 6, 21, 12)
LIT = {
    (0x26, 0x2B, 0x44): (0x3E, 0x89, 0x48),
    (0x3A, 0x44, 0x66): (0x63, 0xC7, 0x4D),
    (0x5A, 0x69, 0x88): (0x63, 0xC7, 0x4D),
}
GLINT = (16, 8)


def draw_box(px) -> None:
    x0, y0, x1, y1 = BOX
    for y in range(y0, y1 + 1):
        for x in range(x0 - 2, x1 + 3):
            px[x, y] = (0, 0, 0, 0)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            top, bottom = y == y0, y == y1
            left, right = x == x0, x == x1
            if (top or bottom) and (left or right):
                continue  # rounded corners
            if top or bottom or left or right:
                color = OUTLINE
            elif y == y0 + 1 or x == x0 + 1:
                color = STEEL_LIGHT  # lit from the top left
            elif y == y1 - 1 or x == x1 - 1:
                color = STEEL_SHADE
            else:
                color = STEEL
            px[x, y] = color
    # The corners where light meets shade.
    px[x1 - 1, y0 + 1] = STEEL
    px[x0 + 1, y1 - 1] = STEEL
    wx0, wy0, wx1, wy1 = WINDOW
    for y in range(wy0, wy1 + 1):
        for x in range(wx0, wx1 + 1):
            px[x, y] = OUTLINE


def main() -> None:
    off = Image.open(SOURCE).convert("RGBA")
    assert off.size == FRAME, off.size
    px = off.load()
    for y in range(FRAME[1]):
        for x in range(FRAME[0]):
            r, g, b, a = px[x, y]
            if a and (r, g, b) in RUST:
                px[x, y] = RUST[(r, g, b)]
    draw_box(px)

    lit = off.copy()
    lpx = lit.load()
    lx0, ly0, lx1, ly1 = LAMP
    for y in range(ly0, ly1 + 1):
        for x in range(lx0, lx1 + 1):
            r, g, b, a = lpx[x, y]
            if a and (r, g, b) in LIT:
                lpx[x, y] = (*LIT[(r, g, b)], 255)
    lpx[GLINT] = (255, 255, 255, 255)

    sheet = Image.new("RGBA", (FRAME[0] * 2, FRAME[1]))
    sheet.paste(off, (0, 0))
    sheet.paste(lit, (FRAME[0], 0))
    sheet.save(OUT)
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()

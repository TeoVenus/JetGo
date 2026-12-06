"""Builds the checkpoint post, game/platform/checkpoint_post.png: two 32x48
frames side by side, lamp off and lamp lit, from the PixelLab drawing
checkpoint_post_pixellab.png (see checkpoint_post.md).

The drawing gives the post (caged lamp, instrument box, pipe pole, foot
plate). The script then:
- paints a rust pixel on the box's top outline over with the outline,
- redraws the display window bigger, flat black `181425` glass at exactly
  the spot game/platform/checkpoint_post.gd draws its digits on (WINDOW),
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
OUTLINE = (0x18, 0x14, 0x25, 255)
# The display window, inclusive: holds two 6x11 digits and a point
# (checkpoint_post.gd, WINDOW).
WINDOW = (9, 17, 25, 29)
STRAY_RUST = [(25, 14)]
# The lamp's glass: the dark pixels inside its cage.
LAMP = (14, 6, 21, 12)
LIT = {
    (0x26, 0x2B, 0x44): (0x3E, 0x89, 0x48),
    (0x3A, 0x44, 0x66): (0x63, 0xC7, 0x4D),
    (0x5A, 0x69, 0x88): (0x63, 0xC7, 0x4D),
}
GLINT = (16, 8)


def main() -> None:
    off = Image.open(SOURCE).convert("RGBA")
    assert off.size == FRAME, off.size
    px = off.load()
    for xy in STRAY_RUST:
        px[xy] = OUTLINE
    x0, y0, x1, y1 = WINDOW
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px[x, y] = OUTLINE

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

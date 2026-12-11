"""Builds the try counter housing, game/ui/try_counter/sprites/try_counter.png
(53x42), from the thrust gauge's PixelLab drawing (thrust_gauge_pixellab.png,
see thrust_gauge.md), so the two HUD panels are the same battered steel.

The script:
- takes the drawing's panel, paints its rust over with plain steel (as the
  gauge does) and joins its left and right ends (each with its two corner
  screws) into a narrower panel,
- adds the outline and the light from the top left the gauge has, and
  paints the gauge's own display windows (cut through by the join) over
  with plain steel,
- puts a cream label plate on top with "TRIES" in the gauge's 3x5 pixel font,
- and under it the window the number wheels turn in (game/ui/try_counter/
  try_counter.gd draws the wheels at exactly WINDOW): a black rim around four
  wheel slots, each 9 px wide, 1 px black dividers between them.

All coordinates below are on the output image. Run:
    python art_source/ui/try_counter.py
"""

from pathlib import Path

from PIL import Image

import thrust_gauge as gauge

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "game/ui/try_counter/sprites/try_counter.png"

# How many drawing columns each end of the panel keeps.
LEFT_END = 26
RIGHT_END = 25
# Label plate: inside (inclusive corners), the rim under it (x0, y, x1), the
# text and the top-left of its first letter.
PLATE = ((6, 4, 46, 10), (5, 11, 47), "TRIES", (17, 5))
# The wheels' window, outer rect including the rim (inclusive corners), and
# the wheels in it.
WINDOW = (6, 14, 46, 34)
WHEELS = 4
WHEEL_WIDTH = 9
# Painted plain steel before the window goes on (inclusive corners).
CLEAR = (3, 12, 49, 36)

FONT = dict(gauge.FONT)
FONT["I"] = ["###", ".#.", ".#.", ".#.", "###"]


def main() -> None:
    drawing = gauge.snap(Image.open(HERE / "thrust_gauge_pixellab.png").convert("RGBA"))
    dpx = drawing.load()
    for y in range(drawing.height):
        for x in range(drawing.width):
            if dpx[x, y][3] and gauge.hexcolor(dpx[x, y]) in gauge.RUST:
                dpx[x, y] = gauge.rgba(gauge.STEEL)
    left, top, right, bottom = gauge.PANEL
    panel = Image.new("RGBA", (LEFT_END + RIGHT_END, bottom - top))
    panel.paste(drawing.crop((left, top, left + LEFT_END, bottom)), (0, 0))
    panel.paste(drawing.crop((right - RIGHT_END, top, right, bottom)), (LEFT_END, 0))
    img = gauge.outlined(panel)
    px = img.load()
    # The gauge's own display windows, cut through by the join: plain steel,
    # leaving the frame's edges and its corner screws.
    x0, y0, x1, y1 = CLEAR
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px[x, y] = gauge.rgba(gauge.STEEL)
    inside, rim, text, at = PLATE
    gauge.FONT.update(FONT)
    gauge.plate(px, inside, rim, text, at)
    gauge.window(px, WINDOW)
    x0, y0, x1, y1 = WINDOW
    assert x1 - x0 - 1 == WHEELS * WHEEL_WIDTH + WHEELS - 1, "the wheels fill the window"
    for wheel in range(1, WHEELS):
        x = x0 + 1 + wheel * (WHEEL_WIDTH + 1) - 1
        for y in range(y0, y1 + 1):
            px[x, y] = gauge.rgba(gauge.RIM)
    assert set(img.getchannel("A").get_flattened_data()) == {255}
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    preview = Image.new("RGBA", img.size, gauge.rgba("181425"))
    preview.alpha_composite(img)
    preview.resize((img.width * 4, img.height * 4), Image.NEAREST).save(HERE / "try_counter_4x.png")
    print("wrote", OUT, img.size)


if __name__ == "__main__":
    main()

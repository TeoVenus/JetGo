"""Builds the thrust gauge housing, game/ui/thrust_gauge/sprites/thrust_gauge.png
(116x42), from the PixelLab drawing thrust_gauge_pixellab.png (see
thrust_gauge.md).

The drawing gives the battered steel panel (114x40 at PANEL on its 128x48
canvas). The script then:
- paints its rust spots over with plain steel,
- crops it and adds the 1 px `181425` outline the worker's gauges have, and
  the light from the top left (a pale top and left edge, a darker bottom and
  right edge),
- clears the rust off the label plates, makes them two rows taller so the
  text has room, and writes "THRUST" and "ANGLE" on them in a 3x5 pixel font,
- redraws the three display windows at exactly the spots the digits and the
  needle are drawn on (game/ui/thrust_gauge/thrust_gauge.gd): flat black
  glass, so the amber digits read best, and the dial's four ticks.

All coordinates below are on the output image. Run:
    python art_source/ui/thrust_gauge.py
"""

from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "game/ui/thrust_gauge/sprites/thrust_gauge.png"

PALETTE = [
    "181425", "262b44", "3a4466", "5a6988", "8b9bb4", "c0cbdc", "ffffff", "3e2731",
    "733e39", "be4a2f", "d77643", "e4a672", "ead4aa", "b86f50", "a22633", "e43b44",
    "ff0044", "f77622", "feae34", "fee761", "63c74d", "3e8948", "265c42", "193c3e",
    "124e89", "0099db", "2ce8f5", "68386c", "b55088", "f6757a", "e8b796", "c28569",
]
# The panel on the drawing's canvas (left, top, right, bottom, exclusive).
PANEL = (8, 4, 122, 44)
OUTLINE = "181425"
STEEL = "8b9bb4"
LIGHT = "c0cbdc"      # the steel's top and left edge
SHADE = "5a6988"      # its bottom and right edge
GLASS = "181425"      # display windows: the darkest color, so the amber reads best
RIM = "181425"        # their rim
# The drawing's rust spots, painted over with plain steel: the display stays clean.
RUST = {"733e39", "3e2731", "c28569", "b86f50"}
TICK = "5a6988"       # the dial's ticks
PLATE = "ead4aa"      # label plates
PLATE_RIM = "3a4466"
INK = "3a4466"        # label text

# Label plates: inside (inclusive corners), the rim under it (x0, y, x1), the text
# and the top-left of its first letter.
PLATES = [
    ((7, 4, 51, 10), (6, 11, 52), "THRUST", (18, 5)),
    ((62, 4, 109, 10), (60, 11, 111), "ANGLE", (76, 5)),
]
# Display windows (outer rect including the rim, inclusive corners) and the
# dial (center, radius including the rim).
THRUST_WINDOW = (6, 13, 52, 37)
ANGLE_WINDOW = (86, 17, 111, 31)
DIAL_CENTER = (73, 24)
DIAL_RADIUS = 11

FONT = {
    "T": ["###", ".#.", ".#.", ".#.", ".#."],
    "H": ["#.#", "#.#", "###", "#.#", "#.#"],
    "R": ["##.", "#.#", "##.", "#.#", "#.#"],
    "U": ["#.#", "#.#", "#.#", "#.#", "###"],
    "S": ["###", "#..", "###", "..#", "###"],
    "A": ["###", "#.#", "###", "#.#", "#.#"],
    "N": ["#.#", "###", "###", "#.#", "#.#"],
    "G": ["###", "#..", "#.#", "#.#", "###"],
    "L": ["#..", "#..", "#..", "#..", "###"],
    "E": ["###", "#..", "##.", "#..", "###"],
}


def rgba(hex_color: str) -> tuple:
    return tuple(int(hex_color[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def hexcolor(p: tuple) -> str:
    return "%02x%02x%02x" % p[:3]


def snap(img: Image.Image) -> Image.Image:
    pal = [rgba(c) for c in PALETTE]
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            p = px[x, y]
            if p[3] < 128:
                px[x, y] = (0, 0, 0, 0)
            else:
                px[x, y] = min(pal, key=lambda q: sum((p[i] - q[i]) ** 2 for i in range(3)))
    return out


def outlined(panel: Image.Image) -> Image.Image:
    """The panel one pixel in from each side of a new image, lit from the top
    left, with the outline around it."""
    out = Image.new("RGBA", (panel.width + 2, panel.height + 2))
    out.paste(panel, (1, 1))
    px = out.load()
    w, h = panel.width, panel.height
    for x in range(1, w + 1):
        for y, color in ((1, LIGHT), (h, SHADE)):
            if hexcolor(px[x, y]) == STEEL:
                px[x, y] = rgba(color)
    for y in range(2, h):
        for x, color in ((1, LIGHT), (w, SHADE)):
            if hexcolor(px[x, y]) == STEEL:
                px[x, y] = rgba(color)
    for x in range(out.width):
        for y in range(out.height):
            if x in (0, out.width - 1) or y in (0, out.height - 1):
                px[x, y] = rgba(OUTLINE)
    return out


def window(px, rect: tuple) -> None:
    x0, y0, x1, y1 = rect
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            rim = x in (x0, x1) or y in (y0, y1)
            px[x, y] = rgba(RIM if rim else GLASS)


def dial(px) -> None:
    cx, cy = DIAL_CENTER
    r = DIAL_RADIUS
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if d <= r + 0.3:
                px[x, y] = rgba(RIM if d > r - 0.7 else GLASS)
    for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
        for k in (r - 3, r - 2):
            px[cx + dx * k, cy + dy * k] = rgba(TICK)


def plate(px, inside: tuple, rim: tuple, text: str, at: tuple) -> None:
    x0, y0, x1, y1 = inside
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px[x, y] = rgba(PLATE)
    for x in range(rim[0], rim[2] + 1):
        px[x, rim[1]] = rgba(PLATE_RIM)
    x = at[0]
    for ch in text:
        for row, line in enumerate(FONT[ch]):
            for col, c in enumerate(line):
                if c == "#":
                    px[x + col, at[1] + row] = rgba(INK)
        x += 4


def main() -> None:
    drawing = snap(Image.open(HERE / "thrust_gauge_pixellab.png").convert("RGBA"))
    dpx = drawing.load()
    for y in range(drawing.height):
        for x in range(drawing.width):
            if dpx[x, y][3] and hexcolor(dpx[x, y]) in RUST:
                dpx[x, y] = rgba(STEEL)
    img = outlined(drawing.crop(PANEL))
    px = img.load()
    for inside, rim, text, at in PLATES:
        plate(px, inside, rim, text, at)
    window(px, THRUST_WINDOW)
    window(px, ANGLE_WINDOW)
    dial(px)
    assert set(img.getchannel("A").get_flattened_data()) == {255}
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    preview = Image.new("RGBA", img.size, rgba("181425"))
    preview.alpha_composite(img)
    preview.resize((img.width * 4, img.height * 4), Image.NEAREST).save(HERE / "thrust_gauge_4x.png")
    print("wrote", OUT, img.size)


if __name__ == "__main__":
    main()

"""Builds the thrust gauge housing, game/ui/thrust_gauge/sprites/thrust_gauge.png
(132x42), from the PixelLab drawing thrust_gauge_pixellab.png (see
thrust_gauge.md).

The drawing gives the battered steel panel (114x40 at PANEL on its 128x48
canvas). The script then:
- paints its rust spots over with plain steel,
- clears the drawing's right half (its dial and small window) to plain
  steel and widens the panel there by WIDEN columns, for the bigger dial,
- crops it and adds the 1 px `181425` outline the worker's gauges have, and
  the light from the top left (a pale top and left edge, a darker bottom and
  right edge),
- clears the rust off the label plates, makes them two rows taller so the
  text has room, and writes "THRUST" and "ANGLE" on them in a 3x5 pixel font,
- draws the two counter windows at exactly the spots the number drums are
  drawn in (game/ui/thrust_gauge/thrust_gauge.gd): flat black glass behind
  the drums, and the angle dial: a steel bezel lit from the top left around
  black glass with a tick every 30 degrees, longer and brighter at 0, 90,
  180 and 270. The needle is drawn by the game.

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

TICK_MAJOR = "8b9bb4" # the dial's ticks at 0, 90, 180 and 270 degrees
BEZEL = "5a6988"      # the dial's steel ring, lit from the top left
BEZEL_LIGHT = "c0cbdc"
BEZEL_SHADE = "3a4466"
# On the cropped panel: from this column on, the drawing's right half is
# cleared to plain steel, and WIDEN plain columns go in at WIDEN_AT.
CLEAR_FROM = 57
WIDEN_AT = 100
WIDEN = 16

# Label plates: inside (inclusive corners), the rim under it (x0, y, x1), the text
# and the top-left of its first letter.
PLATES = [
    ((7, 4, 51, 10), (6, 11, 52), "THRUST", (18, 5)),
    ((62, 4, 87, 10), (61, 11, 88), "ANGLE", (65, 5)),
]
# Counter windows (outer rect including the rim, inclusive corners): the
# multiplier's two big drums and the angle's three small ones.
THRUST_WINDOW = (6, 13, 52, 37)
ANGLE_WINDOW = (61, 13, 88, 37)
# The dial: its center (the needle's pivot, between four pixels: the game
# pivots on the pixel right and below), the glass's radius, the bezel's.
DIAL_CENTER = (110, 20)
DIAL_GLASS = 15.0
DIAL_BEZEL = 16.6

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
    import math
    cx, cy = DIAL_CENTER
    reach = int(DIAL_BEZEL) + 2
    for y in range(cy - reach, cy + reach + 1):
        for x in range(cx - reach, cx + reach + 1):
            # Pixel centers around the pivot at (cx, cy) itself.
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            if d <= DIAL_GLASS:
                px[x, y] = rgba(GLASS)
            elif d <= DIAL_BEZEL:
                # Lit from the top left: the light falls on the ring's outer
                # top-left edge and the shade on its bottom right.
                facing = (-dx - dy) / max(d, 0.001) / math.sqrt(2)
                if facing > 0.45 and d > DIAL_GLASS + 0.8:
                    color = BEZEL_LIGHT
                elif facing < -0.45:
                    color = BEZEL_SHADE
                else:
                    color = BEZEL
                px[x, y] = rgba(color)
            elif d <= DIAL_BEZEL + 0.9:
                px[x, y] = rgba(OUTLINE)
    for degrees in range(0, 360, 30):
        major = degrees % 90 == 0
        a = math.radians(degrees)
        for r in ([DIAL_GLASS - 4.5, DIAL_GLASS - 3.5, DIAL_GLASS - 2.5, DIAL_GLASS - 1.5]
                  if major else [DIAL_GLASS - 2.5, DIAL_GLASS - 1.5]):
            x = cx + round(math.cos(a) * r)
            y = cy - round(math.sin(a) * r)
            px[x, y] = rgba(TICK_MAJOR if major else TICK)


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
    panel = drawing.crop(PANEL)
    ppx = panel.load()
    for y in range(1, panel.height - 1):
        for x in range(CLEAR_FROM, panel.width - 3):
            ppx[x, y] = rgba(STEEL)
    wide = Image.new("RGBA", (panel.width + WIDEN, panel.height))
    wide.paste(panel.crop((0, 0, WIDEN_AT, panel.height)), (0, 0))
    for i in range(WIDEN):
        wide.paste(panel.crop((WIDEN_AT - 1, 0, WIDEN_AT, panel.height)), (WIDEN_AT + i, 0))
    wide.paste(panel.crop((WIDEN_AT, 0, panel.width, panel.height)), (WIDEN_AT + WIDEN, 0))
    img = outlined(wide)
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

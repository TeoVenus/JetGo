"""Draws the Loading Bay's closed dock bays, game/levels/backgrounds/dock_bays.png:
the row of shut roll-up dock doors on the hall wall at the dock floor's level
on screen 7 (`DockBays` in level_28, see docs/LEVELS.md), so the open door on
their right reads as the last bay of the loading dock. After the user's
loading dock photo (art_source/reference/backgrounds/loading_bay_photo.png):
each door sits in a black padded dock shelter, a sodium lamp over it.

280x138, placed at (120, 32) in level_28: three bays 80 px wide on a 96 px
pitch (x 128, 224 and 320 in the level), their doors' bottoms on the dock
floor's top (y 148). The third stands on the floor; the first two hang over
the hall, so a strip of the dock's slab (y 148-170) is drawn under them,
background only, never solid. Over the third bay hangs the EXIT sign
(`ExitSign`), so it has no lamp. Background values only (docs/ART.md, Color
roles), with the wall lamps' sodium light, and nothing a platform uses.

Usage, from the repository root: python art_source/backgrounds/loading_bay/dock_bays.py
"""
from PIL import Image

OUT = "game/levels/backgrounds/dock_bays.png"
# Where the picture sits in level_28, so the layout below reads in level y.
ORIGIN_X, ORIGIN_Y = 120, 32
W, H = 280, 138
FLOOR = 148  # the dock floor's top
BAYS = (128, 224, 320)  # each bay's left edge
BAY_W = 80
SHELTER = 7  # the padded shelter's sides
HEADER = (48, 62)  # the shelter's top, over the door
SLAB = (148, 170)  # the slab under the bays that hang over the hall
LAMP_Y = 36  # the lamp housing's top


def c(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


BLACK, SHADOW, SHADE, STEEL = c("181425"), c("262b44"), c("3a4466"), c("5a6988")
RUST = c("733e39")
GLOW, LENS, HOT = c("b86f50"), c("e4a672"), c("ead4aa")

# 3x5 stencil digits for the bay numbers, "#" is ink.
DIGITS = {
    "1": [".#.", "##.", ".#.", ".#.", "###"],
    "2": ["###", "..#", "###", "#..", "###"],
    "3": ["###", "..#", ".##", "..#", "###"],
}

img = Image.new("RGBA", (W, H))
px = img.load()


def put(x, y, color):
    """Sets a pixel given in level coordinates."""
    px[x - ORIGIN_X, y - ORIGIN_Y] = color


def rect(x0, y0, x1, y1, color):
    for y in range(y0, y1):
        for x in range(x0, x1):
            put(x, y, color)


def door(x0, x1, y0, y1):
    """A sectional roll-up door, shut: steel panels lit along their top
    edges, the shelter's shadow over the top rows, a row of small windows,
    a lift handle and the rubber seal on the floor."""
    rect(x0, y0, x1, y1, SHADE)
    panel = 14
    for top in range(y0, y1, panel):
        rect(x0, top, x1, top + 1, BLACK)
        rect(x0 + 1, top + 1, x1 - 1, top + 2, STEEL)
        rect(x0, min(top + panel - 1, y1 - 1), x1, min(top + panel, y1), SHADOW)
    # Lit on the left, in shadow on the right.
    rect(x0, y0, x0 + 1, y1, STEEL)
    rect(x1 - 1, y0, x1, y1, SHADOW)
    # The shelter's top shades the first rows.
    rect(x0, y0, x1, y0 + 2, SHADOW)
    rect(x0, y0, x1, y0 + 1, BLACK)
    # Windows in the third panel.
    wy = y0 + 2 * panel + 4
    for wx in (x0 + 10, x1 - 22):
        rect(wx, wy, wx + 12, wy + 6, BLACK)
        rect(wx + 1, wy + 1, wx + 11, wy + 5, SHADOW)
        put(wx + 2, wy + 1, SHADE)
        put(wx + 3, wy + 1, SHADE)
    # The lift handle in the bottom panel.
    hx, hy = (x0 + x1) // 2 - 4, y1 - 9
    rect(hx, hy, hx + 8, hy + 2, BLACK)
    put(hx, hy + 2, BLACK)
    put(hx + 7, hy + 2, BLACK)
    # The rubber seal along the bottom.
    rect(x0, y1 - 2, x1, y1, BLACK)


def shelter(x0, x1, y0, y1):
    """The padded dock shelter around the door: black curtains with their
    pleats, lit on the left, the header across the top."""
    for sx in (x0, x1 - SHELTER):
        rect(sx, y0, sx + SHELTER, y1, BLACK)
        rect(sx, y0, sx + 1, y1, SHADE)
        rect(sx + 3, HEADER[1], sx + 4, y1, SHADOW)
    rect(x0, y0, x1, HEADER[1], BLACK)
    rect(x0, y0, x1, y0 + 1, SHADE)
    rect(x0 + 1, y0 + 4, x1 - 1, y0 + 5, SHADOW)
    rect(x0 + 1, HEADER[1] - 3, x1 - 1, HEADER[1] - 2, SHADOW)


def number(digit, cx, y):
    """The bay's number stenciled on the header, in the wall's steel."""
    glyph = DIGITS[digit]
    for row, line in enumerate(glyph):
        for col, ink in enumerate(line):
            if ink == "#":
                put(cx - 1 + col, y + row, STEEL)


def lamp(cx):
    """A sodium floodlight on a short bracket over the bay, like the hall's
    wall lamps: its lit top, the steel housing, the lens along the bottom
    and a thin halo under it."""
    rect(cx - 2, LAMP_Y - 4, cx + 2, LAMP_Y, SHADE)
    rect(cx - 2, LAMP_Y - 5, cx + 2, LAMP_Y - 4, BLACK)
    x0, x1, y0 = cx - 7, cx + 7, LAMP_Y
    for x in range(x0, x1):
        put(x, y0, BLACK)
        put(x, y0 + 1, STEEL)
        put(x, y0 + 2, SHADE)
        put(x, y0 + 3, SHADE)
        put(x, y0 + 4, BLACK)
        put(x, y0 + 5, LENS)
        put(x, y0 + 6, BLACK)
    for y in range(y0, y0 + 7):
        put(x0 - 1, y, BLACK)
        put(x1, y, BLACK)
    put(x1 - 1, y0 + 2, SHADOW)
    put(x1 - 1, y0 + 3, SHADOW)
    for x in range(cx - 3, cx + 3):
        put(x, y0 + 5, HOT)
    for x in range(x0 + 1, x1 - 1):
        put(x, y0 + 7, GLOW if abs(x - cx + 0.5) < 4 else RUST)


for index, left in enumerate(BAYS):
    right = left + BAY_W
    shelter(left, right, HEADER[0], FLOOR)
    door(left + SHELTER, right - SHELTER, HEADER[1], FLOOR)
    number(str(index + 1), left + BAY_W // 2, HEADER[0] + 6)
    if index < len(BAYS) - 1:
        lamp(left + BAY_W // 2)

# The slab under the bays that hang over the hall, from the picture's left
# edge to the dock floor: a dark lip, its face and its underside, seams
# where the floor's own segments would fall.
x0, x1 = ORIGIN_X, BAYS[-1]
rect(x0, SLAB[0], x1, SLAB[1], SHADOW)
rect(x0, SLAB[0], x1, SLAB[0] + 1, SHADE)
rect(x0, SLAB[1] - 2, x1, SLAB[1], BLACK)
rect(x0, SLAB[0], x0 + 1, SLAB[1], BLACK)
for sx in range(x1 - 64, x0 + 16, -64):
    rect(sx, SLAB[0] + 2, sx + 1, SLAB[1] - 2, BLACK)

img.save(OUT)
print(OUT, img.size)

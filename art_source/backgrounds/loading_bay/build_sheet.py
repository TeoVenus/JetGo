"""Builds the Loading Bay wall sheet, game/levels/backgrounds/loading_bay_wall.png:
one row of 128x128 tiles, the plain tile then the features (see docs/ART.md,
Background (Loading Bay)).

The worker only ever sees this wall mid-height, never its floor, so every
feature is something bolted to the wall: a sodium wall lamp hung on the girt
line, casting a faint warm pool down the cladding, and small stenciled
plates. Nothing that stands on a floor (a forklift and pallets were tried on
short rack beams and read as furniture floating on the wall). Everything is
drawn here pixel by pixel, inside the wall's feature area (x and y 36-91), so
the tile's edges stay the plain tile's.

Usage, from the repository root: python art_source/backgrounds/loading_bay/build_sheet.py
"""
from PIL import Image

HERE = "art_source/backgrounds/loading_bay/"
OUT = "game/levels/backgrounds/loading_bay_wall.png"


def c(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


BLACK, SHADOW, SHADE, STEEL = c("181425"), c("262b44"), c("3a4466"), c("5a6988")
GRIME, RUST = c("3e2731"), c("733e39")
# The lamp's sodium light: the only warm light on the wall (docs/ART.md, Color roles).
GLOW, LENS, HOT = c("b86f50"), c("e4a672"), c("ead4aa")
# The girt line the lamps hang on, and the panel seams (every 32 px from x 31).
GIRT = 64

# 3x5 stencil letters, rows top to bottom, "#" is ink.
FONT = {
    "A": ["###", "#.#", "###", "#.#", "#.#"],
    "C": ["###", "#..", "#..", "#..", "###"],
    "D": ["##.", "#.#", "#.#", "#.#", "##."],
    "E": ["###", "#..", "##.", "#..", "###"],
    "G": ["###", "#..", "#.#", "#.#", "###"],
    "I": ["###", ".#.", ".#.", ".#.", "###"],
    "K": ["#.#", "#.#", "##.", "#.#", "#.#"],
    "L": ["#..", "#..", "#..", "#..", "###"],
    "M": ["#.#", "###", "###", "#.#", "#.#"],
    "N": ["##.", "#.#", "#.#", "#.#", "#.#"],
    "O": ["###", "#.#", "#.#", "#.#", "###"],
    "P": ["###", "#.#", "###", "#..", "#.."],
    "R": ["##.", "#.#", "##.", "#.#", "#.#"],
    "S": ["###", "#..", "###", "..#", "###"],
    "T": ["###", ".#.", ".#.", ".#.", ".#."],
    "X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
    "2": ["###", "..#", "###", "#..", "###"],
    " ": ["..", "..", "..", "..", ".."],
}


def text_width(line):
    return sum(len(FONT[ch][0]) + 1 for ch in line) - 1


def lamp(tile, cx):
    """A dock floodlight on a short arm off the girt line, its lens facing
    down, and the warm pool it casts on the cladding below."""
    t = tile.load()
    # The pool: a fan of light spreading down from the lens, warming the
    # cladding one step (panels to grime), brightest in a small core under
    # the lens (to rust) and broken up over its last rows so it fades out
    # instead of ending on an edge. Seams stay dark.
    top, depth = GIRT + 10, 24
    for y in range(top, top + depth):
        f = (y - top) / depth
        half = 5 + 12 * f
        for x in range(cx - 18, cx + 18):
            dx = (x - cx + 0.5) / half
            if abs(dx) > 1.0:
                continue
            if f > 0.55 and (x + y) % 2 == (0 if f < 0.8 else 1) or f >= 0.8 and (x + y) % 4:
                continue
            core = abs(dx) < 0.6 - 2.4 * f
            if t[x, y] in (SHADOW, GRIME):
                t[x, y] = RUST if core else GRIME
            elif t[x, y] == SHADE and f < 0.5:
                t[x, y] = RUST
    # Mounting plate bolted over the girt, and the arm out to the housing.
    for y in range(GIRT - 2, GIRT + 4):
        for x in range(cx - 2, cx + 2):
            t[x, y] = SHADE
    for x in range(cx - 2, cx + 2):
        t[x, GIRT - 3] = BLACK
        t[x, GIRT + 4] = BLACK
    t[cx - 2, GIRT - 1] = BLACK
    t[cx + 1, GIRT + 2] = BLACK
    # The housing, seen from the front and a little above: a lit top, the
    # steel body, dark under its rim, the lens along the bottom.
    x0, x1, y0 = cx - 7, cx + 7, GIRT + 3
    for x in range(x0, x1):
        t[x, y0] = BLACK
        t[x, y0 + 1] = STEEL
        t[x, y0 + 2] = SHADE
        t[x, y0 + 3] = SHADE
        t[x, y0 + 4] = BLACK
        t[x, y0 + 5] = LENS
        t[x, y0 + 6] = BLACK
    for y in range(y0, y0 + 7):
        t[x0 - 1, y] = BLACK
        t[x1, y] = BLACK
    t[x1 - 1, y0 + 2] = SHADOW
    t[x1 - 1, y0 + 3] = SHADOW
    for x in range(cx - 3, cx + 3):
        t[x, y0 + 5] = HOT
    # A thin halo just under the lens.
    for x in range(x0 + 1, x1 - 1):
        if t[x, y0 + 7] != BLACK:
            t[x, y0 + 7] = GLOW if abs(x - cx + 0.5) < 4 else RUST


def plate(tile, lines, cy, cx=64):
    """A small enamel plate in the wall's own steel, stenciled in BLACK: a
    dark rim, a lit top edge, two rivets and a rust drip from one."""
    t = tile.load()
    w = max(text_width(line) for line in lines) + 8
    h = len(lines) * 6 + 5
    x0, y0 = cx - w // 2, cy - h // 2
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            edge = x in (x0, x0 + w - 1) or y in (y0, y0 + h - 1)
            t[x, y] = BLACK if edge else SHADE
    for x in range(x0 + 1, x0 + w - 1):
        t[x, y0 + 1] = STEEL
    t[x0 + 1, y0 + 1] = SHADOW
    t[x0 + w - 2, y0 + 1] = SHADOW
    # Rust running down from the right rivet, over the rim and onto the wall.
    for y in range(y0 + 2, y0 + h + 3):
        t[x0 + w - 2, y] = RUST if y == y0 + h - 1 else GRIME
    for i, line in enumerate(lines):
        x = x0 + (w - text_width(line) + 1) // 2
        y = y0 + 3 + i * 6
        for ch in line:
            glyph = FONT[ch]
            for gy, row in enumerate(glyph):
                for gx, ink in enumerate(row):
                    if ink == "#":
                        t[x + gx, y + gy] = BLACK
            x += len(glyph[0]) + 1


plain = Image.open(HERE + "loading_bay_plain.png").convert("RGBA")
features = []
for cx in (48, 80, 64):
    tile = plain.copy()
    lamp(tile, cx)
    features.append(tile)
for lines, cy in ((["NO SMOKING"], 46), (["KEEP CLEAR"], 82), (["MAX LOAD", "2T"], 46)):
    tile = plain.copy()
    plate(tile, lines, cy)
    features.append(tile)
# Lamps and plates taken in turn, so neither bunches up.
order = [features[0], features[3], features[1], features[4], features[2], features[5]]
sheet = Image.new("RGBA", ((1 + len(order)) * 128, 128))
sheet.paste(plain, (0, 0))
for i, tile in enumerate(order):
    sheet.paste(tile, ((i + 1) * 128, 0))
sheet.save(OUT)
print(OUT, sheet.size)

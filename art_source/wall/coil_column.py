"""Draws the Reactor Core coil column, the left and right screen walls.

A redraw of PixelLab concept C (coil_column_concept_pixellab.png, see
coil_column.md): a stack of ribbed steel coil housings joined by bolted
flanges, a live red contact on the side facing the room. One unit is 32 px
tall; the tile is 4 units (128 px, the background tile's height) with rust
drips varying per unit so the repeat does not show. Light from the top left
on both walls.

Usage, from the repository root:
    python art_source/wall/coil_column.py
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game" / "wall" / "sprites"

W = 16
UNIT = 32
UNITS = 4

OUTLINE = (0x18, 0x14, 0x25)
DARK = (0x26, 0x2B, 0x44)
MID = (0x3A, 0x44, 0x66)
LIGHT = (0x5A, 0x69, 0x88)
GLINT = (0x8B, 0x9B, 0xB4)
RUST_DARK = (0x3E, 0x27, 0x31)
RUST = (0x73, 0x3E, 0x39)
HOT_DARK = (0xA2, 0x26, 0x33)
HOT = (0xE4, 0x3B, 0x44)

FLANGE_ROWS = 9  # unit rows 0-8: the bolted collar, full width
HOUSING_TOP = 10  # first rib row; row 9 is the shadow under the collar
CONTACT_TOP = 11
CONTACT_BOTTOM = 29
BODY_W = 11  # housing x 0-10 (left wall), x 11 the gap, x 12-15 the contact

# Per unit: rust drips (x on the left wall, length) under the collar.
DRIPS = [[(3, 5)], [], [(7, 9), (8, 3)], [(2, 3)]]


def shade(t: int, w: int, lit, mid, dark):
    """Color of column t (0 = leftmost) of a w-wide element lit from the left."""
    if t < 2:
        return lit
    if t >= w - 2:
        return dark
    return mid


def draw(right: bool) -> Image.Image:
    img = Image.new("RGBA", (W, UNIT * UNITS), OUTLINE + (255,))
    px = img.load()

    def put(x: int, y: int, c) -> None:
        # x is in left-wall coordinates; the right wall mirrors the geometry.
        px[W - 1 - x if right else x, y] = c + (255,)

    def span(x0: int, w: int):
        """Columns of a w-wide element starting at left-wall x0, with t
        counted from the element's left edge on screen."""
        xs = list(range(x0, x0 + w))
        screen = sorted(xs, key=lambda x: W - 1 - x if right else x)
        return [(x, screen.index(x)) for x in xs]

    for u in range(UNITS):
        top = u * UNIT
        # Collar.
        for x, t in span(0, W):
            put(x, top + 1, LIGHT if t < W - 1 else MID)
            for y in range(top + 2, top + 7):
                put(x, y, shade(t, W, LIGHT, MID, DARK) if t in (0, W - 1) else MID)
            put(x, top + 7, DARK)
        for bx in (3, 11):
            # A 2x2 bolt: glint top left on screen.
            a, b = (bx, bx + 1) if not right else (bx + 1, bx)
            put(a, top + 3, GLINT)
            put(b, top + 3, LIGHT)
            put(a, top + 4, LIGHT)
            put(b, top + 4, OUTLINE)
        # Housing: chunky ribs, 2 rows of steel and a groove.
        for y in range(top + HOUSING_TOP, top + UNIT - 1):
            r = (y - top - HOUSING_TOP) % 3
            if r == 2:
                continue
            for x, t in span(0, BODY_W):
                if r == 0:
                    put(x, y, shade(t, BODY_W, LIGHT, MID, DARK))
                else:
                    put(x, y, shade(t, BODY_W, MID, DARK, DARK))
        # Live contact: red fins following the ribs.
        for y in range(top + CONTACT_TOP, top + CONTACT_BOTTOM + 1):
            r = (y - top - HOUSING_TOP) % 3
            for x, _t in span(12, 4):
                put(x, y, HOT_DARK if r == 2 else HOT)
        # Rust drips from the collar.
        for x, length in DRIPS[u]:
            for i in range(length):
                put(x, top + 8 + i, RUST if i < 2 else RUST_DARK)
    return img


# Arcs: an overlay sheet of ARC_FRAMES frames, each ARC_W x the tile height,
# lined up with the tile. Bolts jump across a collar from one contact to the
# next, bulging up to ARC_W - W px into the room; sparks spit off the contacts.
ARC_W = 20
ARC_FRAMES = 4
WHITE = (0xFF, 0xFF, 0xFF)
# Per frame: the collars crossed (by the unit whose contact the bolt starts
# from; unit 3's bolt wraps into the next tile) and the units that spark.
ARC_PLAN = [([0, 2], [3]), ([1], [0, 2]), ([3, 1], []), ([2], [1, 3])]
ARC_SEED = 7


def line(a, b):
    """Pixels of a 1 px line from a to b (Bresenham)."""
    (x0, y0), (x1, y1) = a, b
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x1 > x0 else -1), (1 if y1 > y0 else -1)
    err = dx + dy
    out = []
    while True:
        out.append((x0, y0))
        if (x0, y0) == (x1, y1):
            return out
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def draw_arcs(right: bool) -> Image.Image:
    import random

    rng = random.Random(ARC_SEED)
    height = UNIT * UNITS
    sheet = Image.new("RGBA", (ARC_W * ARC_FRAMES, height), (0, 0, 0, 0))
    px = sheet.load()
    for f, (crossings, sparks) in enumerate(ARC_PLAN):
        core: set[tuple[int, int]] = set()
        for u in crossings:
            y0 = u * UNIT + CONTACT_BOTTOM - 2
            y1 = (u + 1) * UNIT + CONTACT_TOP + 2
            points = [(14, y0)]
            y = y0
            while y < y1 - 3:
                y += rng.randint(2, 4)
                points.append((rng.randint(13, ARC_W - 2), y))
            points.append((14, y1))
            for a, b in zip(points, points[1:]):
                core.update(line(a, b))
        for u in sparks:
            y = u * UNIT + rng.randint(CONTACT_TOP + 2, CONTACT_BOTTOM - 2)
            x = W
            for _ in range(rng.randint(2, 3)):
                core.add((x, y))
                x += 1
                y += rng.choice((-1, 0, 1))
            core.add((rng.randint(W + 1, ARC_W - 1), y + rng.choice((-2, 2))))
        glow = set()
        for x, y in core:
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if (nx, ny) not in core and 12 <= nx < ARC_W:
                    glow.add((nx, ny))
        for pixels, color in ((glow, HOT), (core, WHITE)):
            for x, y in pixels:
                if 0 <= x < ARC_W:
                    sx = ARC_W - 1 - x if right else x
                    px[f * ARC_W + sx, y % height] = color + (255,)
    return sheet


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for right in (False, True):
        side = "right" if right else "left"
        for name, image in (("coil_column_%s.png" % side, draw(right)),
                ("coil_column_arcs_%s.png" % side, draw_arcs(right))):
            image.save(OUT / name)
            print(OUT / name)


if __name__ == "__main__":
    main()

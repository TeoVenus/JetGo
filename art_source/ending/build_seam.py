"""Builds game/ending/sprites/dock_seam.png: where the loading dock's slab
ends and the yard begins (`DockSeam` in game/ending/yard.tscn), so the dock
floor does not just stop against the asphalt. Drawn here pixel by pixel in
the scene's own colours, no PixelLab (two inpaints of it came back as a small
copy of the scene, see art_source/ending/dock.md):

- under the slab's end, the building's concrete foundation wall going down
  into the yard's earth, in form-board courses, cracked and rust-stained;
- against it in the earth, stones and roots;
- the slab's end broken: a chipped bottom corner with two rusty rebar ends
  sticking out, a small chip off its top corner;
- where the asphalt starts, an expansion joint with cracks running off it,
  gravel and concrete crumbs on the ground and a tuft of dry dead weeds.

Usage, from the repository root:
    python art_source/ending/build_seam.py

The picture's origin is the slab's end on the floor top (the yard's origin)
at (LEFT, TOP) in it; it is placed at (-LEFT, -TOP) in the yard. The walk line
(the floor's top two rows) is never painted over.
"""

import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game" / "ending" / "sprites" / "dock_seam.png"

LEFT, TOP = 28, 7
W, H = 80, 7 + 176
SEED = 3

C = {k: (*bytes.fromhex(v), 255) for k, v in {
    "black": "181425", "shade": "262b44", "steel": "3a4466", "lit": "5a6988",
    "grime": "3e2731", "rust": "733e39", "rust_lit": "b86f50",
}.items()}

# The slab: 48 px tall from the floor top (its stripes in rows 2-11).
SLAB = 48
# The foundation wall under the slab's end, from x FOUND_L to the seam.
FOUND_L = -22
COURSE = 16
# How far out the slab's broken pieces reach into the yard's face.
CRUMBLE = 40
# Where the earth starts under the asphalt (the ground picture's rubble band
# ends and the flat earth begins about here).
EARTH_TOP = 22


def main() -> None:
    rng = random.Random(SEED)
    img = Image.new("RGBA", (W, H))

    def put(x: int, y: int, colour: str) -> None:
        px, py = x + LEFT, y + TOP
        if 0 <= px < W and 0 <= py < H and not (0 <= y < 2):
            img.putpixel((px, py), C[colour])

    # The foundation wall, under the slab down to the earth's bottom.
    for y in range(SLAB, 176):
        course = (y - SLAB) % COURSE
        for x in range(FOUND_L, 0):
            colour = "steel"
            if x == FOUND_L:
                colour = "lit" if course > 0 else "steel"
            elif x >= -3:
                colour = "shade"
            if course == 0:
                colour = "black"
            elif course == 1:
                colour = "shade"
            put(x, y, colour)
        put(0, y, "black")
    # Form-board tie holes and rust running down from them, and cracks.
    for y0 in range(SLAB + 6, 176, COURSE):
        for x in (FOUND_L + 5, FOUND_L + 14):
            put(x, y0, "black")
            for d in range(1, rng.randint(3, 7)):
                put(x, y0 + d, "grime")
    for start, steps in ((( -9, SLAB + 2), 20), ((-16, SLAB + 40), 14), ((-6, SLAB + 75), 18)):
        x, y = start
        for _ in range(steps):
            put(x, y, "black")
            y += 1
            x += rng.choice((-1, 0, 0, 1))
            x = min(max(x, FOUND_L + 1), -2)

    # Stones and roots in the earth against the wall.
    for _ in range(14):
        x, y = rng.randint(1, 12), rng.randint(EARTH_TOP + 4, 170)
        size = rng.choice((1, 2, 2, 3))
        for dy in range(size):
            for dx in range(size):
                put(x + dx, y + dy, "steel" if dy == 0 and dx < size - 1 else "shade")
    for _ in range(4):
        x, y = 1, rng.randint(EARTH_TOP + 10, 160)
        for _ in range(rng.randint(8, 16)):
            put(x, y, "grime")
            x += 1
            y += rng.choice((0, 0, 1, 1, -1))

    # The slab's end broken: a chipped bottom corner, rebar sticking out.
    chip = [(SLAB - 1 - i, w) for i, w in enumerate((9, 9, 8, 8, 7, 6, 6, 5, 4, 3, 3, 2, 1))]
    for y, w in chip:
        for x in range(-w, 0):
            put(x, y, "black" if x > -w + 1 else "shade")
        put(-w - 1, y, "lit")
    for y, length in ((SLAB - 9, 6), (SLAB - 4, 4)):
        for x in range(-6, length):
            put(x, y, "rust" if x < length - 1 else "rust_lit")
        put(length - 1, y + 1, "rust")
        put(length - 1, y + 2, "grime")
    # A small chip off its top corner, under the walk line, through the stripes.
    for y, w in ((2, 3), (3, 3), (4, 2), (5, 1)):
        for x in range(-w, 0):
            put(x, y, "shade")

    # The expansion joint where the asphalt starts, and cracks running off it.
    for y in range(2, EARTH_TOP):
        put(0, y, "black")
        put(1, y, "grime" if y % 3 else "shade")
    for start, steps in (((2, 4), 14), ((2, 12), 10), ((3, 8), 7)):
        x, y = start
        for _ in range(steps):
            put(x, y, "black")
            x += 1
            y += rng.choice((-1, 0, 0, 1))
            y = min(max(y, 3), EARTH_TOP - 2)

    # The slab crumbling into the yard: broken pieces of it embedded in the
    # asphalt's face beside it, fewer further out, so the dock floor does
    # not stop dead against the asphalt (the ground's top is under the
    # fence's foot here, the faces are what shows).
    for _ in range(70):
        x0 = int(abs(rng.gauss(0, CRUMBLE / 2)))
        if x0 >= CRUMBLE:
            continue
        y0 = rng.randint(3, EARTH_TOP + 12)
        w, h = rng.randint(3, 8), rng.randint(2, 5)
        for dy in range(h):
            for dx in range(w):
                x, y = x0 + 2 + dx, y0 + dy
                if dx == w - 1 or dy == h - 1:
                    colour = "black"
                elif dy == 0 or dx == 0:
                    colour = "lit"
                else:
                    colour = "steel"
                put(x, y, colour)
    # Rebar left in the broken pieces.
    for y, x0, length in ((9, 3, 9), (17, 6, 7)):
        for x in range(x0, x0 + length):
            put(x, y, "rust" if x < x0 + length - 1 else "rust_lit")

    # A crack through the slab's end, from its top down to the chipped corner.
    x = -7
    for y in range(12, SLAB - 10):
        put(x, y, "black")
        if rng.random() < 0.35:
            x += rng.choice((-1, 1))
            x = min(max(x, -10), -4)
            put(x, y, "black")

    # Broken concrete chunks fallen on the ground by the slab, and gravel,
    # thinning out from it.
    for x0, w, h in ((2, 5, 3), (9, 3, 2), (15, 4, 2), (24, 2, 1)):
        for dy in range(h):
            for dx in range(w):
                edge = dx == w - 1 or dy == h - 1
                put(x0 + dx, -1 - dy, "black" if dx == w - 1 and dy == 0 else
                    ("lit" if dy == h - 1 and dx < w - 1 else ("shade" if edge else "steel")))
    for _ in range(30):
        x = int(abs(rng.gauss(0, 12))) + 1
        if x > 40:
            continue
        if not img.getpixel((x + LEFT, TOP - 1))[3]:
            put(x, -1, rng.choice(("lit", "steel", "shade", "shade")))
    # Tufts of dry dead weeds at the joint and a little way out.
    def tuft(x0: int, height: int) -> None:
        for stalk, lean, tall in ((0, -1, height - 2), (1, 0, height), (2, 1, height - 1),
                                  (3, 1, height - 3), (-1, -1, height - 4)):
            x = x0 + stalk
            for i in range(tall):
                y = -1 - i
                xx = x + (lean if i > tall // 2 else 0)
                put(xx, y, "rust_lit" if i >= tall - 2 else ("rust" if i > 0 else "grime"))

    tuft(6, 8)
    tuft(30, 5)
    img.save(OUT)
    print(OUT, img.size, "at", (-LEFT, -TOP))


if __name__ == "__main__":
    main()

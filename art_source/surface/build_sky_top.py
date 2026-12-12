"""Builds game/levels/backgrounds/surface_top.png: the sky above the surface's
picture (surface.md, The sky above), 640x128, shown over the picture's top
edge for the ending's rise into the sky. Drawn the way the picture draws its
sky: flat bands with stepped edges, the picture's top blue `3a4466` turning
deeper `262b44` going up, and long flat high clouds of stacked stepped strips, `68386c` lit from below
in the lower band and `3a4466` in the upper one. Its bottom row meets the
picture's top row (all `3a4466`).

Usage, from the repository root:
    python art_source/surface/build_sky_top.py
"""

import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game" / "levels" / "backgrounds" / "surface_top.png"
W, H = 640, 128
LOW = (0x3A, 0x44, 0x66)
HIGH = (0x26, 0x2B, 0x44)
LIT = (0x68, 0x38, 0x6C)
# The band edge's mean height from the top, and how far its slow steps wander.
EDGE_Y = 64
EDGE_WANDER = 5
# High clouds: (left, top, length, colour) - each a stack of 2-4 stepped
# strips, ragged at the ends, like the picture's own.
CLOUDS = [
    (418, 108, 170, LIT), (40, 112, 130, LIT), (230, 96, 80, LIT), (560, 90, 60, LIT),
    (300, 44, 150, LOW), (20, 30, 100, LOW), (520, 24, 110, LOW),
]
SEED = 7


def steps(rng: random.Random, mean: int, wander: int) -> list[int]:
    """The band edge across the width, drawn like the picture's: slow runs of
    12-60 px at one height, every column jittered by a pixel or so and now and
    then a 2-3 px spike."""
    ys: list[int] = []
    y = mean
    while len(ys) < W:
        y = min(max(y + rng.choice((-2, -1, 1, 2)), mean - wander), mean + wander)
        ys.extend([y] * rng.randint(12, 60))
    out = []
    for base in ys[:W]:
        r = rng.random()
        out.append(base + (0 if r < 0.55 else rng.choice((-1, 1)) if r < 0.92
                           else rng.choice((-3, -2, 2))))
    return out


def ragged(rng: random.Random, img: Image.Image, left: int, right: int, y: int,
           colour: tuple[int, int, int, int]) -> None:
    """One row of cloud from left to right, its ends broken into 1-3 px bits."""
    for x in range(max(left, 0), min(right, W)):
        edge = min(x - left, right - 1 - x)
        if edge < 6 and rng.random() < 0.5 - edge * 0.07:
            continue
        img.putpixel((x, y), colour)


def cloud(img: Image.Image, rng: random.Random, left: int, top: int, length: int,
          colour: tuple[int, int, int, int]) -> None:
    """A cloud: stepped strips stacked upward, each shorter and shifted, the
    widest at the bottom."""
    rows = rng.randint(2, 4)
    l, r = left, left + length
    y = top
    for _ in range(rows):
        thick = rng.randint(1, 2)
        for dy in range(thick):
            ragged(rng, img, l, r, y - dy, colour)
        y -= thick
        shrink = (r - l) // 4
        l += rng.randint(shrink // 3, shrink)
        r -= rng.randint(shrink // 3, shrink)
        if r - l < 12:
            break


def main() -> None:
    rng = random.Random(SEED)
    img = Image.new("RGBA", (W, H), (*LOW, 255))
    edge = steps(rng, EDGE_Y, EDGE_WANDER)
    for x in range(W):
        for y in range(edge[x]):
            img.putpixel((x, y), (*HIGH, 255))
    for left, top, length, colour in CLOUDS:
        cloud(img, rng, left, top, length, (*colour, 255))
    img.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()

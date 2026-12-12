"""Builds game/levels/backgrounds/surface_top.png: the sky above the surface's
picture (surface.md, The sky above), 640x128, shown over the picture's top
edge for the ending's rise into the sky. Drawn the way the picture draws its
sky: flat bands with stepped edges, the picture's top blue `3a4466` turning
deeper `262b44` going up, and long thin high clouds, `68386c` lit from below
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
# The band edge's mean height from the top, and how far its steps wander.
EDGE_Y = 64
EDGE_WANDER = 6
# High clouds: (left, top, length, colour) - each a long streak 1-2 rows
# thick with stepped ends, like the picture's own.
CLOUDS = [
    (418, 104, 150, LIT), (470, 98, 70, LIT), (40, 110, 120, LIT), (230, 92, 60, LIT),
    (300, 40, 140, LOW), (350, 36, 60, LOW), (20, 28, 90, LOW), (520, 22, 100, LOW),
]
SEED = 7


def steps(rng: random.Random, mean: int, wander: int) -> list[int]:
    """A stepped line across the width: runs of 12-60 px at one height."""
    ys: list[int] = []
    y = mean
    while len(ys) < W:
        y = min(max(y + rng.choice((-2, -1, 1, 2)), mean - wander), mean + wander)
        ys.extend([y] * rng.randint(12, 60))
    return ys[:W]


def streak(img: Image.Image, rng: random.Random, left: int, top: int, length: int,
           colour: tuple[int, int, int]) -> None:
    """A thin cloud: a 2-row body with 1-row tails stepping off each end."""
    tail = max(length // 5, 4)
    for x in range(left, min(left + length, W)):
        img.putpixel((x, top), colour)
    for x in range(left + tail, min(left + length - tail, W)):
        img.putpixel((x, top - 1), colour)
    # A short lit underside run on the lower clouds.
    if colour == LIT:
        start = left + rng.randint(tail, max(tail, length // 2))
        for x in range(start, min(start + length // 4, W)):
            img.putpixel((x, top + 1), colour)


def main() -> None:
    rng = random.Random(SEED)
    img = Image.new("RGBA", (W, H), (*LOW, 255))
    edge = steps(rng, EDGE_Y, EDGE_WANDER)
    for x in range(W):
        for y in range(edge[x]):
            img.putpixel((x, y), (*HIGH, 255))
    for left, top, length, colour in CLOUDS:
        streak(img, rng, left, top, length, (*colour, 255))
    img.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()

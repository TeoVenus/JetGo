"""Builds the yard's perimeter fence: screen 7's right screen wall above the
dock floor (art_source/wall/fence.md).

Cuts PixelLab concept A (fence_concept_pixellab.png, an inpaint into the
screen's right edge, fence_concept_source.png) out of the sky, cleans it and
adds the live parts: a red clamp on each insulator and arcs crackling from
clamp to clamp. Light from the top left. Then the gate swinging open once
the power is off (fence_gate_pixellab.png): its first frame the fence with
the clamps dark.

Usage, from the repository root:
    python art_source/wall/fence.py
"""

import random
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
HERE = ROOT / "art_source" / "wall"
OUT = ROOT / "game" / "wall" / "sprites"
sys.path.insert(0, str(ROOT / "art_source" / "ending"))
sys.path.insert(0, str(HERE))

from build_relief import remap, snap  # noqa: E402
from coil_column import HOT, HOT_DARK, WHITE, line  # noqa: E402

W = 16
HEIGHT = 148
# Where the wall's strip is in the concept (the inpaint's mask).
STRIP_X = 48
# Sky colours left over from the cut-out, dropped; colours a wall never uses.
SKY = {(0xEA, 0xD4, 0xAA), (0xE4, 0xA6, 0x72), (0xD7, 0x76, 0x43)}
DARKEN = {"c0cbdc": "8b9bb4"}
# Rows of the insulators' middles; each gets a live clamp on its tip.
CLAMPS = [27, 46, 65, 84, 103, 121]

# Colours of the dead fence and the open gate, from the live ones and from
# what the gate's animation brought in (no red once the power is off).
DEAD = {"e43b44": "733e39", "a22633": "3e2731"}
GATE = {"c0cbdc": "8b9bb4", "68386c": "3e2731", "a22633": "3e2731", "be4a2f": "733e39",
        "193c3e": "262b44"}
GATE_FRAME = (128, HEIGHT)
# Where the fence sits in a gate frame, from the frame's left.
GATE_FENCE_X = 4

ARC_W = 20
ARC_FRAMES = 4
# Per frame: the gaps crossed (by the clamp a bolt starts from) and the
# clamps that spark.
ARC_PLAN = [([0, 3], [5]), ([2], [0, 4]), ([4, 1], []), ([3], [1, 2])]
ARC_SEED = 11


def fence() -> Image.Image:
    concept = snap(Image.open(HERE / "fence_concept_pixellab.png").convert("RGBA"))
    source = Image.open(HERE / "fence_concept_source.png").convert("RGBA")
    out = Image.new("RGBA", (W, HEIGHT))
    for y in range(HEIGHT):
        for x in range(W):
            p = concept.getpixel((STRIP_X + x, y))
            if p[:3] != source.getpixel((STRIP_X + x, y))[:3] and p[:3] not in SKY:
                out.putpixel((x, y), p)
    out = remap(out, DARKEN)
    for c in CLAMPS:
        for y in range(c - 1, c + 2):
            out.putpixel((0, y), HOT + (255,))
            out.putpixel((1, y), (HOT if y < c + 1 else HOT_DARK) + (255,))
    return out


def arcs() -> Image.Image:
    """Frames of ARC_W x HEIGHT, the fence at x ARC_W - W; bolts jump from
    clamp to clamp, bulging up to ARC_W - W px into the room."""
    rng = random.Random(ARC_SEED)
    inset = ARC_W - W
    sheet = Image.new("RGBA", (ARC_W * ARC_FRAMES, HEIGHT))
    px = sheet.load()
    for f, (gaps, sparks) in enumerate(ARC_PLAN):
        core: set[tuple[int, int]] = set()
        for g in gaps:
            y0, y1 = CLAMPS[g] + 2, CLAMPS[g + 1] - 2
            points = [(inset, y0)]
            y = y0
            while y < y1 - 3:
                y += rng.randint(2, 4)
                points.append((rng.randint(0, inset + 1), y))
            points.append((inset, y1))
            for a, b in zip(points, points[1:]):
                core.update(line(a, b))
        for s in sparks:
            x, y = inset - 1, CLAMPS[s] + rng.choice((-1, 0, 1))
            for _ in range(rng.randint(2, 3)):
                core.add((x, y))
                x -= 1
                y += rng.choice((-1, 0, 1))
        glow = set()
        for x, y in core:
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if (nx, ny) not in core and 0 <= nx <= inset + 1:
                    glow.add((nx, ny))
        for pixels, color in ((glow, HOT), (core, WHITE)):
            for x, y in pixels:
                if 0 <= x < ARC_W and 0 <= y < HEIGHT:
                    px[f * ARC_W + x, y] = color + (255,)
    return sheet


def gate(live: Image.Image) -> Image.Image:
    """The dead fence, then the gate swinging open: frames of GATE_FRAME."""
    raw = Image.open(HERE / "fence_gate_pixellab.png").convert("RGBA")
    sheet = remap(snap(raw), GATE)
    sheet.paste(Image.new("RGBA", GATE_FRAME), (0, 0))
    sheet.paste(remap(live, DEAD), (GATE_FENCE_X, 0))
    return sheet


def main() -> None:
    live = fence()
    for name, image in (("fence_right.png", live), ("fence_arcs_right.png", arcs()),
            ("fence_gate_right.png", gate(live))):
        image.save(OUT / name)
        print(OUT / name)


if __name__ == "__main__":
    main()

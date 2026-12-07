"""Builds the Cooling and Ventilation wall sheet: the plain tile, then the
pressure gauge with its needle redrawn at several angles, so the gauges on
the wall are not all the same, then any other feature tiles as they are.

The dial face is found as the gauge's face colour flooded from inside the
dial; everything enclosed by it (the old needle and hub) is painted over in
the face colour, then a new needle and hub are drawn.

Usage, from the repository root:
    python art_source/backgrounds/cooling_ventilation_gauges.py \
        game/levels/backgrounds/cooling_ventilation_wall.png \
        art_source/backgrounds/cooling_ventilation_wall_gauge.png \
        game/levels/backgrounds/cooling_ventilation_wall.png         art_source/backgrounds/cooling_ventilation_wall_valve.png
(arguments: the plain tile or a sheet starting with it, the gauge tile, the
sheet to write, then other feature tiles). Pass --preview <png> to also
write an 8x enlargement of the gauges.
"""

import math
import sys

from PIL import Image

TILE = 128
FACE = (0x5A, 0x69, 0x88, 255)
NEEDLE = (0x18, 0x14, 0x25, 255)
HUB = (0x26, 0x2B, 0x44, 255)
HUB_LIGHT = (0x3A, 0x44, 0x66, 255)
# A point on the dial face, away from the old needle.
FACE_SEED = (52, 70)
# Needle directions in degrees, counter-clockwise from 3 o'clock: a dial
# reads clockwise from about 8 o'clock (empty) to 4 o'clock (full).
ANGLES = [210, 130, 70, 10]


def face_disc(image: Image.Image) -> set[tuple[int, int]]:
    """The dial face with everything it encloses."""
    pixels = image.load()
    face = set()
    stack = [FACE_SEED]
    while stack:
        x, y = stack.pop()
        if (x, y) in face or pixels[x, y] != FACE:
            continue
        face.add((x, y))
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    disc = set()
    for y in {y for _, y in face}:
        row = [x for x, yy in face if yy == y]
        disc |= {(x, y) for x in range(min(row), max(row) + 1)}
    return disc


def line(x0: int, y0: int, x1: int, y1: int) -> list[tuple[int, int]]:
    """Bresenham: a clean one-pixel line."""
    points = []
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
    while True:
        points.append((x0, y0))
        if (x0, y0) == (x1, y1):
            return points
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def draw_needle(image: Image.Image, disc: set[tuple[int, int]], angle: float) -> None:
    pixels = image.load()
    for point in disc:
        pixels[point] = FACE
    cx = round(sum(x for x, _ in disc) / len(disc))
    cy = round(sum(y for _, y in disc) / len(disc))
    radius = math.sqrt(len(disc) / math.pi)
    dx, dy = math.cos(math.radians(angle)), -math.sin(math.radians(angle))
    length = radius - 3
    tip = (round(cx + dx * length), round(cy + dy * length))
    tail = (round(cx - dx * 3), round(cy - dy * 3))
    for point in line(tail[0], tail[1], tip[0], tip[1]):
        pixels[point] = NEEDLE
    # A thicker base: the line again, one pixel to the side, up to a third.
    side = (round(-dy), round(dx))
    third = (round(cx + dx * length / 3), round(cy + dy * length / 3))
    for x, y in line(cx, cy, third[0], third[1]):
        pixels[x + side[0], y + side[1]] = NEEDLE
    # Round hub: a dark plus with a lit pixel at its top left.
    for ox, oy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)]:
        pixels[cx + ox, cy + oy] = HUB if abs(ox) + abs(oy) < 2 else NEEDLE
    pixels[cx - 1, cy - 1] = HUB_LIGHT
    pixels[cx, cy] = NEEDLE


def main(plain_path: str, gauge_path: str, out_path: str, extras: list[str], preview: str | None) -> None:
    plain = Image.open(plain_path).convert("RGBA").crop((0, 0, TILE, TILE))
    gauge = Image.open(gauge_path).convert("RGBA")
    disc = face_disc(gauge)
    sheet = Image.new("RGBA", (TILE * (1 + len(ANGLES) + len(extras)), TILE))
    sheet.paste(plain, (0, 0))
    for index, angle in enumerate(ANGLES):
        tile = gauge.copy()
        draw_needle(tile, disc, angle)
        sheet.paste(tile, (TILE * (index + 1), 0))
    for index, path in enumerate(extras):
        sheet.paste(Image.open(path).convert("RGBA"), (TILE * (1 + len(ANGLES) + index), 0))
    sheet.save(out_path)
    if preview:
        crop = Image.new("RGBA", (64 * len(ANGLES), 64))
        for index in range(len(ANGLES)):
            crop.paste(sheet.crop((TILE * (index + 1) + 32, 32, TILE * (index + 1) + 96, 96)), (64 * index, 0))
        crop.resize((crop.width * 8, crop.height * 8), Image.NEAREST).save(preview)


if __name__ == "__main__":
    args = sys.argv[1:]
    preview = None
    if "--preview" in args:
        at = args.index("--preview")
        preview = args[at + 1]
        del args[at : at + 2]
    main(args[0], args[1], args[2], args[3:], preview)

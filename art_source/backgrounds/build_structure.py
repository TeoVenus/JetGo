"""Draws each section's structure layer (see docs/ART.md, Structure): the
building's frame seen between the back wall and the platforms, scrolling at
three quarters of the camera's speed for depth.

Every sheet is 640 px wide, the width of the view, and one period (128 px)
tall, and repeats with no seam top to bottom: whatever leaves the bottom
edge comes back in at the top. Only verticals and diagonals, never a flat
top that could read as a place to stand; darker than the platforms, lit only
on the left edges (light from the top left, like everything in the game).

- Reactor Core: two braced towers of I-beam columns down the shaft's sides.
- Cooling and Ventilation: vertical pipe runs with flanges and wall clamps.
- Control Room: vertical cable-ladder trays full of cable bundles.
- Loading Bay: the hall's old laced steel columns.

Deterministic. Usage, from the repository root:
    python art_source/backgrounds/build_structure.py
Writes game/levels/backgrounds/<section>_structure.png.
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game" / "levels" / "backgrounds"

WIDTH = 640
PERIOD = 128
CLEAR = (0, 0, 0, 0)


def color(hex_code: str) -> tuple[int, int, int, int]:
    return tuple(int(hex_code[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


INK = color("181425")
DARK = color("262b44")
MID = color("3a4466")
RUST = color("3e2731")
TEAL = color("193c3e")


def wrapped(*passes) -> Image.Image:
    """Draws each pass on three periods and keeps the middle one, so anything
    drawn across the period's edges comes back in on the other side. Each
    pass gets the drawing and the y where a period starts, and runs over all
    three periods before the next pass, so a later pass is drawn on top."""
    tall = Image.new("RGBA", (WIDTH, PERIOD * 3), CLEAR)
    d = ImageDraw.Draw(tall)
    for draw_band in passes:
        for k in (0, 1, 2):
            draw_band(d, k * PERIOD)
    return tall.crop((0, PERIOD, WIDTH, PERIOD * 2))


# Reactor Core: braced towers of I-beam columns.

COLUMN = 14
GAP = 56


def i_beam(d: ImageDraw.ImageDraw, x: int, top: int, shift: int) -> None:
    """An I-beam seen from the front: two flanges and the web between, with
    a bolted splice plate where two lengths meet."""
    d.rectangle([x, top, x + COLUMN - 1, top + PERIOD - 1], fill=INK)
    d.line([x, top, x, top + PERIOD - 1], fill=MID)
    d.line([x + 3, top, x + 3, top + PERIOD - 1], fill=DARK)
    d.line([x + COLUMN - 4, top, x + COLUMN - 4, top + PERIOD - 1], fill=DARK)
    for y in range(6, PERIOD, 16):
        for rx in (x + 1, x + COLUMN - 2):
            d.point((rx, top + (y + shift) % PERIOD), fill=DARK)
    plate = top + (60 + shift) % PERIOD
    d.rectangle([x - 2, plate, x + COLUMN + 1, plate + 7], fill=INK)
    d.line([x - 2, plate, x + COLUMN + 1, plate], fill=MID)
    for bx in (x + 5, x + 8):
        for by in (plate + 2, plate + 5):
            d.point((bx, by), fill=DARK)
    d.point((x + 5, plate + 8), fill=RUST)
    d.point((x + 5, plate + 9), fill=RUST)


def brace(d: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int) -> None:
    d.line([x0, y0, x1, y1], fill=INK, width=4)
    d.line([x0, y0 - 2, x1, y1 - 2], fill=DARK, width=1)


TOWERS = ((22, 0), (WIDTH - 22 - (2 * COLUMN + GAP), PERIOD // 2))


def reactor_core() -> Image.Image:
    def braces(d: ImageDraw.ImageDraw, top: int) -> None:
        for x, shift in TOWERS:
            left, right = x, x + COLUMN + GAP
            half = PERIOD // 2
            for k in (0, 1):
                y = top + shift + k * half
                brace(d, left + COLUMN, y, right, y + half)
                brace(d, left + COLUMN, y + half, right, y)

    def columns(d: ImageDraw.ImageDraw, top: int) -> None:
        for x, shift in TOWERS:
            i_beam(d, x, top, shift)
            i_beam(d, x + COLUMN + GAP, top, shift)

    return wrapped(braces, columns)


# Cooling and Ventilation: vertical pipe runs.

def pipe(d: ImageDraw.ImageDraw, x: int, width: int, top: int, flange: int, clamps: list[int]) -> None:
    """A vertical pipe lit from the left, a bolted flange at `flange` and wall
    clamps at `clamps` (y within the period, from `top`)."""
    d.rectangle([x, top, x + width - 1, top + PERIOD - 1], fill=INK)
    d.line([x + 1, top, x + 1, top + PERIOD - 1], fill=MID)
    d.rectangle([x + 2, top, x + 1 + max(1, width // 4), top + PERIOD - 1], fill=DARK)
    for c in clamps:
        y = top + c
        d.rectangle([x - 3, y, x + width + 2, y + 2], fill=INK)
        d.line([x - 3, y, x - 1, y], fill=DARK)
        d.point((x - 2, y + 1), fill=MID)
        d.point((x + width + 1, y + 1), fill=DARK)
    y = top + flange
    d.rectangle([x - 3, y, x + width + 2, y + 5], fill=INK)
    d.line([x - 3, y, x + width + 2, y], fill=MID)
    d.line([x - 3, y, x - 3, y + 5], fill=MID)
    for bx in range(x - 1, x + width + 1, 4):
        d.point((bx, y + 3), fill=DARK)
    d.point((x + width // 2, y + 6), fill=RUST)


def cooling_ventilation() -> Image.Image:
    def band(d: ImageDraw.ImageDraw, top: int) -> None:
        pipe(d, 40, 16, top, 20, [84])
        pipe(d, 62, 10, top, 52, [100])
        pipe(d, 556, 24, top, 88, [24])
        pipe(d, 588, 8, top, 40, [104])

    return wrapped(band)


# Control Room: cable-ladder trays.

def cable_tray(d: ImageDraw.ImageDraw, x: int, width: int, top: int, cables: list[tuple[int, tuple]], ties: list[int]) -> None:
    """A cable ladder up the wall: two side rails, rungs behind the cables
    every 16 px, the cables running straight up inside, tied at `ties`."""
    for y in range(4, PERIOD, 16):
        d.line([x, top + y, x + width - 1, top + y], fill=INK, width=2)
    # Packed side by side, each 3 px: its own shade, then a dark right edge.
    for offset, shade in cables:
        d.rectangle([x + offset, top, x + offset + 1, top + PERIOD - 1], fill=shade)
        d.line([x + offset + 2, top, x + offset + 2, top + PERIOD - 1], fill=INK)
    for rail in (x - 3, x + width):
        d.rectangle([rail, top, rail + 2, top + PERIOD - 1], fill=INK)
        d.line([rail, top, rail, top + PERIOD - 1], fill=MID)
    for t in ties:
        y = top + t
        d.line([x, y, x + width - 1, y], fill=MID)
        d.line([x, y + 1, x + width - 1, y + 1], fill=INK)


def control_room() -> Image.Image:
    def band(d: ImageDraw.ImageDraw, top: int) -> None:
        cable_tray(d, 38, 30, top,
                   [(2, DARK), (5, TEAL), (8, DARK), (11, MID), (14, DARK), (17, TEAL),
                    (20, DARK), (23, MID)],
                   [40, 104])
        cable_tray(d, 566, 22, top,
                   [(3, TEAL), (6, DARK), (9, MID), (12, DARK), (15, TEAL)],
                   [72])
        # A conduit beside the right tray.
        d.rectangle([598, top, 602, top + PERIOD - 1], fill=INK)
        d.line([598, top, 598, top + PERIOD - 1], fill=MID)
        for y in (16, 80):
            d.rectangle([596, top + y, 604, top + y + 3], fill=INK)
            d.line([596, top + y, 604, top + y], fill=DARK)

    return wrapped(band)


# Loading Bay: laced steel columns.

def laced_column(d: ImageDraw.ImageDraw, x: int, width: int, top: int, shift: int) -> None:
    """Two channel chords joined by zigzag lacing bars, the old riveted way,
    with a batten plate across both chords once a period."""
    chord = 5
    inner_left, inner_right = x + chord, x + width - chord - 1
    step = 16
    for k in range(-1, PERIOD // step + 1):
        y = top + shift + k * step
        a, b = (inner_left, inner_right) if k % 2 == 0 else (inner_right, inner_left)
        d.line([a, y, b, y + step], fill=INK, width=2)
    for cx in (x, x + width - chord):
        d.rectangle([cx, top, cx + chord - 1, top + PERIOD - 1], fill=INK)
        d.line([cx, top, cx, top + PERIOD - 1], fill=MID)
        d.line([cx + 2, top, cx + 2, top + PERIOD - 1], fill=DARK)
    y = top + (shift + 48) % PERIOD
    d.rectangle([x - 1, y, x + width, y + 9], fill=INK)
    d.line([x - 1, y, x + width, y], fill=MID)
    d.line([x - 1, y, x - 1, y + 9], fill=MID)
    for bx in (x + 2, x + width - 3):
        for by in (y + 3, y + 6):
            d.point((bx, by), fill=DARK)
    d.point((x + 2, y + 10), fill=RUST)
    d.point((x + 2, y + 11), fill=RUST)


def loading_bay() -> Image.Image:
    def band(d: ImageDraw.ImageDraw, top: int) -> None:
        laced_column(d, 44, 26, top, 0)
        laced_column(d, 572, 26, top, PERIOD // 2)

    return wrapped(band)


SECTIONS = {
    "reactor_core": reactor_core,
    "cooling_ventilation": cooling_ventilation,
    "control_room": control_room,
    "loading_bay": loading_bay,
}

ENDESGA = {color(h) for h in ("181425", "262b44", "3a4466", "3e2731", "193c3e")}


def main() -> None:
    for name, draw in SECTIONS.items():
        sheet = draw()
        assert sheet.size == (WIDTH, PERIOD)
        for pixel in sheet.get_flattened_data():
            assert pixel == CLEAR or pixel in ENDESGA, f"{name}: off palette {pixel}"
        path = OUT / f"{name}_structure.png"
        sheet.save(path)
        print(path, sheet.size)


if __name__ == "__main__":
    main()

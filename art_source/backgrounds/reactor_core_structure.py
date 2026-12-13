"""Draws the Reactor Core's structure layer (see docs/ART.md, Structure):
the shaft's steel frame, two braced towers of I-beam columns down its sides,
seen between the back wall and the catwalks. Drawn darker than the catwalks'
own trusses (lit only on the columns' left edges), so it sits behind them.

The sheet is 640 px wide, the width of the view, and one period tall: it
repeats with no seam top to bottom (every line that leaves the bottom edge
comes back in at the top). The right tower is a half period lower than the
left, so the two never brace in step.

Deterministic. Usage, from the repository root:
    python art_source/backgrounds/reactor_core_structure.py
Writes game/levels/backgrounds/reactor_core_structure.png.
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game" / "levels" / "backgrounds" / "reactor_core_structure.png"

WIDTH = 640
PERIOD = 128
COLUMN = 14
GAP = 56


def color(hex_code: str) -> tuple[int, int, int, int]:
    return tuple(int(hex_code[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


INK = color("181425")
DARK = color("262b44")
MID = color("3a4466")
RUST = color("3e2731")


def column(d: ImageDraw.ImageDraw, x: int, shift: int) -> None:
    """An I-beam seen from the front: two flanges and the web between."""
    d.rectangle([x, 0, x + COLUMN - 1, PERIOD - 1], fill=INK)
    d.line([x, 0, x, PERIOD - 1], fill=MID)
    d.line([x + 3, 0, x + 3, PERIOD - 1], fill=DARK)
    d.line([x + COLUMN - 4, 0, x + COLUMN - 4, PERIOD - 1], fill=DARK)
    for y in range(6, PERIOD, 16):
        for rx in (x + 1, x + COLUMN - 2):
            d.point((rx, (y + shift) % PERIOD), fill=DARK)
    # A splice plate where two lengths of column are bolted together.
    top = (60 + shift) % PERIOD
    d.rectangle([x - 2, top, x + COLUMN + 1, top + 7], fill=INK)
    d.line([x - 2, top, x + COLUMN + 1, top], fill=MID)
    for bx in (x + 5, x + 8):
        for by in (top + 2, top + 5):
            d.point((bx, by), fill=DARK)
    d.point((x + 5, top + 8), fill=RUST)
    d.point((x + 5, top + 9), fill=RUST)


def brace(d: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int) -> None:
    d.line([x0, y0, x1, y1], fill=INK, width=4)
    d.line([x0, y0 - 2, x1, y1 - 2], fill=DARK, width=1)


def tower(sheet: Image.Image, x: int, shift: int) -> None:
    """Two columns with X bracing between them, every half period, shifted
    down by `shift` and wrapped, so the sheet still repeats."""
    layer = Image.new("RGBA", (WIDTH, PERIOD * 3), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    left, right = x, x + COLUMN + GAP
    half = PERIOD // 2
    for k in range(-1, 7):
        y = PERIOD + shift + k * half
        brace(d, left + COLUMN, y, right, y + half)
        brace(d, left + COLUMN, y + half, right, y)
    band = layer.crop((0, PERIOD, WIDTH, PERIOD * 2))
    sheet.alpha_composite(band)
    d = ImageDraw.Draw(sheet)
    column(d, left, shift)
    column(d, right, shift)


def main() -> None:
    sheet = Image.new("RGBA", (WIDTH, PERIOD), (0, 0, 0, 0))
    tower(sheet, 22, 0)
    tower(sheet, WIDTH - 22 - (2 * COLUMN + GAP), PERIOD // 2)
    sheet.save(OUT)
    print(OUT, sheet.size)


if __name__ == "__main__":
    main()

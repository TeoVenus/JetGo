"""Draws the shock hazard sign by the Reactor Core fences (docs/ART.md, Safety signs).

A red-bordered warning triangle with a lightning bolt over a small plate reading
"SHOCK / HAZARD", like a road sign with its supplementary plate, in the colors of
the 12x12 warning plates on the fences (game/wall/sprites/sign_*.png): white field
with a steel shade, red border with a dark red shade, dark outline. Lit from the
top left. Run from the repository root:

    python art_source/signs/shock_hazard.py
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).parent.parent.parent
OUT = ROOT / "game" / "safety_sign" / "sprites" / "shock_hazard.png"
FONT = ImageFont.truetype(str(ROOT / "game" / "shared" / "fonts" / "m6x11.ttf"), 16)
CAP_HEIGHT = 11


def rgba(hex_color: str) -> tuple[int, int, int, int]:
    return tuple(bytes.fromhex(hex_color)) + (255,)


OUTLINE = rgba("181425")
RED = rgba("e43b44")
RED_SHADE = rgba("a22633")
FIELD = rgba("ffffff")
FIELD_SHADE = rgba("c0cbdc")
INK = rgba("181425")

WIDTH = 52
TRIANGLE_WIDTH = 41
TRIANGLE_HEIGHT = 36
TRIANGLE_BORDER = 4
GAP = 2
PLATE_HEIGHT = 35
PLATE_BORDER = 2
LINE_GAP = 3
LINES = ["SHOCK", "HAZARD"]

# The bolt, in the triangle's field, by rows: (left, right) lit columns,
# relative to the triangle's centre column.
BOLT = [
    (1, 3), (0, 3), (0, 2), (-1, 2), (-1, 1), (-2, 1), (-3, 3), (-2, 3),
    (-1, 2), (-1, 1), (-2, 1), (-2, 0), (-3, 0), (-3, -1),
]


def half_width(row: int) -> float:
    """Half the triangle's width at `row`, its apex one pixel wide."""
    return row * (TRIANGLE_WIDTH - 1) / 2 / (TRIANGLE_HEIGHT - 1)


def triangle(image: Image.Image, left: int) -> None:
    px = image.load()
    centre = left + TRIANGLE_WIDTH // 2

    def inside(x: int, y: int, inset: float) -> bool:
        # Inset measured across the slanted sides (about 2.2 px per px of width).
        if y < 0 or y >= TRIANGLE_HEIGHT:
            return False
        h = half_width(y) - inset * 1.12
        return abs(x - centre) <= h + 0.5 and y <= TRIANGLE_HEIGHT - 1 - inset

    for y in range(TRIANGLE_HEIGHT):
        for x in range(left, left + TRIANGLE_WIDTH):
            if not inside(x, y, 0):
                continue
            if not inside(x, y, 1):
                px[x, y] = OUTLINE
            elif not inside(x, y, 1 + TRIANGLE_BORDER):
                # Light from the top left: the right side and the base in shade.
                shade = x > centre and not inside(x + 1, y, 1) or y >= TRIANGLE_HEIGHT - 2
                px[x, y] = RED_SHADE if shade else RED
            else:
                shade = not inside(x + 1, y, 1 + TRIANGLE_BORDER) or not inside(x, y + 1, 1 + TRIANGLE_BORDER)
                px[x, y] = FIELD_SHADE if shade else FIELD
    top = 13
    for i, (a, b) in enumerate(BOLT):
        for dx in range(a, b + 1):
            px[centre + dx, top + i] = INK


def plate(image: Image.Image, top: int) -> None:
    draw = ImageDraw.Draw(image)
    right, bottom = WIDTH - 1, top + PLATE_HEIGHT - 1
    draw.rectangle((0, top, right, bottom), fill=OUTLINE)
    draw.rectangle((1, top + 1, right - 1, bottom - 1), fill=RED_SHADE)
    draw.rectangle((1, top + 1, right - 2, bottom - 2), fill=RED)
    inner = (1 + PLATE_BORDER, top + 1 + PLATE_BORDER, right - 1 - PLATE_BORDER, bottom - 1 - PLATE_BORDER)
    draw.rectangle(inner, fill=FIELD_SHADE)
    draw.rectangle((inner[0], inner[1], inner[2] - 1, inner[3] - 1), fill=FIELD)
    draw.fontmode = "1"
    block = len(LINES) * CAP_HEIGHT + (len(LINES) - 1) * LINE_GAP
    y = inner[1] + (inner[3] - inner[1] + 1 - block) // 2
    for line in LINES:
        width = int(FONT.getlength(line)) - 1
        assert width <= inner[2] - inner[0] - 1, line
        draw.text(((WIDTH - width) // 2, y), line, font=FONT, fill=INK)
        y += CAP_HEIGHT + LINE_GAP


def main() -> None:
    image = Image.new("RGBA", (WIDTH, TRIANGLE_HEIGHT + GAP + PLATE_HEIGHT), (0, 0, 0, 0))
    triangle(image, (WIDTH - TRIANGLE_WIDTH) // 2)
    plate(image, TRIANGLE_HEIGHT + GAP)
    image.save(OUT)
    print(OUT.name, image.size)


if __name__ == "__main__":
    main()

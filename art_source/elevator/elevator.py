"""Builds game/elevator/sprites/elevator.png from the PixelLab cabin.

Run from this folder: python elevator.py

Input: elevator_pixellab.png, the picked candidate cropped to the cabin
(48x62, doors shut). It is roomier in the game: plain columns in the middle
of each door and a plain row of the door height are repeated (WIDEN, RAISE),
so the worker (48 px tall with his hat) fits through the doorway. Output,
one sheet the elevator draws regions of:

- (0, 0, 56, 70): the frame, its door hole transparent.
- (56, 0, 40, 51): the two shut doors, 20 px each, left then right.
- (0, 70, 56, 4): the floor slab, drawn under the cabin's floor line.

Keep DOORS in step with Elevator.DOORS in game/elevator/elevator.gd.
"""
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent.parent / "game" / "elevator" / "sprites" / "elevator.png"

# Columns of the drawing repeated, mirrored about the middle (one in each
# door), and how many times each; the row repeated, and how many times.
WIDEN = ((12, 4), (35, 4))
RAISE = (30, 8)
# The doors in the roomier cabin: x, y, width, height.
DOORS = (8, 18, 40, 51)
FLOOR_DEPTH = 4

OUTLINE = (0x18, 0x14, 0x25, 255)
STEEL_DARK = (0x3A, 0x44, 0x66, 255)
STEEL = (0x5A, 0x69, 0x88, 255)
STEEL_LIGHT = (0x8B, 0x9B, 0xB4, 255)


def main() -> None:
    cabin = roomier(Image.open(HERE / "elevator_pixellab.png").convert("RGBA"))
    width, height = cabin.size
    x, y, w, h = DOORS
    sheet = Image.new("RGBA", (width + w, height + FLOOR_DEPTH), (0, 0, 0, 0))

    frame = cabin.copy()
    frame.paste((0, 0, 0, 0), (x, y, x + w, y + h))
    sheet.paste(frame, (0, 0))
    sheet.paste(cabin.crop((x, y, x + w, y + h)), (width, 0))

    # The floor slab: lit top edge, steel, a dark underside, outlined ends.
    rows = [STEEL_LIGHT, STEEL, STEEL_DARK, OUTLINE]
    for row, color in enumerate(rows):
        for column in range(width):
            edge = column in (0, width - 1)
            sheet.putpixel((column, height + row), OUTLINE if edge else color)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    print(f"wrote {OUT} ({sheet.width}x{sheet.height})")


def roomier(cabin: Image.Image) -> Image.Image:
    """The cabin with WIDEN's columns and RAISE's row repeated."""
    # The rightmost column first, so the others keep their place.
    for column, times in sorted(WIDEN, reverse=True):
        strip = cabin.crop((column, 0, column + 1, cabin.height))
        wider = Image.new("RGBA", (cabin.width + times, cabin.height))
        wider.paste(cabin.crop((0, 0, column + 1, cabin.height)), (0, 0))
        for k in range(times):
            wider.paste(strip, (column + 1 + k, 0))
        wider.paste(cabin.crop((column + 1, 0, cabin.width, cabin.height)), (column + 1 + times, 0))
        cabin = wider
    row, times = RAISE
    strip = cabin.crop((0, row, cabin.width, row + 1))
    taller = Image.new("RGBA", (cabin.width, cabin.height + times))
    taller.paste(cabin.crop((0, 0, cabin.width, row + 1)), (0, 0))
    for k in range(times):
        taller.paste(strip, (0, row + 1 + k))
    taller.paste(cabin.crop((0, row + 1, cabin.width, cabin.height)), (0, row + 1 + times))
    return taller


if __name__ == "__main__":
    main()

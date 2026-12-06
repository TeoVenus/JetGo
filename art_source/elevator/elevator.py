"""Builds game/elevator/sprites/elevator.png from the PixelLab cabin.

Run from this folder: python elevator.py

Input: elevator_pixellab.png, the picked candidate cropped to the cabin
(48x62, doors shut). Output, one sheet the elevator draws regions of:

- (0, 0, 48, 62): the frame, its door hole transparent.
- (48, 0, 32, 43): the two shut doors, 16 px each, left then right.
- (0, 62, 48, 4): the floor slab, drawn under the cabin's floor line.

Keep DOORS in step with Elevator.DOORS in game/elevator/elevator.gd.
"""
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent.parent / "game" / "elevator" / "sprites" / "elevator.png"

# The doors in the cabin image: x, y, width, height.
DOORS = (8, 18, 32, 43)
FLOOR_DEPTH = 4

OUTLINE = (0x18, 0x14, 0x25, 255)
STEEL_DARK = (0x3A, 0x44, 0x66, 255)
STEEL = (0x5A, 0x69, 0x88, 255)
STEEL_LIGHT = (0x8B, 0x9B, 0xB4, 255)


def main() -> None:
    cabin = Image.open(HERE / "elevator_pixellab.png").convert("RGBA")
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


if __name__ == "__main__":
    main()

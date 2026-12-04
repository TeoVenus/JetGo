"""Builds the teeter, game/player/sprites/worker_teeter.png: 4 frames of
48x64, left to right, facing right, feet on the bottom row (the planted back
boot on the same pixels as in worker_idle.png).

From worker_teeter_pixellab.png (see worker_teeter.md): 9 frames of 72x92 in
a 3x3 grid, the idle frame first, sitting at IDLE_AT. Frames FRAMES make one
windmill of his arm: back, up, forward and low, down. The back-arm frame's
fingertips reach a pixel past the canvas: their outline is drawn a pixel in.

Run: python art_source/player/worker_teeter.py
"""

from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
SPRITES = HERE.parents[1] / "game/player/sprites"

CELL = (72, 92)
COLUMNS = 3
IDLE_AT = (12, 14)
W, H = 48, 64
FRAMES = [1, 2, 5, 6]
OUTLINE = (0x18, 0x14, 0x25, 255)


def main() -> None:
    sheet = Image.open(HERE / "worker_teeter_pixellab.png").convert("RGBA")
    out = Image.new("RGBA", (W * len(FRAMES), H))
    for k, i in enumerate(FRAMES):
        x, y = (i % COLUMNS) * CELL[0], (i // COLUMNS) * CELL[1]
        cell = sheet.crop((x, y, x + CELL[0], y + CELL[1]))
        frame = cell.crop((IDLE_AT[0], IDLE_AT[1], IDLE_AT[0] + W, IDLE_AT[1] + H))
        # Outline cut off at the left or right edge: redraw it on the edge column.
        for edge, outside in ((0, IDLE_AT[0] - 1), (W - 1, IDLE_AT[0] + W)):
            for row in range(H):
                if cell.getpixel((outside, IDLE_AT[1] + row))[3]:
                    frame.putpixel((edge, row), OUTLINE)
        out.paste(frame, (k * W, 0))
    assert set(out.getchannel("A").get_flattened_data()) <= {0, 255}
    out.save(SPRITES / "worker_teeter.png")
    print("wrote", SPRITES / "worker_teeter.png")


if __name__ == "__main__":
    main()

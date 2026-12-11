"""Builds the worker's relief clips for the ending (art_source/ending/relief.md).

Usage, from the repository root:
    python art_source/ending/build_relief.py

Reads the PixelLab sheets in art_source/ending/raw/ (3x3 grids of 64x92
frames, frame 0 the start frame given, the 48x64 idle sprite sitting at
(8, 14) in each) and writes to game/ending/sprites/:
- worker_unmask.png: frames 1-8 of the unmask clip, 48x64 each in a row.
- worker_kneel.png: frames 1-8 of the kneel clip.
- worker_kneel_breathe.png: the kneel's last frame, then the same with his
  upper body (above BREATH_CUT) raised 1 px: the breath while kneeling.
Every frame is cropped so the feet stay on the player's pixel (bottom row,
x 24), its colours snapped to Endesga 32 and its alpha set fully on or off.
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "art_source" / "ending" / "raw"
OUT = ROOT / "game" / "ending" / "sprites"

FRAME = (64, 92)
CROP = (8, 14, 56, 78)
# Rows from here down stay put in the breath: the knees, the boots and the
# mask on the ground. Above it (the belt up) the body rises.
BREATH_CUT = 54

ENDESGA_32 = [
    "181425", "262b44", "3a4466", "5a6988", "8b9bb4", "c0cbdc", "ffffff", "3e2731",
    "733e39", "be4a2f", "d77643", "e4a672", "ead4aa", "b86f50", "a22633", "e43b44",
    "ff0044", "f77622", "feae34", "fee761", "63c74d", "3e8948", "265c42", "193c3e",
    "124e89", "0099db", "2ce8f5", "68386c", "b55088", "f6757a", "e8b796", "c28569",
]
PALETTE = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in ENDESGA_32]


def snap(image: Image.Image) -> Image.Image:
    out = Image.new("RGBA", image.size)
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = image.getpixel((x, y))
            if a < 128:
                continue
            nearest = min(PALETTE, key=lambda p: (p[0] - r) ** 2 + (p[1] - g) ** 2 + (p[2] - b) ** 2)
            out.putpixel((x, y), (*nearest, 255))
    return out


def frames(sheet_name: str) -> list[Image.Image]:
    sheet = Image.open(RAW / sheet_name).convert("RGBA")
    columns = sheet.width // FRAME[0]
    count = columns * (sheet.height // FRAME[1])
    result = []
    for i in range(count):
        x, y = (i % columns) * FRAME[0], (i // columns) * FRAME[1]
        frame = sheet.crop((x, y, x + FRAME[0], y + FRAME[1]))
        box = frame.getbbox()
        assert box is None or (box[0] >= CROP[0] and box[2] <= CROP[2] and box[3] <= CROP[3]), \
            f"{sheet_name} frame {i} leaves the 48x64 crop: {box}"
        result.append(snap(frame.crop(CROP)))
    return result


def row(images: list[Image.Image]) -> Image.Image:
    strip = Image.new("RGBA", (48 * len(images), 64))
    for i, image in enumerate(images):
        strip.paste(image, (48 * i, 0))
    return strip


def inhale(base: Image.Image) -> Image.Image:
    raised = base.copy()
    upper = base.crop((0, 1, 48, BREATH_CUT))
    raised.paste(Image.new("RGBA", (48, BREATH_CUT)), (0, 0))
    raised.paste(upper, (0, 0))
    # The row left open just above the cut keeps the body joined to the knees.
    raised.paste(base.crop((0, BREATH_CUT - 1, 48, BREATH_CUT)), (0, BREATH_CUT - 1))
    return raised


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    unmask = frames("unmask_pixellab.png")
    kneel = frames("kneel_pixellab.png")
    row(unmask[1:]).save(OUT / "worker_unmask.png")
    row(kneel[1:]).save(OUT / "worker_kneel.png")
    row([kneel[-1], inhale(kneel[-1])]).save(OUT / "worker_kneel_breathe.png")


if __name__ == "__main__":
    main()

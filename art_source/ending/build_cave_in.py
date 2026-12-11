"""Builds the loading bay's cave-in in the ending (art_source/ending/cave_in.md).

Usage, from the repository root:
    python art_source/ending/build_cave_in.py

Reads raw/cave_in_pixellab.png (13 frames of 128x256 in a row, frame 0 the
dock door's lower part as given) and writes game/ending/sprites/cave_in.png:
frames 1-12 in a row, colours snapped to Endesga 32 and darkened to the
background's values (docs/ART.md, Color roles), alpha fully on or off.
"""

from pathlib import Path

from PIL import Image

from build_relief import PALETTE, snap

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "art_source" / "ending" / "raw" / "cave_in_pixellab.png"
OUT = ROOT / "game" / "ending" / "sprites" / "cave_in.png"

FRAME = (128, 256)
# Colours too bright or too red for the background, and what they become.
DARKEN = {
    "8b9bb4": "5a6988",
    "c0cbdc": "5a6988",
    "e4a672": "b86f50",
    "d77643": "b86f50",
    "a22633": "733e39",
}


def rgb(hex_color: str) -> tuple[int, int, int]:
    return tuple(int(hex_color[i:i + 2], 16) for i in (0, 2, 4))


def main() -> None:
    sheet = Image.open(RAW).convert("RGBA")
    count = sheet.width // FRAME[0]
    darken = {rgb(k): rgb(v) for k, v in DARKEN.items()}
    out = Image.new("RGBA", (FRAME[0] * (count - 1), FRAME[1]))
    for i in range(1, count):
        frame = snap(sheet.crop((FRAME[0] * i, 0, FRAME[0] * (i + 1), FRAME[1])))
        pixels = frame.load()
        for y in range(frame.height):
            for x in range(frame.width):
                r, g, b, a = pixels[x, y]
                if a and (r, g, b) in darken:
                    pixels[x, y] = (*darken[(r, g, b)], 255)
        out.paste(frame, (FRAME[0] * (i - 1), 0))
    out.save(OUT)
    assert all(p[:3] in PALETTE for p in out.get_flattened_data() if p[3])


if __name__ == "__main__":
    main()

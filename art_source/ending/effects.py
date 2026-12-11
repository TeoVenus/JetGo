"""Builds the ending's drawn effects from PixelLab VFX exports
(art_source/ending/effects.md): each export is a grid of frames, written as
one row of frames to game/ending/sprites/, colours snapped to Endesga 32 and
alpha on or off.

- door_dust.png: the dust cloud rolling out of the dock door as it caves in.
- jetpack_puff.png: the jetpack's last coughs of smoke as it dies.

Usage, from the repository root:
    python art_source/ending/effects.py
"""

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
HERE = ROOT / "art_source" / "ending"
OUT = ROOT / "game" / "ending" / "sprites"
sys.path.insert(0, str(HERE))

from build_relief import snap  # noqa: E402

# Each effect: its export, the size of a frame, the export's columns and the
# frames kept (the export's trailing blank ones dropped).
EFFECTS = {
    "door_dust": ("door_dust_vfx.png", (202, 99), 6, 28),
    "jetpack_puff": ("jetpack_puff_vfx.png", (51, 57), 5, 18),
}


def strip(export: Path, frame: tuple[int, int], columns: int, frames: int) -> Image.Image:
    """The export's first `frames` frames (a grid, `columns` wide) in a row."""
    grid = snap(Image.open(export).convert("RGBA"))
    w, h = frame
    sheet = Image.new("RGBA", (w * frames, h))
    for i in range(frames):
        x, y = (i % columns) * w, (i // columns) * h
        sheet.paste(grid.crop((x, y, x + w, y + h)), (i * w, 0))
    return sheet


def main() -> None:
    for name, (raw, frame, columns, frames) in EFFECTS.items():
        strip(HERE / "raw" / raw, frame, columns, frames).save(OUT / f"{name}.png")
        print(OUT / f"{name}.png")


if __name__ == "__main__":
    main()

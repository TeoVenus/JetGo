"""Builds the ending's drawn effects from PixelLab VFX exports
(art_source/ending/effects.md): each export is a grid of frames, written as
one row of frames to game/ending/sprites/, colours snapped to Endesga 32 and
alpha on or off.

- door_dust.png: the dust cloud rolling out of the dock door as it caves in.
- jetpack_puff.png: the jetpack's last coughs of smoke as it dies.
- cave_in_debris.png: chunks of the facade raining down from above as it caves in.
- cave_in_birds.png: a flock startled up out of the ruins by the cave-in.
- sky_embers.png: embers and dust drifting up the smoke in the low sun (a loop).

Long clips are written as a grid instead (too wide for a texture as a row).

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

# Each effect: its export, the size of a frame, the export's columns, the
# first frame kept and how many (blank frames dropped), and the columns of
# the sheet written (its frames in rows of that many; 0 = one row).
EFFECTS = {
    "door_dust": ("door_dust_vfx.png", (202, 99), 6, 0, 28, 0),
    "jetpack_puff": ("jetpack_puff_vfx.png", (51, 57), 5, 0, 18, 0),
    "cave_in_birds": ("cave_in_birds_vfx.png", (600, 300), 7, 1, 47, 6),
    "cave_in_debris": ("cave_in_debris_vfx.png", (136, 312), 6, 2, 27, 0),
    "sky_embers": ("sky_embers_vfx.png", (320, 252), 7, 0, 48, 8),
}


def sheet(export: Path, frame: tuple[int, int], columns: int, first: int, frames: int,
          columns_out: int) -> Image.Image:
    """Frames `first` to `first + frames` of the export (a grid, `columns`
    wide) in rows of `columns_out` (0 = all in one row)."""
    grid = snap(Image.open(export).convert("RGBA"))
    w, h = frame
    per_row = columns_out or frames
    out = Image.new("RGBA", (w * per_row, h * -(-frames // per_row)))
    for i in range(frames):
        k = first + i
        x, y = (k % columns) * w, (k // columns) * h
        out.paste(grid.crop((x, y, x + w, y + h)), ((i % per_row) * w, (i // per_row) * h))
    return out


def main() -> None:
    for name, args in EFFECTS.items():
        raw, *rest = args
        sheet(HERE / "raw" / raw, *rest).save(OUT / f"{name}.png")
        print(OUT / f"{name}.png")


if __name__ == "__main__":
    main()

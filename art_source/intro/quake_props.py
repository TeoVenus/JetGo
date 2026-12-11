"""Builds the things the opening's quake breaks on screen 1
(art_source/intro/quake_props.md), into game/intro/sprites/, colours snapped
to Endesga 32 and alpha on or off:

- ceiling_chunk.png: the chunk of ceiling that crashes down beside him.
- cable.png: the snapped power cable hanging on the wall over the reactor.
- cable_sparks.png: its frayed end spitting sparks, frames in a row.
- steam_leak.png: steam hissing up from the reactor's base pipe, a loop,
  frames in a row.
- chunk_dust.png: the dust the chunk kicks up where it lands, frames in a row.

Usage, from the repository root:
    python art_source/intro/quake_props.py
"""

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "art_source" / "intro" / "raw"
OUT = ROOT / "game" / "intro" / "sprites"
sys.path.insert(0, str(ROOT / "art_source" / "ending"))

from build_relief import snap  # noqa: E402
from effects import strip  # noqa: E402

# Each effect: its PixelLab VFX export, the size of a frame, the export's
# columns and its frames.
EFFECTS = {
    "cable_sparks": ("cable_sparks_vfx.png", (37, 43), 3, 7),
    "steam_leak": ("steam_leak_vfx.png", (18, 47), 4, 12),
    "chunk_dust": ("chunk_dust_vfx.png", (44, 37), 4, 9),
}


def main() -> None:
    chunk = snap(Image.open(RAW / "ceiling_chunk_pixellab.png").convert("RGBA"))
    chunk.crop(chunk.getbbox()).save(OUT / "ceiling_chunk.png")
    snap(Image.open(RAW / "cable_pixellab.png").convert("RGBA")).save(OUT / "cable.png")
    for name, (raw, frame, columns, frames) in EFFECTS.items():
        strip(RAW / raw, frame, columns, frames).save(OUT / f"{name}.png")
    print("written to", OUT)


if __name__ == "__main__":
    main()

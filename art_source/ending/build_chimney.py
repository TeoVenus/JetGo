"""Builds the chimney that topples far off in the ending (art_source/ending/chimney.md).

Usage, from the repository root:
    python art_source/ending/build_chimney.py

Reads raw/chimney_pixellab.png (9 frames of 192x200 in a row: frame 0 the
chimney standing, cut out of its inpaint into the sky, then its fall) and
writes game/ending/sprites/chimney.png, the same frames snapped to Endesga 32
and kept to the sky's colours, alpha fully on or off.
"""

from pathlib import Path

from PIL import Image

from build_relief import PALETTE, remap, snap

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "art_source" / "ending" / "raw" / "chimney_pixellab.png"
OUT = ROOT / "game" / "ending" / "sprites" / "chimney.png"

# Colours outside the sky's (docs/ART.md, Color roles: the surface), and the
# sky colour each becomes.
TO_SKY = {
    "ffffff": "ead4aa",
    "e8b796": "ead4aa",
    "fee761": "ead4aa",
    "feae34": "e4a672",
    "f77622": "d77643",
    "be4a2f": "d77643",
    "c28569": "b86f50",
    "8b9bb4": "733e39",
    "5a6988": "733e39",
}


def main() -> None:
    out = remap(snap(Image.open(RAW).convert("RGBA")), TO_SKY)
    out.save(OUT)
    assert all(p[:3] in PALETTE for p in out.get_flattened_data() if p[3])


if __name__ == "__main__":
    main()

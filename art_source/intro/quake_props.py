"""Builds the things the opening's quake breaks on screen 1
(art_source/intro/quake_props.md), into game/intro/sprites/, colours snapped
to Endesga 32 and alpha on or off:

- ceiling_chunk.png: the chunk of ceiling that crashes down beside him.
- cable.png: the snapped power cable hanging on the wall over the reactor.
- cable_sparks.png: its frayed end spitting sparks, frames in a row.
- steam_leak.png: steam hissing up from the reactor's base pipe, a loop,
  frames in a row.
- chunk_dust.png: the dust the chunk kicks up where it lands, frames in a row.
- control_panel.png: the reactor's instrument panel on the wall under the
  right catwalk (its lamps are drawn by control_panel.gd): cut out of the
  PixelLab inpaint into screen 1's wall (raw/control_panel_source.png, the
  spot as it was), row by row between its outermost changed pixels, its
  highlights taken down to the background's lightest value.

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

from build_relief import remap, snap  # noqa: E402
from effects import strip  # noqa: E402

# Each effect: its PixelLab VFX export, the size of a frame, the export's
# columns and its frames.
EFFECTS = {
    "cable_sparks": ("cable_sparks_vfx.png", (37, 43), 3, 7),
    "steam_leak": ("steam_leak_vfx.png", (18, 47), 4, 12),
    "chunk_dust": ("chunk_dust_vfx.png", (44, 37), 4, 9),
}


# Where the panel is in the inpaint: the mask's top left, and the rows and
# columns it can take.
PANEL_MASK = (16, 60)
PANEL_ROWS = range(3, 55)
PANEL_COLUMNS = range(20, 90)
# Background: never brighter than 5a6988 (docs/ART.md, Color roles).
PANEL_DARKEN = {"c0cbdc": "5a6988", "8b9bb4": "5a6988"}


def control_panel() -> Image.Image:
    source = Image.open(RAW / "control_panel_source.png").convert("RGBA")
    inpaint = snap(Image.open(RAW / "control_panel_pixellab.png").convert("RGBA"))
    mx, my = PANEL_MASK
    spans = {}
    for y in PANEL_ROWS:
        changed = [x for x in PANEL_COLUMNS
                   if inpaint.getpixel((mx + x, my + y))[:3] != source.getpixel((mx + x, my + y))[:3]]
        spans[y] = (min(changed), max(changed))
    left = min(a for a, _ in spans.values())
    right = max(b for _, b in spans.values())
    panel = Image.new("RGBA", (right - left + 1, len(PANEL_ROWS)))
    for y, (a, b) in spans.items():
        for x in range(a, b + 1):
            panel.putpixel((x - left, y - PANEL_ROWS.start), inpaint.getpixel((mx + x, my + y)))
    return remap(panel, PANEL_DARKEN)


def main() -> None:
    chunk = snap(Image.open(RAW / "ceiling_chunk_pixellab.png").convert("RGBA"))
    chunk.crop(chunk.getbbox()).save(OUT / "ceiling_chunk.png")
    snap(Image.open(RAW / "cable_pixellab.png").convert("RGBA")).save(OUT / "cable.png")
    for name, (raw, frame, columns, frames) in EFFECTS.items():
        strip(RAW / raw, frame, columns, frames).save(OUT / f"{name}.png")
    control_panel().save(OUT / "control_panel.png")
    print("written to", OUT)


if __name__ == "__main__":
    main()

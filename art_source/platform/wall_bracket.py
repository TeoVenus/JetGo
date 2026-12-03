"""Builds the wall bracket texture from the PixelLab drawing.

Source of game/platform/wall_bracket.png, 48x32: a 33 px truss piece that
repeats along the beam (x 0-32) and the wall plate (x 33-47), drawn for a
right wall; game/platform/platform.gd mirrors it for the left wall.

The PixelLab girder (wall_bracket_pixellab.png, see wall_bracket.md) repeats
every 33 px (only a few pixels differ from one triangle to the next); its wall
plate is x 113-127. Run from this folder with Pillow:

    python wall_bracket.py
"""
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent.parent / "game" / "platform" / "wall_bracket.png"
TRUSS_X, TRUSS_W = 33, 33   # one triangle of the truss
PLATE_X, PLATE_W = 113, 15  # the bolted wall plate

src = Image.open(HERE / "wall_bracket_pixellab.png").convert("RGBA")
tex = Image.new("RGBA", (TRUSS_W + PLATE_W, src.height))
tex.paste(src.crop((TRUSS_X, 0, TRUSS_X + TRUSS_W, src.height)), (0, 0))
tex.paste(src.crop((PLATE_X, 0, PLATE_X + PLATE_W, src.height)), (TRUSS_W, 0))
assert set(tex.getchannel("A").getextrema()) <= {0, 255}
tex.save(OUT)
print("wrote", OUT)

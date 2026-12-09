"""Builds the Loading Bay wall sheet, game/levels/backgrounds/loading_bay_wall.png:
one row of 128x128 tiles, the plain tile then the features.

Each feature is an object PixelLab drew on its own (cand/<name>.png, 56x56,
transparent) set in the middle of the plain tile (the wall's feature area,
x and y 36-91, so the tile's edges stay the plain tile's), standing on a
dark pallet-rack beam drawn under it, so it never floats on the wall. The
object is shaded one step down its ramp (SHADE), so it stays background.

Usage, from the repository root: python art_source/backgrounds/loading_bay/build_sheet.py
"""
from PIL import Image

HERE = "art_source/backgrounds/loading_bay/"
OUT = "game/levels/backgrounds/loading_bay_wall.png"
FEATURES = ["cand/forklift_4", "cand/pallet_1", "cand/pallet_8"]
AREA = (36, 36, 92, 92)
# Every object color one step darker: drawn as is they outshine the wall.
SHADE = {
    "b86f50": "733e39",
    "733e39": "3e2731",
    "3e2731": "181425",
    "5a6988": "3a4466",
}
BEAM = "262b44"
BEAM_TOP = "3a4466"
BEAM_UNDER = "181425"


def rgba(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def feature(plain, name):
    tile = plain.copy()
    obj = Image.open(HERE + name + ".png").convert("RGBA")
    px = obj.load()
    shade = {rgba(a): rgba(b) for a, b in SHADE.items()}
    for y in range(obj.height):
        for x in range(obj.width):
            if px[x, y][3] and px[x, y] in shade:
                px[x, y] = shade[px[x, y]]
    obj = obj.crop(obj.getbbox())
    x0, y0, x1, y1 = AREA
    beam_top = y1 - 4
    # Centered, standing on the beam.
    left = x0 + (x1 - x0 - obj.width) // 2
    tile.alpha_composite(obj, (left, beam_top - obj.height))
    t = tile.load()
    for x in range(x0, x1):
        t[x, beam_top] = rgba(BEAM_TOP)
        t[x, beam_top + 1] = rgba(BEAM)
        t[x, beam_top + 2] = rgba(BEAM)
        t[x, beam_top + 3] = rgba(BEAM_UNDER)
    return tile


plain = Image.open(HERE + "loading_bay_plain.png").convert("RGBA")
sheet = Image.new("RGBA", ((1 + len(FEATURES)) * 128, 128))
sheet.paste(plain, (0, 0))
for i, name in enumerate(FEATURES):
    sheet.paste(feature(plain, name), ((i + 1) * 128, 0))
sheet.save(OUT)
print(OUT, sheet.size)

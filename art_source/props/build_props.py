"""Builds the ending's props, game/props/sprites/<section>/<name>.png, from the
PixelLab candidates in art_source/props/raw/<section>/frame_<i>.png (see
art_source/props/props.md and docs/ART.md, Props).

Each pick is cut free of the floor strip some candidates were drawn standing
on (bottom rows spanning most of the canvas), cropped to its own pixels and
checked: Endesga 32 only, every pixel fully opaque or fully transparent.

Usage, from the repository root: python art_source/props/build_props.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "art_source" / "props" / "raw"
OUT = ROOT / "game" / "props" / "sprites"

ENDESGA = set(
    "181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc ffffff 3e2731 733e39 be4a2f "
    "d77643 e4a672 ead4aa b86f50 a22633 e43b44 ff0044 f77622 feae34 fee761 "
    "63c74d 3e8948 265c42 193c3e 124e89 0099db 2ce8f5 68386c b55088 f6757a "
    "e8b796 c28569".split()
)

# section: {name: candidate index}, from raw/<section>_32/ (32 px candidates,
# drawn at the worker's scale; the 64 px set in raw/<section>/ came out too big).
# The level sections' picks were dropped with their props (see props.md).
PICKS = {
    "ending": {
        "pallet_jack": 0, "pallets_leaning": 1, "cone_lying": 2, "rubble": 3,
        "flat_boxes": 4, "bucket": 5, "weeds_small": 6, "grass_clump": 7,
        "weeds_crack": 8, "dock_bumper": 9, "broken_crate": 10,
        "asphalt_chunks": 11, "hose_coil": 12, "tarp_pile": 13,
        "sign_down": 14, "box": 15, "bollard": 16, "bin_toppled": 17,
        "gravel": 18, "drum_lying": 19, "bricks": 20, "tall_weeds": 21,
        "puddle": 22, "sack": 24, "tyres": 25, "pallet": 26, "planks": 28,
        "shrub": 29, "wheelbarrow": 31, "drum": 52,
    },
}

# Some candidates were drawn on a strip of floor (rows running from edge to
# edge of the canvas at the bottom), against a wall corner (a thin line apart
# from the prop) or with a few stray stripe pixels: all are cut away. Strips
# go by rows; lines and strays by size: outside the ending, whose weeds are
# made of many small blades, only shapes at least a tenth of the biggest stay.
EDGE = 3
KEEP_SHARE = 0.1


def trimmed(img: Image.Image, loose: bool) -> Image.Image:
    w, h = img.size
    px = img.load()

    def row_spans(y: int) -> bool:
        return any(px[x, y][3] for x in range(EDGE)) and any(px[x, y][3] for x in range(w - EDGE, w))

    bottom = img.getbbox()[3]
    while bottom > h * 3 // 4 and row_spans(bottom - 1):
        for x in range(w):
            px[x, bottom - 1] = (0, 0, 0, 0)
        bottom -= 1
    if not loose:
        shapes = _shapes(img)
        biggest = max(len(shape) for shape in shapes)
        for shape in shapes:
            if len(shape) < biggest * KEEP_SHARE:
                for x, y in shape:
                    px[x, y] = (0, 0, 0, 0)
    return img.crop(img.getbbox())


def _shapes(img: Image.Image) -> list[list[tuple[int, int]]]:
    """The opaque pixels in 8-connected groups."""
    w, h = img.size
    px = img.load()
    seen = set()
    shapes = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] and (x, y) not in seen:
                shape, todo = [], [(x, y)]
                seen.add((x, y))
                while todo:
                    cx, cy = todo.pop()
                    shape.append((cx, cy))
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] and (nx, ny) not in seen:
                                seen.add((nx, ny))
                                todo.append((nx, ny))
                shapes.append(shape)
    return shapes


def check(img: Image.Image, name: str) -> None:
    for r, g, b, a in img.get_flattened_data():
        assert a in (0, 255), f"{name}: soft alpha"
        if a:
            assert f"{r:02x}{g:02x}{b:02x}" in ENDESGA, f"{name}: off palette"


def main() -> None:
    for section, picks in PICKS.items():
        (OUT / section).mkdir(parents=True, exist_ok=True)
        for name, index in picks.items():
            img = trimmed(Image.open(RAW / f"{section}_32" / f"frame_{index}.png").convert("RGBA"), section == "ending")
            check(img, name)
            path = OUT / section / f"{name}.png"
            img.save(path)
            print(path.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()

"""Builds the worker's relief in the ending (art_source/ending/relief.md).

Usage, from the repository root:
    python art_source/ending/build_relief.py

Reads the PixelLab sheets in art_source/ending/raw/ (grids of frames, frame 0
the start frame given) and the player's own sprites, and writes to
game/ending/sprites/, every frame 64x64 with the feet on (32, 64), colours
snapped to Endesga 32 and alpha fully on or off:
- worker_jetpack_off.png: frames 1-8 of the jetpack clip; the last is the
  worker without his pack and the pack standing on the ground behind him
  (the charging rack's jetpack, its hook and strap ends cleaned off).
- worker_unmask.png: frames 1-8 of the mask clip; the dropped mask lifted
  onto the ground, the last frame the inpainted face (raw/face2_pixellab.png)
  with the mask on the ground.
- worker_kneel.png: frames 1-8 of the kneel clip.
- worker_kneel_breathe.png: the kneel's last frame, then the same with the
  body above BREATH_CUT raised 1 px.
- ground_jetpack.png: the jetpack left behind him toppling over onto its
  side, TOPPLE_FRAMES frames of TOPPLE_SIZE: the first is the pack as the
  jetpack clip leaves it, the last the lying pack (raw/jetpack_lying_pixellab.png,
  mirrored), the ones between raw/jetpack_topple_pixellab.png.
- ground_mask.png: the mask on the ground (raw/mask_dropped_pixellab.png),
  also put into the mask clip's last two frames where the dropped mask lands.
Both are left there once dropped (their top-left in a frame printed: the yard
puts the sprites there), so the later clips need not draw them.
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
HERE = ROOT / "art_source" / "ending"
RAW = HERE / "raw"
OUT = ROOT / "game" / "ending" / "sprites"

SIZE = 64
# The 48x64 sprites (no pack, face) sit this far right in a 64x64 frame.
PAD_X = 8
# Each clip: its sheet, the size of a frame in it, and where the 64x64
# start frame sits in each frame.
CLIPS = {
    "jetpack_off": ("packoff_pixellab.png", (84, 92), (10, 14)),
    "unmask": ("unmask3_pixellab.png", (68, 96), (2, 16)),
    "kneel": ("kneel3_pixellab.png", (64, 92), (0, 14)),
}
# The dropped mask in the unmask clip's frame 7: the box it lies in, and how
# far it fell through the floor.
MASK_BOX = (41, 51, 57, 66)
MASK_SINK = 1
# Where the jetpack left on the ground sits in a frame (top-left).
GROUND_JETPACK = (3, 36)
# The topple's frames, and where the standing pack sits in one (top-left).
TOPPLE_SIZE = (48, 32)
TOPPLE_FRAMES = 9
TOPPLE_UPRIGHT = (33, 4)
# Rows from here down stay put in the kneeling breath (the belt down).
BREATH_CUT = 52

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


def remap(image: Image.Image, colors: dict[str, str]) -> Image.Image:
    """The image with each colour in `colors` (hex) replaced by its value."""
    rgb = {tuple(int(k[i:i + 2], 16) for i in (0, 2, 4)): tuple(int(v[i:i + 2], 16) for i in (0, 2, 4))
           for k, v in colors.items()}
    out = image.copy()
    pixels = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = pixels[x, y]
            if a and (r, g, b) in rgb:
                pixels[x, y] = (*rgb[(r, g, b)], 255)
    return out


def widen(image: Image.Image) -> Image.Image:
    frame = Image.new("RGBA", (SIZE, SIZE))
    frame.paste(image, (PAD_X, 0))
    return frame


def clip(name: str) -> list[Image.Image]:
    sheet_name, (width, height), (ox, oy) = CLIPS[name]
    sheet = Image.open(RAW / sheet_name).convert("RGBA")
    columns = sheet.width // width
    result = []
    for i in range(columns * (sheet.height // height)):
        x, y = (i % columns) * width, (i // columns) * height
        result.append(snap(sheet.crop((x + ox, y + oy, x + ox + SIZE, y + oy + SIZE + MASK_SINK))))
    return result


def row(images: list[Image.Image]) -> Image.Image:
    strip = Image.new("RGBA", (SIZE * len(images), SIZE))
    for i, image in enumerate(images):
        strip.paste(image.crop((0, 0, SIZE, SIZE)), (SIZE * i, 0))
    return strip


def inhale(base: Image.Image) -> Image.Image:
    raised = base.copy()
    raised.paste(Image.new("RGBA", (SIZE, BREATH_CUT)), (0, 0))
    raised.paste(base.crop((0, 1, SIZE, BREATH_CUT)), (0, 0))
    # The row left open just above the cut keeps the body joined to the knees.
    raised.paste(base.crop((0, BREATH_CUT - 1, SIZE, BREATH_CUT)), (0, BREATH_CUT - 1))
    return raised


def standing_jetpack() -> Image.Image:
    """The jetpack off the opening's charging rack, standing on the ground:
    without the rack's hook over it, its strap ends steel, not skin."""
    hung = Image.open(ROOT / "game" / "intro" / "sprites" / "jetpack_hung.png").convert("RGBA")
    jetpack = hung.crop(hung.getbbox())
    jetpack.paste(Image.new("RGBA", (jetpack.width, 1)), (0, 0))
    jetpack = remap(jetpack, {"ead4aa": "8b9bb4"})
    return jetpack.crop(jetpack.getbbox())


def topple(jetpack: Image.Image) -> Image.Image:
    """The standing jetpack tipping over onto its side, frames left to right."""
    w, h = TOPPLE_SIZE
    raw = snap(Image.open(RAW / "jetpack_topple_pixellab.png").convert("RGBA"))
    lying = snap(Image.open(RAW / "jetpack_lying_pixellab.png").convert("RGBA"))
    lying = lying.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    lying = lying.crop(lying.getbbox())
    sheet = raw.copy()
    first = Image.new("RGBA", TOPPLE_SIZE)
    first.alpha_composite(jetpack, TOPPLE_UPRIGHT)
    last = Image.new("RGBA", TOPPLE_SIZE)
    last.alpha_composite(lying, (w - 3 - lying.width, h - lying.height))
    sheet.paste(first, (0, 0))
    sheet.paste(last, ((TOPPLE_FRAMES - 1) * w, 0))
    return sheet


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    nopack = widen(Image.open(ROOT / "art_source" / "intro" / "worker_nopack.png").convert("RGBA"))
    face = widen(snap(Image.open(RAW / "face2_pixellab.png").convert("RGBA")))
    jetpack = standing_jetpack()
    off = clip("jetpack_off")[1:]
    off[-1] = nopack.copy()
    off[-1].alpha_composite(jetpack, GROUND_JETPACK)
    row(off).save(OUT / "worker_jetpack_off.png")
    topple(jetpack).save(OUT / "ground_jetpack.png")

    unmask = clip("unmask")[1:]
    dropped = unmask[6]
    old = dropped.crop(MASK_BOX)
    box = old.getbbox()
    mask = snap(Image.open(RAW / "mask_dropped_pixellab.png").convert("RGBA"))
    mask = mask.crop(mask.getbbox())
    # On the ground where the clip's own mask lands, its bottom row on the floor.
    ground_mask = (MASK_BOX[0] + box[0], SIZE - mask.height)
    mask.save(OUT / "ground_mask.png")
    box_size = (MASK_BOX[2] - MASK_BOX[0], MASK_BOX[3] - MASK_BOX[1])
    dropped.paste(Image.new("RGBA", box_size), MASK_BOX[:2])
    dropped.alpha_composite(mask, ground_mask)
    unmask[-1] = face
    unmask[-1].alpha_composite(mask, ground_mask)
    row(unmask).save(OUT / "worker_unmask.png")
    topple_at = (GROUND_JETPACK[0] - TOPPLE_UPRIGHT[0], GROUND_JETPACK[1] - TOPPLE_UPRIGHT[1])
    print("in a frame: ground_jetpack at", topple_at, "ground_mask at", ground_mask)

    kneel = clip("kneel")[1:]
    row(kneel).save(OUT / "worker_kneel.png")
    row([kneel[-1], inhale(kneel[-1])]).save(OUT / "worker_kneel_breathe.png")


if __name__ == "__main__":
    main()

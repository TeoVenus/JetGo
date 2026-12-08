"""Builds the safety signs on the Reactor Core back wall (docs/ART.md, Safety signs).

From the PixelLab plate (plate_pixellab_1.png) and pictograms (pictogram_*_pixellab.png), see
safety_signs.md. The plate is reshaped into each sign's portrait size by cutting and
repeating clean strips of whole pixels (never scaled): narrowed by cutting plain
columns, its header band deepened and its body lengthened by repeating plain rows.
The plate is recolored into the back wall's own steel, the band filled, and the
words stenciled in m6x11 at 16 px, its native pixel size, so every letter is crisp. Run
from the repository root:

    python art_source/signs/safety_signs.py
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).parent
ROOT = HERE.parent.parent
OUT = ROOT / "game" / "safety_sign" / "sprites"
FONT = ImageFont.truetype(str(ROOT / "game" / "shared" / "fonts" / "m6x11.ttf"), 16)
CAP_HEIGHT = 11

INK = (0x18, 0x14, 0x25, 255)

# The plate in plate_pixellab_1.png (its bounding box); rows and columns below
# are in that crop. Its rim is 3 rows deep at the top; the header band (left
# open, transparent) runs over rows 3-15, the enamel body over rows 16-52.
PLATE_BOX = (21, 2, 139, 59)
BAND_ROWS = (3, 15)
BODY_ROWS = (16, 52)
INNER_LEFT = 4
# Where plain columns are cut to narrow the plate. A band row repeated to deepen the
# band (between the bolts' rust drips) and a plain body row repeated to
# lengthen the body.
CUT_COLUMNS = 30
BAND_ROW = 10
BAND_EXTRA = 2
BODY_ROW = 42

# The enamel recolored into the back wall's own values (docs/ART.md, Color
# roles: Background), so the sign sits on the wall like its hatches and vents
# and never outshines a platform: the plate the wall's lit steel, its stains
# and rust the wall's dark rust.
WALL = {
    (0xEA, 0xD4, 0xAA, 255): (0x3A, 0x44, 0x66, 255),
    (0xE4, 0xA6, 0x72, 255): (0x3E, 0x27, 0x31, 255),
    (0xB8, 0x6F, 0x50, 255): (0x3E, 0x27, 0x31, 255),
}
# Every sign's header band and the word in it.
BAND = (0x26, 0x2B, 0x44, 255)
HEADER_INK = (0x5A, 0x69, 0x88, 255)

PICTOGRAM_TEXT_GAP = 5
LINE_GAP = 3

SIGNS = {
    # Screen 2, read the gauge.
    "check_thrust": {
        "header": "NOTICE",
        "lines": ["CHECK THRUST", "EVERY JUMP"],
        "pictogram": "pictogram_gauge_pixellab.png",
        "size": (100, 96),
    },
    # Screen 5, full power.
    "overcharge": {
        "header": "CAUTION",
        "lines": ["DO NOT", "OVERCHARGE"],
        "pictogram": "pictogram_blast_pixellab.png",
        "size": (100, 96),
    },
}


def cut_columns(image: Image.Image, at: int, count: int) -> Image.Image:
    out = Image.new("RGBA", (image.width - count, image.height))
    out.paste(image.crop((0, 0, at, image.height)), (0, 0))
    out.paste(image.crop((at + count, 0, image.width, image.height)), (at, 0))
    return out


def repeat_row(image: Image.Image, row: int, count: int) -> Image.Image:
    out = Image.new("RGBA", (image.width, image.height + count))
    out.paste(image.crop((0, 0, image.width, row)), (0, 0))
    strip = image.crop((0, row, image.width, row + 1))
    for i in range(count):
        out.paste(strip, (0, row + i))
    out.paste(image.crop((0, row, image.width, image.height)), (0, row + count))
    return out


def plate(size: tuple[int, int]) -> tuple[Image.Image, tuple[int, int], tuple[int, int]]:
    """The plate reshaped to `size` in the wall's colors, its band and body rows."""
    image = Image.open(HERE / "plate_pixellab_1.png").convert("RGBA").crop(PLATE_BOX)
    width_cut = image.width - size[0]
    image = cut_columns(image, CUT_COLUMNS, width_cut)
    image = repeat_row(image, BAND_ROW, BAND_EXTRA)
    body_extra = size[1] - image.height
    image = repeat_row(image, BODY_ROW + BAND_EXTRA, body_extra)
    assert image.size == size, image.size
    band = (BAND_ROWS[0], BAND_ROWS[1] + BAND_EXTRA)
    body = (BODY_ROWS[0] + BAND_EXTRA, BODY_ROWS[1] + BAND_EXTRA + body_extra)
    px = image.load()
    for y in range(image.height):
        for x in range(image.width):
            if px[x, y] in WALL:
                px[x, y] = WALL[px[x, y]]
    return image, band, body


def lit_width(text: str) -> int:
    # Every glyph's advance ends in a blank column.
    return int(FONT.getlength(text)) - 1


def build(name: str, sign: dict) -> Image.Image:
    image, band, body = plate(sign["size"])
    w = image.width
    px = image.load()
    # The band: the source left it open (transparent) inside the rim.
    for y in range(band[0], band[1] + 1):
        for x in range(INNER_LEFT, w - INNER_LEFT):
            if px[x, y][3] == 0:
                px[x, y] = BAND
    # A few stray holes in the source's enamel take the color left of them.
    for y in range(body[0], body[1] + 1):
        for x in range(INNER_LEFT, w - INNER_LEFT):
            if px[x, y][3] == 0:
                px[x, y] = px[x - 1, y]
    draw = ImageDraw.Draw(image)
    draw.fontmode = "1"
    header = sign["header"]
    band_height = band[1] - band[0] + 1
    draw.text(((w - lit_width(header)) // 2, band[0] + (band_height - CAP_HEIGHT) // 2), header,
              font=FONT, fill=HEADER_INK)
    # The pictogram over the words, the pair centred in the body.
    pictogram = Image.open(HERE / sign["pictogram"]).convert("RGBA")
    pictogram = pictogram.crop(pictogram.getbbox())
    lines = sign["lines"]
    words = len(lines) * CAP_HEIGHT + (len(lines) - 1) * LINE_GAP
    block = pictogram.height + PICTOGRAM_TEXT_GAP + words
    body_height = body[1] - body[0] + 1
    top = body[0] + (body_height - block) // 2
    image.alpha_composite(pictogram, ((w - pictogram.width) // 2, top))
    top += pictogram.height + PICTOGRAM_TEXT_GAP
    for i, line in enumerate(lines):
        width = lit_width(line)
        assert width <= w - 2 * (INNER_LEFT + 4), f"{name}: '{line}' is {width} px"
        draw.text(((w - width) // 2, top + i * (CAP_HEIGHT + LINE_GAP)), line, font=FONT, fill=INK)
    return image


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, sign in SIGNS.items():
        image = build(name, sign)
        image.save(OUT / f"{name}.png")
        print(name, image.size)


if __name__ == "__main__":
    main()

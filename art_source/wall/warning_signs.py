"""Draws the warning signs bolted onto the electric fence, 12x12 each:
sign_high_voltage.png (white plate, red border, red lightning bolt) and
sign_skull.png (red plate, white skull), into game/wall/sprites/.

Redrawn by hand from the PixelLab candidates noted in fence_reactor.md
(warning_signs_pixellab.png): at 16 px PixelLab gave the right designs but
muddy edges and stray pixels. Hazard colors only (docs/ART.md, color roles),
1 px 181425 outline, light from the top left: lit top and left borders,
shaded bottom and right.

Run: python art_source/wall/warning_signs.py
"""

from pathlib import Path

from PIL import Image

C = {
    "O": "181425", "D": "3a4466", "L": "8b9bb4", "H": "c0cbdc", "W": "ffffff",
    "R": "e43b44", "r": "a22633",
}

HIGH_VOLTAGE = """
.OOOOOOOOOO.
ORHRRRRRRHRO
ORWWWWRRWWrO
ORWWWRRWWHrO
ORWWRRWWWHrO
ORWRRRRRRHrO
ORWWWWRRWHrO
ORWWWRRWWHrO
ORWWRRWWWHrO
ORHHRHHHHHrO
OrrrrrrrrrrO
.OOOOOOOOOO.
"""

SKULL = """
.OOOOOOOOOO.
ORHRRRRRRHRO
ORRRWWWWRRrO
ORRWWWWWWRrO
ORRWOOWOOWrO
ORRWOOWOOHrO
ORRWWWOWWHrO
ORRRWWWWHRrO
ORRRWOWOHRrO
ORRRRHHHRRrO
OrrrrrrrrrrO
.OOOOOOOOOO.
"""


def draw(art: str) -> Image.Image:
    rows = art.strip("\n").splitlines()
    im = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                v = C[ch]
                im.putpixel((x, y), tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    return im


def main() -> None:
    out = Path(__file__).resolve().parents[2] / "game" / "wall" / "sprites"
    signs = {"sign_high_voltage": draw(HIGH_VOLTAGE), "sign_skull": draw(SKULL)}
    for name, im in signs.items():
        im.save(out / f"{name}.png")
    pv = Image.new("RGBA", (30, 12), "#3a4466")
    pv.alpha_composite(signs["sign_high_voltage"], (2, 0))
    pv.alpha_composite(signs["sign_skull"], (16, 0))
    pv.resize((pv.width * 8, pv.height * 8), Image.NEAREST).save(
        Path(__file__).with_name("warning_signs_8x.png"))


if __name__ == "__main__":
    main()

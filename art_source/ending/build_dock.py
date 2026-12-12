"""Builds the loading dock outside the dock door in the ending
(art_source/ending/dock.md): the canopy over the dock floor, its post, the
parked forklift and the crate on its pallets.

Usage, from the repository root:
    python art_source/ending/build_dock.py

Reads, from raw/:
- dock_view.png: the 256x240 crop of the ending's view the inpaints went into
  (screen x 0-255, y 120-359 of the yard view: the dock floor's top on row 192).
- dock_inpaint_pixellab.png: that crop with the canopy, its post and lamp, a
  forklift and a crate inpainted; only the canopy is taken from it, by colour:
  its cool steel against the warm sky.
- forklift_pixellab.png: the forklift alone (128x96, at x 56, y 104 of the crop).
- dock_crate_pixellab.png: the crate alone (64x64, at x 20, y 132 of the crop).
- yard_props_pixellab.png: the yard light pole and the oil drums, inpainted
  alone into yard_props_view.png, the 228x240 crop of the same view at
  screen x 412, y 120 (the yard's ground top on its row 192).

Writes to game/ending/sprites/: dock_canopy.png (the roof slab and its lamp),
dock_post.png, forklift.png and dock_crate.png (the crate on two pallets drawn
here; these two outlined, as objects in the worker's plane), and for the yard
yard_light.png and oil_drums.png, colours snapped to Endesga 32 and kept to the background's and the
sky's (docs/ART.md, Color roles), alpha fully on or off. Prints where each
goes in game/ending/yard.tscn (its top left, from the yard's origin).
"""

from pathlib import Path

from PIL import Image

from build_relief import PALETTE, remap, snap

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "art_source" / "ending" / "raw"
OUT = ROOT / "game" / "ending" / "sprites"

# The crop's origin in the yard's coordinates: its row 192 is the floor top
# (the yard's origin), its column 225 the dock floor's right end.
CROP_TO_YARD = (-225, -192)
FLOOR = 192

# The yard props' crop in the yard's coordinates, and the column between the
# drums and the light pole's foot (the pole's arm reaches over the drums,
# above DRUMS_TOP).
PROPS_TO_YARD = (187, -192)
POLE_X = 198
DRUMS_TOP = 150

# Platform pale blues are never used in the background (docs/ART.md); flame
# yellows and the worker's oranges become the sky's warm tones.
COLOURS = {
    "c0cbdc": "5a6988",
    "8b9bb4": "5a6988",
    "feae34": "e4a672",
    "fee761": "ead4aa",
    "f77622": "d77643",
    "be4a2f": "b86f50",
    "a22633": "733e39",
}

# How much the forklift is brightened before its snap (see placed()).
FORKLIFT_LIFT = 1.25

COOL = {"181425", "262b44", "3a4466", "5a6988", "8b9bb4", "c0cbdc"}
SHADOW = (0x18, 0x14, 0x25, 255)

# The canopy in the crop: its slab's top row, the straight underside the
# build gives it, its left end at the facade and its right end; the post
# under its right end, and the lamp hanging near the door.
SLAB_TOP = 59
SLAB_BOTTOM = 76
SLAB_LEFT = 22
SLAB_RIGHT = 206
POST = (178, 198)
# The lamp hanging near the door, drawn here like the Loading Bay's wall
# lamps (docs/ART.md, Color roles): its stem's column and how long it is, a
# steel shade, then a 1 px row of lens with a pale core and a glint under it.
LAMP_X = 52
LAMP_STEM = 4


def hex_of(pixel: tuple[int, ...]) -> str:
    return "%02x%02x%02x" % pixel[:3]


def canopy() -> tuple[Image.Image, Image.Image]:
    """The slab with its lamp, and the post: taken by colour from the inpaint."""
    view = Image.open(RAW / "dock_view.png").convert("RGB")
    painted = snap(Image.open(RAW / "dock_inpaint_pixellab.png").convert("RGBA"))
    slab = Image.new("RGBA", painted.size)
    post = Image.new("RGBA", painted.size)
    for y in range(SLAB_TOP, FLOOR):
        for x in range(SLAB_LEFT, SLAB_RIGHT):
            p = painted.getpixel((x, y))
            if p[:3] == view.getpixel((x, y)):
                continue
            colour = hex_of(p)
            in_post = POST[0] <= x < POST[1]
            if y <= SLAB_BOTTOM and colour in COOL:
                slab.putpixel((x, y), p)
            elif in_post and colour in COOL:
                post.putpixel((x, y), p)
    # A straight, solid underside in the slab's shadow, and its left end
    # carried on to the facade.
    right = max(x for x in range(SLAB_RIGHT) if slab.getpixel((x, SLAB_BOTTOM))[3])
    for y in range(SLAB_TOP, SLAB_BOTTOM + 1):
        for x in range(SLAB_LEFT, right + 1):
            if not slab.getpixel((x, y))[3] and not (y < 66 and x > right):
                slab.putpixel((x, y), SHADOW)
        for x in range(SLAB_LEFT, 24):
            slab.putpixel((x, y), slab.getpixel((24, y)))
    slab = remap(slab, COLOURS)
    lamp(slab)
    return slab, remap(post, COLOURS)


def lamp(slab: Image.Image) -> None:
    """The dock lamp under the slab: a stem, a shade, its lens and glint."""
    def put(x: int, y: int, colour: str) -> None:
        slab.putpixel((x, y), (*bytes.fromhex(colour), 255))

    top = SLAB_BOTTOM + 1
    for y in range(top, top + LAMP_STEM):
        put(LAMP_X, y, "181425")
    shade = top + LAMP_STEM
    for x in range(LAMP_X - 2, LAMP_X + 3):
        put(x, shade, "3a4466" if x < LAMP_X else "262b44")
    for x in range(LAMP_X - 3, LAMP_X + 4):
        put(x, shade + 1, "262b44" if x < LAMP_X + 2 else "181425")
    for x in range(LAMP_X - 2, LAMP_X + 3):
        put(x, shade + 2, "ead4aa" if x == LAMP_X else "e4a672")
    put(LAMP_X, shade + 3, "b86f50")


def outline(image: Image.Image) -> Image.Image:
    """A 1 px `181425` outline around the sprite (docs/ART.md: the objects
    in the worker's plane have one), left open along the floor."""
    out = image.copy()
    for y in range(image.height):
        for x in range(image.width):
            if image.getpixel((x, y))[3] or y >= FLOOR:
                continue
            near = [(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if any(0 <= nx < image.width and 0 <= ny < image.height
                   and image.getpixel((nx, ny))[3] for nx, ny in near):
                out.putpixel((x, y), SHADOW)
    return out


def placed(name: str, offset: tuple[int, int], drop: int = 0, lift: float = 1.0) -> Image.Image:
    """A sprite inpainted alone, on the crop's canvas, `drop` px lower. `lift`
    brightens it before the snap to Endesga 32, so its in-between shades land
    on separate tones (the forklift's body on the lit rust, its tires apart
    from its outline) rather than all on the darkest."""
    sprite = Image.open(RAW / name).convert("RGBA")
    if lift != 1.0:
        sprite = Image.merge("RGBA", [*(band.point(lambda v: min(255, round(v * lift)))
                                         for band in sprite.split()[:3]), sprite.split()[3]])
    sprite = remap(snap(sprite), COLOURS)
    canvas = Image.new("RGBA", (256, 240))
    canvas.alpha_composite(sprite, (offset[0], offset[1] + drop))
    return canvas


def pallets(width: int, left: int) -> Image.Image:
    """Two pallets stacked on the floor, seen from the side: each a deck of
    planks over three blocks, lit from the left, in the crate's wood."""
    out = Image.new("RGBA", (256, 240))
    wood = {k: (*bytes.fromhex(v), 255) for k, v in
            {"lit": "b86f50", "mid": "733e39", "dark": "3e2731", "gap": "181425"}.items()}
    for level in range(2):
        bottom = FLOOR - 1 - level * 5
        deck = bottom - 4
        for x in range(left, left + width):
            out.putpixel((x, deck), wood["lit" if x < left + 3 else "mid"])
            out.putpixel((x, deck + 1), wood["dark"])
        for block in (left, left + width // 2 - 2, left + width - 4):
            for y in range(deck + 2, bottom + 1):
                for x in range(block, block + 4):
                    out.putpixel((x, y), wood["mid" if x == block else "dark"])
            for x in range(block, block + 4):
                out.putpixel((x, bottom), wood["gap"])
    return out


def save(name: str, image: Image.Image, to_yard: tuple[int, int] = CROP_TO_YARD) -> None:
    box = image.getbbox()
    assert box is not None
    image.crop(box).save(OUT / name)
    assert all(p[:3] in PALETTE for p in image.get_flattened_data() if p[3])
    print(f"{name}: {box[2] - box[0]}x{box[3] - box[1]} at "
          f"({box[0] + to_yard[0]}, {box[1] + to_yard[1]})")


def main() -> None:
    slab, post = canopy()
    save("dock_canopy.png", slab)
    save("dock_post.png", post)
    forklift = placed("forklift_pixellab.png", (56, 104))
    low = forklift.getbbox()[3]
    save("forklift.png", outline(placed("forklift_pixellab.png", (56, 104), FLOOR - low,
                                        FORKLIFT_LIFT)))
    crate = placed("dock_crate_pixellab.png", (20, 132))
    box = crate.getbbox()
    stack = pallets(box[2] - box[0] + 4, box[0] - 2)
    stack.alpha_composite(placed("dock_crate_pixellab.png", (20, 132), FLOOR - 10 - box[3]))
    save("dock_crate.png", outline(stack))
    props = remap(snap(Image.open(RAW / "yard_props_pixellab.png").convert("RGBA")), COLOURS)
    pole = props.copy()
    drums = props.copy()
    for y in range(props.height):
        for x in range(props.width):
            if x >= POLE_X or y < DRUMS_TOP:
                drums.putpixel((x, y), (0, 0, 0, 0))
            else:
                pole.putpixel((x, y), (0, 0, 0, 0))
    save("yard_light.png", pole, PROPS_TO_YARD)
    save("oil_drums.png", drums, PROPS_TO_YARD)


if __name__ == "__main__":
    main()

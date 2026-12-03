"""Builds the jetpack explosion fail, game/player/sprites/worker_explode.png.

A sheet of 96x124 frames, left to right, facing right. The worker's feet (the
pivot) are at (48, 112): the blast reaches a little below the platform top.
The frame times are in FRAME_MS (also set in worker_frames' "explode" clip).

1. Skeleton flash: the deepest crouch frame as a white cartoon skeleton on a
   dark silhouette (PixelLab edit, worker_explode_skeleton_pixellab.png).
2. White flash: the crouch silhouette in white, the blast igniting over it.
3. The blast (PixelLab VFX cartoon_boom, worker_explode_blast_pixellab.png)
   swallows the worker; only his boots stay standing, charred at the top.
   The hard hat is blown up out of it, tumbling.
4. The smoke clears: the boots smoke, the hat falls back down and lands on
   them, bounces once and settles. The last frame holds until the restart.

Off-palette colors from the generators are mapped to Endesga 32 here.
Run: python art_source/player/worker_explode.py
"""

from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
SPRITES = HERE.parents[1] / "game/player/sprites"

W, H = 96, 124
FEET = (48, 112)
# The worker's 48x64 frames have their feet at (24, 64).
WORKER_AT = (FEET[0] - 24, FEET[1] - 64)

DARK = (0x18, 0x14, 0x25, 255)
WHITE = (0xFF, 0xFF, 0xFF, 255)
SOOT = (0x3E, 0x27, 0x31, 255)
SMOKE_LIGHT = (0x8B, 0x9B, 0xB4, 255)
SMOKE_DARK = (0x5A, 0x69, 0x88, 255)

# The blast's colors that are not Endesga 32, to their nearest role color.
BLAST_COLORS = {
    "1b0404": "181425",
    "736a88": "5a6988",
    "9f97b0": "8b9bb4",
    "4b4260": "3a4466",
    "cbc5d8": "c0cbdc",
    "f2eff7": "ffffff",
}
# Blast sheet: 82x72 cells, 4 columns, 11 frames; its feet anchor is at
# (42, 63) in each cell.
BLAST_CELL = (82, 72)
BLAST_ANCHOR = (42, 63)
BLAST_FRAMES = range(2, 11)  # frames 0-1 are empty

# The boots left standing, drawn by hand a little chunkier than the worker's
# own so they read at 1x: charred sock stumps on yellow work boots, toes to
# the right. Bottom row on the feet line, centered on the pivot.
BOOTS = """
..eo.....oe..
.#rR#...#Rr#.
.#rr#...#rr#.
#YYY#..#YYY#.
#YyyY#.#YyyY#
#YYYYY##YYYYY#
##############
"""
BOOT_COLORS = {
    "#": DARK,
    "r": (0x73, 0x3E, 0x39, 255),  # charred sock
    "R": (0xBE, 0x4A, 0x2F, 255),  # smouldering
    "o": (0xF7, 0x76, 0x22, 255),  # embers on the stump
    "e": (0xFE, 0xAE, 0x34, 255),
    "Y": (0xFE, 0xAE, 0x34, 255),
    "y": (0xFE, 0xE7, 0x61, 255),
}

# Hard hat: the idle frame's rows 16-25, columns 15-34.
HAT_BOX = (15, 16, 35, 26)
HAT_START = (45, 76)  # top-left in the frame, where it sits in the crouch
HAT_REST = (38, FEET[1] - 7 - 10)  # on top of the sock stumps
HAT_RISE = 82  # how high the throw arcs, in pixels

FRAME_MS = [80, 50] + [60] * 8 + [60] * 6 + [70, 60, 400]


def load(name: str) -> Image.Image:
    return Image.open(name).convert("RGBA")


def hexcolor(p: tuple) -> str:
    return "%02x%02x%02x" % p[:3]


def two_tone(img: Image.Image) -> Image.Image:
    """Snaps the skeleton edit to exactly dark and white."""
    out = Image.new("RGBA", img.size)
    for y in range(img.height):
        for x in range(img.width):
            p = img.getpixel((x, y))
            if p[3] >= 128:
                out.putpixel((x, y), WHITE if sum(p[:3]) > 380 else DARK)
    return out


def silhouette(img: Image.Image, color: tuple) -> Image.Image:
    out = Image.new("RGBA", img.size)
    for y in range(img.height):
        for x in range(img.width):
            if img.getpixel((x, y))[3]:
                out.putpixel((x, y), color)
    return out


def blast_frame(sheet: Image.Image, index: int) -> Image.Image:
    cx, cy = (index % 4) * BLAST_CELL[0], (index // 4) * BLAST_CELL[1]
    cell = sheet.crop((cx, cy, cx + BLAST_CELL[0], cy + BLAST_CELL[1]))
    for y in range(cell.height):
        for x in range(cell.width):
            p = cell.getpixel((x, y))
            if p[3] == 0:
                continue
            c = BLAST_COLORS.get(hexcolor(p), hexcolor(p))
            cell.putpixel((x, y), tuple(bytes.fromhex(c)) + (255,))
    return cell


def boots() -> Image.Image:
    rows = BOOTS.strip("\n").split("\n")
    width = max(len(r) for r in rows)
    out = Image.new("RGBA", (W, H))
    left = FEET[0] - width // 2
    top = FEET[1] - len(rows)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                out.putpixel((left + x, top + y), BOOT_COLORS[ch])
    return out


def hat_position(k: int, landing: int) -> tuple[int, int]:
    """Where the hat's top-left is, k frames after the blast (a lob)."""
    t = min(k / landing, 1.0)
    x = round(HAT_START[0] + (HAT_REST[0] - HAT_START[0]) * t)
    y = round(HAT_START[1] + (HAT_REST[1] - HAT_START[1]) * t - 4 * HAT_RISE * t * (1 - t))
    return x, y


def smoke(frame: Image.Image, k: int) -> None:
    """Thin wisps rising off both boot cuffs, k frames after the blast."""
    for i, (bx, phase) in enumerate([(FEET[0] - 4, 0), (FEET[0] + 4, 2)]):
        for born in range(phase, k + 1, 3):
            age = k - born
            if age > 8:
                continue
            x = bx + (1 if (born // 3 + i) % 2 else -1) * (age // 2) - (age // 3)
            y = FEET[1] - 8 - age * 3
            size = 2 + age // 3
            color = SMOKE_LIGHT if age < 5 else SMOKE_DARK
            for dy in range(size):
                for dx in range(size):
                    frame.putpixel((x + dx, y - dy), color)


def main() -> None:
    crouch = load(SPRITES / "worker_crouch.png").crop((144, 0, 192, 64))
    idle = load(SPRITES / "worker_idle.png").crop((0, 0, 48, 64))
    skeleton = two_tone(load(HERE / "worker_explode_skeleton_pixellab.png"))
    blast_sheet = load(HERE / "worker_explode_blast_pixellab.png")
    hat = idle.crop(HAT_BOX)
    hat_flipped = hat.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    boot_layer = boots()

    frames: list[Image.Image] = []

    f = Image.new("RGBA", (W, H))
    f.alpha_composite(skeleton, WORKER_AT)
    frames.append(f)

    blast_at = (FEET[0] - BLAST_ANCHOR[0], FEET[1] - BLAST_ANCHOR[1])
    blasts = [blast_frame(blast_sheet, i) for i in BLAST_FRAMES]
    f = Image.new("RGBA", (W, H))
    f.alpha_composite(silhouette(crouch, WHITE), WORKER_AT)
    f.alpha_composite(blasts[0], blast_at)
    frames.append(f)

    after = len(FRAME_MS) - 2  # frames after the white flash
    landing = after - 3  # the hat lands 3 frames before the end
    for k in range(1, after + 1):
        f = Image.new("RGBA", (W, H))
        f.alpha_composite(boot_layer)
        if k >= 4:
            smoke(f, k - 4)
        if k < len(blasts):
            f.alpha_composite(blasts[k], blast_at)
        x, y = hat_position(k, landing)
        if k == landing + 1:
            y -= 2  # a little bounce
        tumbling = k < landing - 2 and (k // 2) % 2 == 1
        f.alpha_composite(hat_flipped if tumbling else hat, (x, y))
        frames.append(f)

    assert len(frames) == len(FRAME_MS)
    sheet = Image.new("RGBA", (W * len(frames), H))
    for i, frame in enumerate(frames):
        sheet.paste(frame, (i * W, 0))
    out = SPRITES / "worker_explode.png"
    sheet.save(out)
    print(f"wrote {out}: {len(frames)} frames, {sum(FRAME_MS)} ms")


if __name__ == "__main__":
    main()

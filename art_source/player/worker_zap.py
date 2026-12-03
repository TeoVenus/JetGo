"""Builds the wall fail (zapped by the electric fence),
game/player/sprites/worker_zap.png.

A sheet of 64x112 frames, left to right, facing right. The worker's feet (the
pivot) are at (32, 98), the same spot as in his 48x64 frames (feet at
(24, 64)). Two clips, frame times in ZAP_MS and BURN_MS (also in
worker_zap_frames.tres):

- zap (one-shot): stuck to the fence, he locks stiff and jitters with arcs
  running over him; the X-ray skeleton flashes on and off; he is left
  charred black, blinking his white eyes.
- burn (loop): charred and on fire, played while he drops off the fence.

Sources (see worker_zap.md):
- worker_zap_pixellab.png: PixelLab animate_character clip, 3x3 frames of
  64x96, feet at (32, 82). Frames 1 and 2 are the two jitter poses.
- worker_zap_skeleton_pixellab.png: PixelLab edit of frame 1 into the
  skeleton; its white bones are drawn into frame 1's silhouette here.
- worker_zap_arcs_pixellab.png: PixelLab VFX lightning_arcs, 4x3 frames of
  48x54 that sit at (6, 18) on the 64x96 frame.
- worker_zap_burn_pixellab.png: PixelLab VFX on_fire around the charred
  frame (made by charred() below), 5x5 frames of 49x91 (24 used) that sit at
  (6, -11) on the 64x96 frame, colors snapped to Endesga 32.

Run: python art_source/player/worker_zap.py
"""

from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
SPRITES = HERE.parents[1] / "game/player/sprites"

W, H = 64, 112
# Where a 64x96 source frame goes on the 64x112 frame (room above for fire).
SRC_AT = (0, 16)
FEET = (32, 98)

DARK = (0x18, 0x14, 0x25, 255)
WHITE = (0xFF, 0xFF, 0xFF, 255)

# Arc frames used for the 6 jitter frames and the 2 non-skeleton flashes.
ARCS_JITTER = [1, 3, 5, 6, 8, 10]
ARCS_FLASH = [4, 7]
ZAP_MS = [50] * 6 + [60] * 5 + [200, 80, 150]
BURN_MS = [83] * 24

# Soot: the suit, hat, gloves and boots burnt to near black, a few brown
# highlights left where the light hits.
CHARRED = {
    "ffffff": "733e39", "c0cbdc": "3e2731", "8b9bb4": "262b44",
    "5a6988": "262b44", "3a4466": "181425", "262b44": "181425",
    "ead4aa": "3e2731", "fee761": "733e39", "feae34": "3e2731",
    "f77622": "733e39", "3e2731": "181425", "733e39": "3e2731",
}
# Wide white eyes blinking out of the soot, on the respirator's dark front.
EYES = [(31, 28), (31, 29), (33, 28), (33, 29)]

# The colors the fire's smoke and glow may snap to: soot, steel greys for
# smoke, and the thrust flame's fire colors (docs/ART.md, color roles).
FIRE_PALETTE = [
    "181425", "262b44", "3a4466", "5a6988", "8b9bb4", "3e2731", "733e39",
    "be4a2f", "b86f50", "f77622", "feae34", "fee761", "ffffff",
]
# The arcs' colors: their ramp and the outline (the VFX draws it off-palette).
ARC_PALETTE = ["181425", "a22633", "e43b44", "ffffff"]


def rgba(hex_color: str) -> tuple:
    return tuple(int(hex_color[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def hexcolor(p: tuple) -> str:
    return "%02x%02x%02x" % p[:3]


def cell(sheet: Image.Image, index: int, size: tuple, columns: int) -> Image.Image:
    x, y = (index % columns) * size[0], (index // columns) * size[1]
    return sheet.crop((x, y, x + size[0], y + size[1]))


def charred(frame: Image.Image, eyes: bool) -> Image.Image:
    out = frame.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if px[x, y][3] and hexcolor(px[x, y]) in CHARRED:
                px[x, y] = rgba(CHARRED[hexcolor(px[x, y])])
    if eyes:
        for e in EYES:
            px[e] = WHITE
    return out


def skeleton(frame: Image.Image, bones: Image.Image) -> Image.Image:
    """The frame's silhouette in DARK with the edit's white bones in it."""
    out = Image.new("RGBA", frame.size)
    src, b, px = frame.load(), bones.convert("RGBA").load(), out.load()
    for y in range(frame.height):
        for x in range(frame.width):
            if b[x, y][3] and sum(b[x, y][:3]) > 600:
                px[x, y] = WHITE
            elif src[x, y][3]:
                px[x, y] = DARK
    return out


def snap(img: Image.Image, palette: list) -> Image.Image:
    """Every opaque pixel to the nearest color of `palette`."""
    pal = [rgba(c) for c in palette]
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            p = px[x, y]
            if p[3]:
                px[x, y] = min(pal, key=lambda q: sum((p[i] - q[i]) ** 2 for i in range(3)))
            else:
                px[x, y] = (0, 0, 0, 0)
    return out


def placed(*layers: tuple) -> Image.Image:
    """A 64x112 frame with each (image, (x, y) on the 64x96 frame) drawn in order."""
    out = Image.new("RGBA", (W, H))
    for img, (x, y) in layers:
        out.alpha_composite(img, (x + SRC_AT[0], y + SRC_AT[1]))
    return out


def write_sprite_frames(zap_count: int, burn_count: int) -> None:
    """worker_zap_frames.tres: "zap" at 100 FPS with each frame's duration in
    10 ms steps (ZAP_MS), "burn" looping at 12 FPS."""
    lines = ['[gd_resource type="SpriteFrames" format=3]', "",
            '[ext_resource type="Texture2D" path="res://player/sprites/worker_zap.png" id="1_zap"]', ""]
    for i in range(zap_count + burn_count):
        lines += [f'[sub_resource type="AtlasTexture" id="AtlasTexture_zap_{i}"]',
                'atlas = ExtResource("1_zap")', f"region = Rect2({i * W}, 0, {W}, {H})", ""]

    def frames(first: int, durations: list) -> str:
        return ", ".join('{\n"duration": %s,\n"texture": SubResource("AtlasTexture_zap_%d")\n}'
                % (d, first + k) for k, d in enumerate(durations))

    lines += ["[resource]", "animations = [{",
            f'"frames": [{frames(zap_count, [1.0] * burn_count)}],',
            '"loop": true,', '"name": &"burn",', '"speed": 12.0', "}, {",
            f'"frames": [{frames(0, [ms / 10 for ms in ZAP_MS])}],',
            '"loop": false,', '"name": &"zap",', '"speed": 100.0', "}]", ""]
    (SPRITES / "worker_zap_frames.tres").write_text("\n".join(lines), newline="\n")


def main() -> None:
    clip = Image.open(HERE / "worker_zap_pixellab.png").convert("RGBA")
    poses = [cell(clip, 1, (64, 96), 3), cell(clip, 2, (64, 96), 3)]
    arcs_sheet = snap(Image.open(HERE / "worker_zap_arcs_pixellab.png").convert("RGBA"), ARC_PALETTE)
    arcs = [cell(arcs_sheet, i, (48, 54), 4) for i in range(12)]
    bones = skeleton(poses[0], Image.open(HERE / "worker_zap_skeleton_pixellab.png"))
    burn_sheet = snap(Image.open(HERE / "worker_zap_burn_pixellab.png").convert("RGBA"), FIRE_PALETTE)

    arc_at = (6, 18)
    zap = []
    for k, a in enumerate(ARCS_JITTER):
        zap.append(placed((poses[k % 2], (0, 0)), (arcs[a], arc_at)))
    zap += [
        placed((bones, (0, 0))),
        placed((poses[0], (0, 0)), (arcs[ARCS_FLASH[0]], arc_at)),
        placed((bones, (0, 0))),
        placed((poses[1], (0, 0)), (arcs[ARCS_FLASH[1]], arc_at)),
        placed((bones, (0, 0))),
        placed((charred(poses[0], True), (0, 0))),
        placed((charred(poses[0], False), (0, 0))),
        placed((charred(poses[0], True), (0, 0))),
    ]
    burn = [placed((cell(burn_sheet, i, (49, 91), 5), (6, -11))) for i in range(24)]
    assert len(zap) == len(ZAP_MS) and len(burn) == len(BURN_MS)

    frames = zap + burn
    sheet = Image.new("RGBA", (W * len(frames), H))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * W, 0))
    sheet.save(SPRITES / "worker_zap.png")
    write_sprite_frames(len(zap), len(burn))
    # Preview at 3x on the far background color.
    pv = Image.new("RGBA", sheet.size, rgba("181425"))
    pv.alpha_composite(sheet)
    pv.resize((pv.width * 3, pv.height * 3), Image.NEAREST).save(HERE / "worker_zap_3x.png")
    print(f"{len(zap)} zap + {len(burn)} burn frames")


if __name__ == "__main__":
    main()

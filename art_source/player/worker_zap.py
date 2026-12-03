"""Builds the wall fail (zapped by the electric fence),
game/player/sprites/worker_zap.png and worker_zap_frames.tres.

A sheet of 64x112 frames, left to right, facing right. The worker's feet (the
pivot) are at (32, 98), the same spot as in his 48x64 frames (feet at
(24, 64)). Three clips, each a pose of its own (frame times in ZAP_MS,
CHARRED_MS and the FPS constants, also in worker_zap_frames.tres):

- zap (one-shot, on the fence): he convulses, jerking between twisted poses
  with arcs running over him; the X-ray skeleton flashes on and off; he is
  left charred black, blinking his white eyes.
- burn (loop): charred and on fire, hunched over, slapping at the flames.
  Played on the fence before the drop, and where he comes to rest.
- fall (loop): charred and on fire, flailing as he drops off the fence.

Sources (see worker_zap.md):
- worker_zap_pixellab.png: PixelLab animate_character convulsions, 8 frames
  of 68x96 (each sits at CONV_AT on the 64x96 pose frame).
- worker_zap_skeleton_pixellab.png: PixelLab edit of convulsion frame
  SKELETON_POSE into the skeleton; its white bones are drawn into that
  frame's silhouette here.
- worker_zap_flames_pixellab.png: PixelLab animate_character panic in the
  flames, 8 frames of 72x96 (at FLAMES_AT); the last 7 loop.
- worker_fall.png (game sprites): his fall loop, 4 frames of 48x64 (at
  FALL_AT).
- worker_zap_arcs_pixellab.png: PixelLab VFX lightning_arcs, 4x3 frames of
  48x54 (at ARC_AT).
- worker_zap_burn_pixellab.png / worker_zap_fall_pixellab.png: PixelLab VFX
  on_fire rendered around the charred burn and fall poses (written by
  `python worker_zap.py --fire-sources <dir>`), the whole effect with the
  sprite in FIRE_CELLS cells; the script finds where the sprite sits in
  them and snaps their colors to FIRE_PALETTE.

Run: python art_source/player/worker_zap.py
"""

import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
SPRITES = HERE.parents[1] / "game/player/sprites"

W, H = 64, 112
# Where a 64x96 pose frame goes on the 64x112 frame (room above for fire).
SRC_AT = (0, 16)
# Where each source's frames sit on the 64x96 pose frame, so the feet line up.
CONV_AT = (-2, 0)
FLAMES_AT = (-4, 0)
FALL_AT = (8, 18)
ARC_AT = (6, 18)

DARK = (0x18, 0x14, 0x25, 255)
WHITE = (0xFF, 0xFF, 0xFF, 255)

# The zap: (convulsion frame, arcs frame) or "skeleton".
SKELETON_POSE = 3
ZAP = [
    (1, 1), (2, 3), (3, 5), "skeleton", (4, 6), (5, 8), (3, 10), "skeleton",
    (6, 4), (2, 7), (3, 1), "skeleton",
]
ZAP_MS = [40, 40, 40, 60, 40, 40, 40, 60, 40, 40, 40, 70]
# Then charred in the skeleton pose: eyes, a blink, eyes.
CHARRED_MS = [150, 60, 100]
BURN_FPS = 12.0
FALL_FPS = 12.0
# Cell size of each fire export (its spritesheet JSON).
FIRE_CELLS = {"burn": (64, 87), "fall": (52, 96)}

# Soot: the suit, hat, gloves and boots burnt to near black, a few brown
# highlights left where the light hits.
CHARRED = {
    "ffffff": "733e39", "c0cbdc": "3e2731", "8b9bb4": "262b44",
    "5a6988": "262b44", "3a4466": "181425", "262b44": "181425",
    "ead4aa": "3e2731", "fee761": "733e39", "feae34": "3e2731",
    "f77622": "733e39", "3e2731": "181425", "733e39": "3e2731",
    "e4a672": "3e2731", "b86f50": "3e2731", "e8b796": "3e2731",
    "c28569": "3e2731",
}
# Wide white eyes blinking out of the soot, on the respirator's dark front
# in the skeleton pose (head thrown back), on the 64x96 pose frame.
EYES = [(22, 27), (22, 28), (24, 26), (24, 27)]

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


def frames_of(path: Path, size: tuple) -> list:
    sheet = Image.open(path).convert("RGBA")
    columns = sheet.width // size[0]
    count = columns * (sheet.height // size[1])
    frames = [cell(sheet, i, size, columns) for i in range(count)]
    # A grid sheet's trailing cells can be empty.
    while frames and frames[-1].getbbox() is None:
        frames.pop()
    return frames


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


def worker_colors() -> list:
    """The worker's own colors, from his fly sheet."""
    fly = Image.open(SPRITES / "worker_fly.png").convert("RGBA")
    return sorted({hexcolor(p) for p in fly.getdata() if p[3]})


def pose(img: Image.Image, at: tuple) -> Image.Image:
    """A 64x96 pose frame with `img` at `at`."""
    out = Image.new("RGBA", (64, 96))
    out.alpha_composite(img, (max(at[0], 0), max(at[1], 0)),
            (max(-at[0], 0), max(-at[1], 0)))
    return out


def charred(frame: Image.Image, eyes: bool = False) -> Image.Image:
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
    src, b, px = frame.load(), bones.load(), out.load()
    for y in range(frame.height):
        for x in range(frame.width):
            if b[x, y][3] and sum(b[x, y][:3]) > 600:
                px[x, y] = WHITE
            elif src[x, y][3]:
                px[x, y] = DARK
    return out


def placed(*layers: tuple) -> Image.Image:
    """A 64x112 frame with each (image, (x, y) on the 64x96 frame) drawn in order."""
    out = Image.new("RGBA", (W, H))
    for img, (x, y) in layers:
        out.alpha_composite(img, (x + SRC_AT[0], y + SRC_AT[1]))
    return out


def find_sprite(effect: Image.Image, sprite: Image.Image) -> tuple:
    """Where `sprite`'s top-left sits in `effect`: the offset at which most of
    its opaque pixels match exactly (the fire covers some of them)."""
    sp = [(x, y, sprite.getpixel((x, y))[:3]) for y in range(sprite.height)
            for x in range(sprite.width) if sprite.getpixel((x, y))[3]]
    ef = effect.load()
    best, best_at = -1, (0, 0)
    for oy in range(-sprite.height, effect.height):
        for ox in range(-sprite.width, effect.width):
            hits = 0
            for x, y, c in sp:
                ex, ey = x + ox, y + oy
                if 0 <= ex < effect.width and 0 <= ey < effect.height and ef[ex, ey][3] \
                        and ef[ex, ey][:3] == c:
                    hits += 1
            if hits > best:
                best, best_at = hits, (ox, oy)
    return best_at


def burning(name: str, first_pose: Image.Image) -> list:
    """A fire export's frames as 64x112 frames, the sprite on its pose spot."""
    path = HERE / f"worker_zap_{name}_pixellab.png"
    raw = frames_of(path, FIRE_CELLS[name])
    at = find_sprite(snap(raw[0], FIRE_PALETTE), first_pose)
    return [placed((snap(f, FIRE_PALETTE), (-at[0], -at[1]))) for f in raw]


def poses() -> dict:
    colors = worker_colors()
    conv = [snap(pose(f, CONV_AT), colors)
            for f in frames_of(HERE / "worker_zap_pixellab.png", (68, 96))]
    # Its first frame still kicks from the zap: the loop starts on the second.
    flames = [charred(snap(pose(f, FLAMES_AT), colors))
            for f in frames_of(HERE / "worker_zap_flames_pixellab.png", (72, 96))[1:]]
    fall = [charred(pose(f, FALL_AT)) for f in frames_of(SPRITES / "worker_fall.png", (48, 64))]
    return {"conv": conv, "flames": flames, "fall": fall}


def write_fire_sources(out_dir: Path) -> None:
    """The charred burn and fall poses as strips, to render the fire around."""
    p = poses()
    for name, frames in (("burn_sprite", p["flames"]), ("fall_sprite", p["fall"])):
        strip = Image.new("RGBA", (64 * len(frames), 96))
        for i, f in enumerate(frames):
            strip.paste(f, (i * 64, 0))
        strip.save(out_dir / f"{name}.png")


def write_sprite_frames(clips: list) -> None:
    """worker_zap_frames.tres: each clip (name, first frame, durations, fps,
    loop) as AtlasTexture regions of worker_zap.png."""
    count = sum(len(c[2]) for c in clips)
    lines = ['[gd_resource type="SpriteFrames" format=3]', "",
            '[ext_resource type="Texture2D" path="res://player/sprites/worker_zap.png" id="1_zap"]', ""]
    for i in range(count):
        lines += [f'[sub_resource type="AtlasTexture" id="AtlasTexture_zap_{i}"]',
                'atlas = ExtResource("1_zap")', f"region = Rect2({i * W}, 0, {W}, {H})", ""]
    anims = []
    for name, first, durations, fps, loop in sorted(clips):
        frames = ", ".join('{\n"duration": %s,\n"texture": SubResource("AtlasTexture_zap_%d")\n}'
                % (d, first + k) for k, d in enumerate(durations))
        anims.append("{\n" + "\n".join([f'"frames": [{frames}],', f'"loop": {str(loop).lower()},',
                f'"name": &"{name}",', f'"speed": {fps}']) + "\n}")
    lines += ["[resource]", "animations = [" + ", ".join(anims) + "]", ""]
    (SPRITES / "worker_zap_frames.tres").write_text("\n".join(lines), newline="\n")


def main() -> None:
    p = poses()
    arcs_sheet = snap(Image.open(HERE / "worker_zap_arcs_pixellab.png").convert("RGBA"), ARC_PALETTE)
    arcs = [cell(arcs_sheet, i, (48, 54), 4) for i in range(12)]
    last = p["conv"][SKELETON_POSE]
    bones = skeleton(last, pose(Image.open(HERE / "worker_zap_skeleton_pixellab.png")
            .convert("RGBA"), CONV_AT))

    zap = []
    for step in ZAP:
        if step == "skeleton":
            zap.append(placed((bones, (0, 0))))
        else:
            zap.append(placed((p["conv"][step[0]], (0, 0)), (arcs[step[1]], ARC_AT)))
    zap += [placed((charred(last, True), (0, 0))), placed((charred(last), (0, 0))),
            placed((charred(last, True), (0, 0)))]
    zap_ms = ZAP_MS + CHARRED_MS
    assert len(zap) == len(zap_ms)
    burn = burning("burn", p["flames"][0])
    fall = burning("fall", p["fall"][0])

    frames = zap + burn + fall
    sheet = Image.new("RGBA", (W * len(frames), H))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * W, 0))
    sheet.save(SPRITES / "worker_zap.png")
    write_sprite_frames([
        ("zap", 0, [ms / 10 for ms in zap_ms], 100.0, False),
        ("burn", len(zap), [1.0] * len(burn), BURN_FPS, True),
        ("fall", len(zap) + len(burn), [1.0] * len(fall), FALL_FPS, True),
    ])
    # Preview at 3x on the far background color.
    pv = Image.new("RGBA", sheet.size, rgba("181425"))
    pv.alpha_composite(sheet)
    pv.resize((pv.width * 3, pv.height * 3), Image.NEAREST).save(HERE / "worker_zap_3x.png")
    print(f"{len(zap)} zap + {len(burn)} burn + {len(fall)} fall frames")


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--fire-sources":
        write_fire_sources(Path(sys.argv[2]))
    else:
        main()

"""Builds the intro's sprites in game/intro/sprites/ from the PixelLab clips
in raw/ (see intro.md): each clip's frames cut to 64x64 with the worker's
feet on the same pixel as the player's sprite (x 24, bottom row), colours
snapped to Endesga 32, alpha fully on or off, stray specks removed. Also
cuts the jetpack hanging on its rack from the player's idle sprite.

Usage, from the repository root: python art_source/intro/build_sprites.py
"""
import numpy as np
from PIL import Image

HERE = "art_source/intro/"
OUT = "game/intro/sprites/"
IDLE = "game/player/sprites/worker_idle.png"
ENDESGA = ("181425 262b44 3a4466 5a6988 8b9bb4 c0cbdc ffffff 3e2731 733e39 be4a2f d77643 e4a672 "
           "ead4aa b86f50 a22633 e43b44 ff0044 f77622 feae34 fee761 63c74d 3e8948 265c42 193c3e "
           "124e89 0099db 2ce8f5 68386c b55088 f6757a e8b796 c28569").split()
PALETTE = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in ENDESGA])
SIZE = 64
# Groups of pixels smaller than this, apart from the body, are specks.
SPECK = 8
# clip: frames used (frame 0 is the start frame PixelLab was given).
CLIPS = {"wrench": range(1, 9), "startled": range(1, 9), "strap": range(1, 9)}


def rgba(path):
    return np.array(Image.open(path).convert("RGBA"))


def clean(frame):
    """Snapped to the palette, alpha on or off, specks removed."""
    out = frame.copy()
    solid = out[:, :, 3] >= 128
    out[~solid] = 0
    rgb = out[:, :, :3][solid].astype(int)
    nearest = ((rgb[:, None, :] - PALETTE[None, :, :]) ** 2).sum(2).argmin(1)
    out[:, :, :3][solid] = PALETTE[nearest]
    out[:, :, 3][solid] = 255
    # Keep only groups of pixels at least SPECK big.
    seen = np.zeros(solid.shape, bool)
    h, w = solid.shape
    for y in range(h):
        for x in range(w):
            if solid[y, x] and not seen[y, x]:
                group, stack = [], [(y, x)]
                seen[y, x] = True
                while stack:
                    cy, cx = stack.pop()
                    group.append((cy, cx))
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            ny, nx = cy + dy, cx + dx
                            if 0 <= ny < h and 0 <= nx < w and solid[ny, nx] and not seen[ny, nx]:
                                seen[ny, nx] = True
                                stack.append((ny, nx))
                if len(group) < SPECK:
                    for cy, cx in group:
                        out[cy, cx] = 0
    return out


def offset_of(frame, sprite):
    """Where `sprite` (the clip's start frame as we gave it) sits in `frame`."""
    fa, sa = frame[:, :, 3] > 0, sprite[:, :, 3] > 0
    best, at = -1, (0, 0)
    for oy in range(frame.shape[0] - sprite.shape[0] + 1):
        for ox in range(frame.shape[1] - sprite.shape[1] + 1):
            score = (fa[oy:oy + sprite.shape[0], ox:ox + sprite.shape[1]] == sa).sum()
            if score > best:
                best, at = score, (ox, oy)
    return at


def cut(frame, ox, oy):
    """`frame` as a SIZE x SIZE frame whose (0, 0) is (ox, oy) in it."""
    out = np.zeros((SIZE, SIZE, 4), np.uint8)
    for y in range(SIZE):
        for x in range(SIZE):
            fx, fy = ox + x, oy + y
            if 0 <= fx < frame.shape[1] and 0 <= fy < frame.shape[0]:
                out[y, x] = frame[fy, fx]
    return out


def sheet(frames, name):
    img = Image.new("RGBA", (SIZE * len(frames), SIZE))
    for i, f in enumerate(frames):
        img.paste(Image.fromarray(f), (i * SIZE, 0))
    img.save(OUT + name + ".png")
    print(name, img.size)


nopack = rgba(HERE + "worker_nopack.png")
idle = rgba(IDLE)
# Each clip's start frame, on the 48x64 sprite grid: the wrench and strap
# clips start from the worker without his jetpack, the startled one from
# the wrench clip's frame 4.
starts = {"wrench": nopack, "strap": nopack}
built = {}
for clip in ("wrench", "strap", "startled"):
    raw = [rgba(f"{HERE}raw/{clip}/{i}.png") for i in range(9)]
    start = starts[clip] if clip in starts else built["wrench"][3][:, :48]
    ox, oy = offset_of(raw[0], start)
    frames = [clean(cut(raw[i], ox, oy)) for i in CLIPS[clip]]
    built[clip] = frames
    if clip == "wrench":
        built["wrench_raw4"] = frames[3]
# He ends on the player's own idle frame, so the swap to the player is seamless.
built["strap"][-1] = np.pad(idle, ((0, 0), (0, SIZE - 48), (0, 0)))
for clip in CLIPS:
    sheet(built[clip], "worker_" + clip)

# The jetpack on its rack: the idle sprite's jetpack (left of the body),
# outlined on its cut right edge.
pack = np.zeros((30, 13, 4), np.uint8)
pack[:, :] = idle[25:55, 4:17]
pack[:, 12] = 0
for y in range(30):
    if pack[y, 11, 3]:
        pack[y, 12] = [0x18, 0x14, 0x25, 255]
Image.fromarray(pack).save(OUT + "jetpack_hung.png")
print("jetpack_hung", pack.shape)

# The props: PixelLab picks, cleaned the same way.
for source, name in (("valve_pixellab", "valve"), ("rack_pixellab", "rack")):
    Image.fromarray(clean(rgba(HERE + source + ".png"))).save(OUT + name + ".png")
    print(name)

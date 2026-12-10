"""Draws the Loading Bay's crane hook, game/levels/backgrounds/crane_hook.png: a
chain hanging from the hall's overhead crane, out of sight above, down to a
hook block and a hook with a crate slung under it (see docs/ART.md,
Background (Loading Bay)). Hung on the back wall like the safety signs.

The chain is long enough that its top never shows in any view the camera
rests on: the wall scrolls slower than the camera, so from the screens above
the hook the chain's upper end comes down into view unless it is well over a
screen long. It never ends in mid-air (tests/section_wall_test.gd). Background values only, lit from the top left; the
crate in the wall's rust.

Usage, from the repository root: python art_source/backgrounds/loading_bay/crane_hook.py
"""
from PIL import Image

OUT = "game/levels/backgrounds/crane_hook.png"
W = 32
CHAIN = 764
H = CHAIN + 50
CX = W // 2


def c(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


BLACK, SHADOW, SHADE, STEEL = c("181425"), c("262b44"), c("3a4466"), c("5a6988")
GRIME, RUST = c("3e2731"), c("733e39")

img = Image.new("RGBA", (W, H))
px = img.load()


def rect(x0, y0, x1, y1, color):
    for y in range(y0, y1):
        for x in range(x0, x1):
            px[x, y] = color


# The chain: links 7 px tall at a 5 px pitch, taking turns face on (a ring,
# open in the middle so the wall shows through) and edge on (a bar).
y = 0
k = 0
while y < CHAIN:
    if k % 2 == 0:
        rect(CX - 2, y, CX + 3, y + 7, BLACK)
        rect(CX - 1, y + 1, CX + 2, y + 6, SHADE)
        px[CX - 1, y + 1] = STEEL
        for yy in range(y + 2, y + 5):
            px[CX, yy] = (0, 0, 0, 0)
    else:
        rect(CX - 1, y + 1, CX + 2, y + 6, BLACK)
        for yy in range(y + 2, y + 5):
            px[CX, yy] = STEEL if yy == y + 2 else SHADE
    y += 5
    k += 1

# The hook block: a steel housing round the sheave, lit along its top left.
by = CHAIN
rect(CX - 6, by, CX + 7, by + 15, BLACK)
rect(CX - 5, by + 1, CX + 6, by + 14, SHADE)
rect(CX - 5, by + 1, CX + 6, by + 2, STEEL)
rect(CX - 5, by + 2, CX - 4, by + 14, STEEL)
rect(CX + 5, by + 2, CX + 6, by + 14, SHADOW)
# The sheave's axle bolt and a dark band across the cheek plate.
rect(CX - 1, by + 5, CX + 2, by + 8, BLACK)
px[CX, by + 6] = STEEL
rect(CX - 4, by + 11, CX + 5, by + 12, SHADOW)

# The hook, from a pixel map: the shank down from the block, the bowl
# round the bottom and up the right side to the tip. B rim, L lit, S steel.
HOOK = [
    ".BLB.....",
    ".BSB.....",
    ".BSB.....",
    ".BSB.....",
    "BLSB...B.",
    "BSB...BSB",
    "BSB...BSB",
    "BSSB.BSSB",
    ".BSSSSSB.",
    "..BBBBB..",
]
hy = by + 15
hx = CX - 2
for j, row in enumerate(HOOK):
    for i, ch in enumerate(row):
        if ch != ".":
            px[hx + i, hy + j] = {"B": BLACK, "L": STEEL, "S": SHADE}[ch]

# The slings: two wire ropes from the bottom of the hook to the crate's top
# corners.
sy = hy + len(HOOK)
top = H - 18
for i in range(top - sy):
    t = i / (top - sy)
    yy = sy + i
    for side in (-1, 1):
        xx = round(CX + 2 + side * (1 + t * 9))
        px[xx, yy] = STEEL

# The crate: a plank box in the wall's rust, dark slat gaps, a cross brace,
# lit along its top, black rim.
x0, x1 = CX - 10, CX + 15
rect(x0, top, x1, H, BLACK)
rect(x0 + 1, top + 1, x1 - 1, H - 1, GRIME)
rect(x0 + 1, top + 1, x1 - 1, top + 2, RUST)
for yy in (top + 6, top + 11):
    rect(x0 + 1, yy, x1 - 1, yy + 1, BLACK)
for i in range(x1 - x0 - 4):
    xx = x0 + 2 + i
    yy = top + 2 + round(i * (H - top - 4) / (x1 - x0 - 5))
    if px[xx, yy] != BLACK:
        px[xx, yy] = RUST
# The frame's corner posts.
rect(x0 + 1, top + 1, x0 + 3, H - 1, RUST)
rect(x1 - 3, top + 1, x1 - 1, H - 1, GRIME)
px[x1 - 3, top + 1] = RUST
px[x1 - 2, top + 1] = RUST

img.save(OUT)
print(OUT, img.size)

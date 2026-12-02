"""Draws the worker's deep crouch (charge / launch wind-up) from the idle frame.

Source of game/player/worker_crouch.png. The upper body and jetpack drop DROP px,
the legs are redrawn bent (thigh forward to the knee, shin back to the boot) and
the boots stay where they are, so the feet pivot does not move.
Run from this folder with Pillow installed; reads ../../game/player/worker_idle.png
and writes ../../game/player/worker_crouch.png.
"""
from PIL import Image

DROP = 5
SRC = "../../game/player/worker_idle.png"
OUT = "../../game/player/worker_crouch.png"

C = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for k, v in dict(
    outline="181425", lit="f77622", mid="be4a2f", dark="733e39").items()}
CLEAR = (0, 0, 0, 0)

idle = Image.open(SRC).convert("RGBA")
src = idle.load()
W, H = idle.size
out = Image.new("RGBA", (W, H), CLEAR)
p = out.load()


def upper(x: int, y: int) -> bool:
    """Pixels that drop with the body: head, torso, arm, glove, jetpack."""
    if 17 <= y <= 49:
        return True
    if 50 <= y <= 58 and x <= 14:          # jetpack below the waist
        return True
    if 50 <= y <= 55 and 14 <= x <= 21:    # glove
        return True
    return 50 <= y <= 52 and x == 22


# 1. boots stay planted
for y in range(59, H):
    for x in range(W):
        p[x, y] = src[x, y]

# 2. bent legs, back leg first (darker: it is further away), then the near leg
back_leg = {y: (16, 26) for y in range(55, 59)}
near_leg = {51: (30, 35), 52: (29, 36), 53: (28, 37), 54: (28, 37),
            55: (28, 37), 56: (27, 36), 57: (26, 34), 58: (25, 32)}
leg_pixels = set()
for rows, near in ((back_leg, False), (near_leg, True)):
    for y, (x0, x1) in rows.items():
        for x in range(x0, x1 + 1):
            above_open = y - 1 not in rows or not rows[y - 1][0] <= x <= rows[y - 1][1]
            below_open = y + 1 not in rows or not rows[y + 1][0] <= x <= rows[y + 1][1]
            if not near:
                color = "mid"
            elif above_open or x == rows[y][0]:
                color = "lit"                 # lit from the top left
            elif below_open or x == rows[y][1]:
                color = "dark"                # underside and knee front
            elif y >= 56:
                color = "mid"                 # shin in the thigh's shadow
            else:
                color = "lit"
            p[x, y] = C[color]
            leg_pixels.add((x, y))
# knee crease between thigh and shin
for x, y in ((33, 56), (32, 57)):
    p[x, y] = C["dark"]
# outline around the legs
for (x, y) in list(leg_pixels):
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if 0 <= nx < W and 0 <= ny < H and p[nx, ny][3] == 0:
            p[nx, ny] = C["outline"]

# 3. upper body dropped on top
for y in range(H):
    for x in range(W):
        if upper(x, y) and src[x, y][3]:
            p[x, y + DROP] = src[x, y]

out.save(OUT)

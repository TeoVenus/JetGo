"""Draws the Loading Bay's open dock door, game/levels/backgrounds/dock_door.png:
the side cutaway of the hall's outer wall where the great roll-up door stands
open onto the yard, on screen 7 (`DockDoor` in level_28, see docs/LEVELS.md).

48x336, the sky's height: its bottom row is the dock floor's top. The yard
is on the right. From the left: the rolled-up door's drum on the inside
with the door's bottom bar under it, the lintel, the facade's cut edge
above the opening and the guide rail down the jamb to the floor; then a
yellow and black bollard outside the door. Background values only, except the bollard's safety paint.

Also game/levels/backgrounds/dock_door_top.png, 16x128: the facade's cut edge
going on up above it (`DockDoorTop` in level_28), seen in the ending's rise
into the sky; its panel seams keep the door's 32 px rhythm.

Usage, from the repository root: python art_source/backgrounds/loading_bay/dock_door.py
"""
from PIL import Image

OUT = "game/levels/backgrounds/dock_door.png"
W, H = 48, 336
# Where the opening's top is: 152 px over the floor (three workers tall).
OPENING = H - 152


def c(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


BLACK, SHADOW, SHADE, STEEL = c("181425"), c("262b44"), c("3a4466"), c("5a6988")
YELLOW = c("feae34")

img = Image.new("RGBA", (W, H))
px = img.load()


def rect(x0, y0, x1, y1, color):
    for y in range(y0, y1):
        for x in range(x0, x1):
            px[x, y] = color


# The facade's cut edge: dark cladding, lit on the left, panel seams.
rect(20, 0, 36, OPENING, SHADOW)
rect(20, 0, 21, OPENING, SHADE)
rect(35, 0, 36, OPENING, BLACK)
for y in range(31, OPENING, 32):
    rect(21, y, 35, y + 1, BLACK)
# The lintel over the opening.
rect(12, OPENING - 8, 36, OPENING, BLACK)
rect(13, OPENING - 7, 35, OPENING - 6, STEEL)
rect(13, OPENING - 6, 35, OPENING - 1, SHADE)
# The drum the door is rolled up on, inside the hall, over the lintel.
cx, cy, r = 10, OPENING - 18, 10
for y in range(cy - r - 1, cy + r + 2):
    for x in range(max(0, cx - r - 1), cx + r + 2):
        d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
        if d <= r - 0.5:
            # Lit from the top left.
            px[x, y] = SHADE if (x - cx) + (y - cy) < -r * 0.6 else SHADOW
        elif d <= r + 0.6:
            px[x, y] = BLACK
# The rolled door's turns.
for d in (4, 7):
    for x in range(cx - d, cx + d + 1):
        px[x, cy + d] = BLACK
# The door's bottom bar, hanging just under the drum.
rect(1, OPENING - 6, 20, OPENING - 3, BLACK)
rect(1, OPENING - 6, 20, OPENING - 5, STEEL)
# The guide rail down the jamb to the floor.
rect(19, OPENING, 22, H, BLACK)
rect(20, OPENING, 21, H, SHADE)
# A bollard outside the door, in safety stripes.
rect(36, H - 30, 45, H, BLACK)
for y in range(H - 29, H):
    color = YELLOW if ((y - (H - 29)) // 5) % 2 == 0 else BLACK
    rect(37, y, 44, y + 1, color)
rect(37, H - 29, 38, H, SHADE)
img.save(OUT)
print(OUT, img.size)

# The facade going on up over the picture: the same cladding and seams.
TOP_OUT = "game/levels/backgrounds/dock_door_top.png"
TOP_H = 128
img = Image.new("RGBA", (16, TOP_H))
px = img.load()
rect(0, 0, 16, TOP_H, SHADOW)
rect(0, 0, 1, TOP_H, SHADE)
rect(15, 0, 16, TOP_H, BLACK)
for y in range(TOP_H - 1, -1, -32):
    rect(1, y, 15, y + 1, BLACK)
img.save(TOP_OUT)
print(TOP_OUT, img.size)

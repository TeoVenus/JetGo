"""Builds the Control Room wall sheet, game/levels/backgrounds/control_room_wall.png,
from the Computer Room plain tile and features here: the plain tile, then
the features, in one row (see section_wall.gd).

The wall is repainted from WALL_COLORS: every pixel of the wall in those
colors, but not the machines drawn on it (the box around the big groups of
pixels in a feature that differ from the plain tile), so the machines keep
their steel. The plain tile is read from computer_room_plain.png here, in the
colors the features were drawn on.

Usage, from the repository root: python art_source/backgrounds/control_room/build_sheets.py
"""
from PIL import Image

HERE = "art_source/backgrounds/control_room/"
OUT = "game/levels/backgrounds/"
FEATURES = ["computer_room_mainframe", "computer_room_tape", "computer_room_terminal"]
# The steel blue wall was the platforms' color: dark teal.
WALL_COLORS = {"262b44": "193c3e", "3a4466": "265c42"}


# Fewer changed pixels in one group than this are wall, not machine.
MACHINE_MIN = 40


def rgba(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def repaint(tile, plain, colors):
    """`tile` with its wall (not its machine) in the new colors."""
    tile = tile.copy()
    px, pp = tile.load(), plain.load()
    changed = {(x, y) for y in range(128) for x in range(128) if px[x, y] != pp[x, y]}
    # The machine's own pixels: the big groups of changed pixels (stray
    # pixels the inpainting changed around it are wall).
    body = set()
    seen = set()
    for start in changed:
        if start in seen:
            continue
        group, stack = [], [start]
        seen.add(start)
        while stack:
            q = stack.pop()
            group.append(q)
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    n = (q[0] + dx, q[1] + dy)
                    if n in changed and n not in seen:
                        seen.add(n)
                        stack.append(n)
        if len(group) >= MACHINE_MIN:
            body.update(group)
    # Its whole box, so its parts drawn in the wall's own colors (under a
    # cabinet's overhanging top) stay with it.
    machine = set()
    if body:
        x0, x1 = min(x for x, _ in body), max(x for x, _ in body)
        y0, y1 = min(y for _, y in body), max(y for _, y in body)
        machine = {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}
    for y in range(128):
        for x in range(128):
            if (x, y) not in machine and px[x, y] in colors:
                px[x, y] = colors[px[x, y]]
    return tile


plain = Image.open(HERE + "computer_room_plain.png").convert("RGBA")
colors = {rgba(a): rgba(b) for a, b in WALL_COLORS.items()}
sheet = Image.new("RGBA", ((1 + len(FEATURES)) * 128, 128))
sheet.paste(repaint(plain, plain, colors), (0, 0))
for i, name in enumerate(FEATURES):
    tile = Image.open(HERE + name + ".png").convert("RGBA")
    sheet.paste(repaint(tile, plain, colors), ((i + 1) * 128, 0))
sheet.save(OUT + "control_room_wall.png")
print("control_room_wall", sheet.size)

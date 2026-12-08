"""Builds the Control Room wall sheets in game/levels/backgrounds/ from the
plain tiles and the features here: row 0 the plain tile then the features,
then (Offices only) one row per window view, each from blinds shut to open,
which the wall lays bottom to top (see section_wall.gd).

A floor in WALL_COLORS has its wall repainted: every pixel of the wall in
those colors, but not the machines drawn on it (the box around the big
groups of pixels in a feature that differ from the plain tile), so the machines keep their steel. Its plain tile is read from
<floor>_plain.png here, in the colors the features were drawn on.

Usage, from the repository root: python art_source/backgrounds/control_room/build_sheets.py
"""
import os
from PIL import Image

HERE = "art_source/backgrounds/control_room/"
OUT = "game/levels/backgrounds/"
FLOORS = {
    "computer_room": (["computer_room_mainframe", "computer_room_tape", "computer_room_terminal"], []),
    "control_room": (["control_room_monitors", "control_room_diagram", "control_room_alarm"], []),
    "offices": ([], [
        ["offices_window_0", "offices_window_1", "offices_window_2"],
        ["offices_window_b_0", "offices_window_b_1", "offices_window_b_2"],
    ]),
}
# The Computer Room's steel blue wall was the platforms' color: dark teal.
WALL_COLORS = {
    "computer_room": {"262b44": "193c3e", "3a4466": "265c42"},
}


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


for floor, (features, ramps) in FLOORS.items():
    source = HERE + floor + "_plain.png"
    if os.path.exists(source):
        plain = Image.open(source).convert("RGBA")
    else:
        plain = Image.open(OUT + floor + "_wall.png").convert("RGBA").crop((0, 0, 128, 128))
    colors = {rgba(a): rgba(b) for a, b in WALL_COLORS.get(floor, {}).items()}
    paint = (lambda tile: repaint(tile, plain, colors)) if colors else (lambda tile: tile)
    columns = max([1 + len(features)] + [len(ramp) for ramp in ramps])
    sheet = Image.new("RGBA", (columns * 128, (1 + len(ramps)) * 128))
    sheet.paste(paint(plain), (0, 0))
    for i, name in enumerate(features):
        sheet.paste(paint(Image.open(HERE + name + ".png").convert("RGBA")), ((i + 1) * 128, 0))
    for row, ramp in enumerate(ramps):
        for i, name in enumerate(ramp):
            sheet.paste(paint(Image.open(HERE + name + ".png").convert("RGBA")), (i * 128, (row + 1) * 128))
    sheet.save(OUT + floor + "_wall.png")
    print(floor, sheet.size)

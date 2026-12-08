"""Makes the Offices window's three daylight steps from the PixelLab window
(offices_window.png, colours snapped): 0 blinds shut, 1 blinds half up,
2 open. The windows look out into the Main Shaft, the next section's climb:
its far concrete wall, lit warm by daylight falling from far above and fading
into cool shadow lower down, with hoist gear hanging through it. The wall puts
the steps bottom to top on the Offices floor, so daylight grows as the worker
climbs.

Two views, so neighbouring windows never show the same one: "a" two hoist
cables, "b" a steel guide rail with its brackets and one cable.

Usage: python window_blinds.py <offices_window.png> <out_prefix> [a|b]
Writes <out_prefix>_0.png, _1.png, _2.png (view "a" if not given).
"""
import sys
from PIL import Image

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

# Warm daylight, never the platforms' pale blue-grey (it read as a ledge to
# stand on): amber light on the shaft wall, rust light between the slats.
HAZE, SLAT, SLAT_SHADE, RAIL = rgb("b86f50"), rgb("3a4466"), rgb("262b44"), rgb("262b44")
INK = rgb("181425")
# The four panes, inclusive (x0, y0, x1, y1), as PixelLab drew them.
PANES = [(43, 38, 61, 57), (66, 38, 84, 57), (43, 62, 61, 81), (66, 62, 84, 81)]
TOP, BOTTOM = 38, 81
# The far wall: cast concrete in 10 px pours, the upper panes lit by the
# daylight falling from above, the lower ones in shadow. Each pour is (first
# row, face, the seam under it; None on the bottom one, so the sill stays
# clean).
POURS = [
    (38, rgb("e4a672"), rgb("b86f50")),
    (48, rgb("b86f50"), rgb("733e39")),
    (62, rgb("5a6988"), rgb("3a4466")),
    (72, rgb("3a4466"), None),
]
# Formwork tie holes, in each pour's middle row, every 8 px (staggered).
TIE_STEP = 8
# Hoist gear, by column: cables 1 px, the guide rail 3 px (lit left edge).
VIEWS = {
    "a": {"cables": [48, 79], "rail": None},
    "b": {"cables": [51], "rail": 72},
}

src, prefix = sys.argv[1], sys.argv[2]
VIEW = VIEWS[sys.argv[3] if len(sys.argv) > 3 else "a"]
base = Image.open(src).convert("RGBA")

def in_pane(x, y):
    return any(x0 <= x <= x1 and y0 <= y <= y1 for x0, y0, x1, y1 in PANES)

def pour_at(y):
    found = POURS[0]
    for pour in POURS:
        if y >= pour[0]:
            found = pour
    return found

def shaft(px):
    for i, (first, face, seam) in enumerate(POURS):
        last = POURS[i + 1][0] - 1 if i + 1 < len(POURS) else BOTTOM
        for y in range(first, last + 1):
            for x in range(43, 85):
                if not in_pane(x, y):
                    continue
                px[x, y] = seam if y == last and seam else face
        middle = (first + last) // 2
        for x in range(43 + (i % 2) * TIE_STEP // 2, 85, TIE_STEP):
            if in_pane(x, middle):
                px[x, middle] = seam or SLAT_SHADE
    rail = VIEW["rail"]
    if rail is not None:
        for y in range(TOP, BOTTOM + 1):
            # A bracket bolts the rail to the wall at every other seam.
            if pour_at(y)[0] + 4 == y:
                for x in range(rail - 2, rail + 5):
                    if in_pane(x, y):
                        px[x, y] = INK
            for x, color in ((rail, SLAT), (rail + 1, SLAT_SHADE), (rail + 2, INK)):
                if in_pane(x, y):
                    px[x, y] = color
    for x in VIEW["cables"]:
        for y in range(TOP, BOTTOM + 1):
            if in_pane(x, y):
                px[x, y] = INK

def window(blind_bottom):
    im = base.copy()
    px = im.load()
    shaft(px)
    # Blinds down to blind_bottom: 2 px slats, 1 px gaps of dimmed light.
    for y in range(TOP, blind_bottom + 1):
        step = (y - TOP) % 3
        for x in range(43, 85):
            if in_pane(x, y):
                px[x, y] = HAZE if step == 2 else (SLAT if step == 0 else SLAT_SHADE)
    if blind_bottom >= TOP:
        # The bottom rail, over the panes and the mullion.
        for x in range(43, 85):
            px[x, min(blind_bottom + 1, BOTTOM)] = RAIL
    return im

window(BOTTOM - 1).save(prefix + "_0.png")
window(55).save(prefix + "_1.png")
window(TOP - 1).save(prefix + "_2.png")

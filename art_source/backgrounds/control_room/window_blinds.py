"""Makes the Offices window's three daylight steps from the PixelLab window
(offices_window.png, colours snapped): 0 blinds shut, 1 blinds half up,
2 open, on a warm dawn sky, with a far-off skyline low in the lower panes. The wall puts them
bottom to top on the Offices floor, so daylight grows as the worker climbs.

Two skylines, so neighbouring windows never show the same view: "a" low
broken rooftops, "b" a tall block, a gabled roof and a small factory with a
chimney.

Usage: python window_blinds.py <offices_window.png> <out_prefix> [a|b]
Writes <out_prefix>_0.png, _1.png, _2.png (skyline "a" if not given).
"""
import sys
from PIL import Image

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

# Warm dawn light, never the platforms' pale blue-grey (it read as a ledge to
# stand on): an amber sky, rust rooftops and light between the slats.
SKY, HAZE, SLAT, SLAT_SHADE, RAIL = rgb("e4a672"), rgb("b86f50"), rgb("3a4466"), rgb("262b44"), rgb("262b44")
# The four panes, inclusive (x0, y0, x1, y1), as PixelLab drew them.
PANES = [(43, 38, 61, 57), (66, 38, 84, 57), (43, 62, 61, 81), (66, 62, 84, 81)]
TOP, BOTTOM = 38, 81
# Far-off rooftops along the bottom of the lower panes: height per column,
# x 43-84 (the mullion's 62-65 is never drawn).
SKYLINES = {
    "a": [3, 3, 5, 5, 5, 2, 2, 4, 4, 7, 7, 7, 7, 3, 3, 3, 5, 5, 2, 2, 2, 4, 4, 4, 6, 6, 3, 3, 3, 5, 5, 5, 2, 2, 4, 4, 4, 6, 6, 6, 3, 3],
    "b": [2, 2, 2, 10, 10, 10, 10, 10, 10, 2, 2, 3, 4, 5, 6, 5, 4, 3, 2, 2, 2, 2, 2, 2, 2, 6, 6, 6, 6, 13, 13, 6, 6, 6, 3, 3, 3, 4, 4, 4, 2, 2],
}

src, prefix = sys.argv[1], sys.argv[2]
SKYLINE = SKYLINES[sys.argv[3] if len(sys.argv) > 3 else "a"]
base = Image.open(src).convert("RGBA")

def in_pane(x, y):
    return any(x0 <= x <= x1 and y0 <= y <= y1 for x0, y0, x1, y1 in PANES)

def window(blind_bottom):
    im = base.copy()
    px = im.load()
    for x0, y0, x1, y1 in PANES:
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                px[x, y] = SKY
    # Skyline across both lower panes, seen through the mullion gap.
    for i, x in enumerate(range(43, 85)):
        for y in range(BOTTOM - SKYLINE[i % len(SKYLINE)] + 1, BOTTOM + 1):
            if in_pane(x, y):
                px[x, y] = HAZE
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

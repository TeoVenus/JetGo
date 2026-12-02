"""Draws the catwalk platform 9-slice (48x48, 16 px slices) pixel by pixel.

Source of game/platform/platform_catwalk.png. Run with Pillow installed, then
copy platform_catwalk.png into game/platform/ (the 8x copy is a preview).
"""
from PIL import Image
C = {k: tuple(int(v[i:i+2],16) for i in (0,2,4))+(255,) for k,v in dict(
    lip="c0cbdc", steel="8b9bb4", mid="5a6988", dark="3a4466",
    rust="b86f50", rust_d="733e39", paint="feae34", paint_d="f77622").items()}
W = H = 48
im = Image.new("RGBA", (W, H)); p = im.load()
for y in range(H):
    for x in range(W):
        if y < 2: c = "lip"                      # bright top lip: "stand here"
        elif y == 2: c = "steel"
        elif y == 3: c = "dark"
        elif y < 12: c = ["steel", "mid", "dark", "dark"][x % 4]  # grate band
        elif y == 12: c = "dark"
        elif y == 13: c = "steel"                 # beam highlight under the grate
        elif y >= 44: c = "dark"                  # underside shadow
        else: c = "mid"                           # riveted plate body
        p[x, y] = C[c]
# one rivet per 16 px tile on the plate rows, lit from the top left
for ty in (16, 32):
    for tx in range(0, W, 16):
        rx, ry = tx + 7, ty + 4
        p[rx, ry] = C["steel"]; p[rx+1, ry] = C["dark"]; p[rx, ry+1] = C["dark"]
# dark plate seam every 16 px
for x in range(15, W, 16):
    for y in range(14, 44): p[x, y] = C["dark"]
# rust streaks running down from a few rivets
# only in the end tiles: the middle tiles repeat, so a streak there would stamp
for (x, y0, n) in ((8, 21, 7), (8, 37, 5), (40, 22, 4), (40, 37, 3)):
    for i in range(n): p[x, y0 + i] = C["rust"] if i < n - 2 else C["rust_d"]
# end caps: plain yellow paint on the grate band; lit left edge, dark right edge
for y in range(4, 12):
    for x in (1, 2): p[x, y] = C["paint"]
    p[3, y] = C["paint_d"]
    p[45, y] = C["paint"]; p[46, y] = C["paint_d"]
for y in range(2, 44):
    p[0, y] = C["steel"]; p[47, y] = C["dark"]
im.save("platform_catwalk.png")
im.resize((W*8, H*8), Image.NEAREST).save("platform_catwalk_8x.png")

"""Snaps the Control Room wall features' off-palette colours to Endesga 32
background values (see docs/ART.md, Backgrounds), inside the feature mask only.

Usage: python snap_features.py <in.png> <out.png>
"""
import sys
from PIL import Image

# PixelLab returned these; each goes to a background value (darker for the
# office furniture, which came back as bright as a platform).
SNAP = {
    "465270": "3a4466",  # mainframe lamp panel
    "414e52": "3a4466",  # monitor glass
    "546282": "5a6988",  # diagram lines
    "fef370": "733e39",  # diagram lamps: dim amber
    "4a5569": "3a4466",
    "894226": "733e39",
    "424654": "262b44",  # window frame
    "748193": "5a6988",  # window glass shade
    "b7c8d6": "8b9bb4",  # daylight: the one value over 5a6988 on the wall
    "4c4b57": "262b44",  # filing cabinet
    "686974": "3a4466",
    "7a7e89": "3a4466",
    "b79573": "733e39",  # folders
    "d3c7b4": "5a6988",  # labels
    "606575": "3a4466",  # water cooler
    "98999b": "5a6988",
    "c9c8c2": "5a6988",
    "432c05": "733e39",  # alarm lamps: dim amber
    "54698e": "5a6988",  # alarm box
}
MASK = (36, 36, 92, 92)

src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGBA")
px = im.load()
left = set()
for y in range(MASK[1], MASK[3]):
    for x in range(MASK[0], MASK[2]):
        key = "%02x%02x%02x" % px[x, y][:3]
        if key in SNAP:
            v = SNAP[key]
            px[x, y] = (int(v[0:2], 16), int(v[2:4], 16), int(v[4:6], 16), 255)
        left.add("%02x%02x%02x" % px[x, y][:3])
im.save(out)
print(out, sorted(left))

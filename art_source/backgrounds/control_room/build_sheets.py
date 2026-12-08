"""Builds the Control Room wall sheets in game/levels/backgrounds/ from the
plain tiles and the features here: row 0 the plain tile then the features,
row 1 (Offices only) the windows from shut to open, which the wall lays
bottom to top (see section_wall.gd).

Usage, from the repository root: python art_source/backgrounds/control_room/build_sheets.py
"""
from PIL import Image

HERE = "art_source/backgrounds/control_room/"
OUT = "game/levels/backgrounds/"
FLOORS = {
    "computer_room": (["computer_room_mainframe", "computer_room_tape", "computer_room_terminal"], []),
    "control_room": (["control_room_monitors", "control_room_diagram", "control_room_alarm"], []),
    "offices": (["offices_cabinet", "offices_cooler"], ["offices_window_0", "offices_window_1", "offices_window_2"]),
}

for floor, (features, ramp) in FLOORS.items():
    plain = Image.open(OUT + floor + "_wall.png").convert("RGBA").crop((0, 0, 128, 128))
    columns = max(1 + len(features), len(ramp))
    sheet = Image.new("RGBA", (columns * 128, (2 if ramp else 1) * 128))
    sheet.paste(plain, (0, 0))
    for i, name in enumerate(features):
        sheet.paste(Image.open(HERE + name + ".png").convert("RGBA"), ((i + 1) * 128, 0))
    for i, name in enumerate(ramp):
        sheet.paste(Image.open(HERE + name + ".png").convert("RGBA"), (i * 128, 128))
    sheet.save(OUT + floor + "_wall.png")
    print(floor, sheet.size)

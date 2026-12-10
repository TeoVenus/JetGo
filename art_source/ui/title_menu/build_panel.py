"""Cuts the PixelLab menu panel (panel_v1.png) into the pieces the game stacks.

A menu (ui/menu/menu_panel.gd) draws the top, one row per button and the
bottom, so any menu (title, pause, later settings and sections) gets as many
buttons as it needs from one drawing. Each row is the panel's first button row
(its lamp, bezel and black glass); the lit lamp is the row's lamp in the
gauge's lit yellow with a white glint at the top left.

Run from the repository root: python art_source/ui/title_menu/build_panel.py
Pixel measures shared with menu_panel.gd: TOP 21, ROW 40, BOTTOM 19, the glass
at (42, 5) 116x26 in a row, the lamp at (19, 15) 7x7.
"""
from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parents[2] / "game" / "ui" / "menu" / "sprites"

# The panel inside panel_v1.png (its bounding box).
LEFT, RIGHT = 24, 199
TOP_Y = 16
# The first button row: from 2 px above its bezel to 5 px below it.
ROW_Y, ROW_H = 37, 40
# The bottom: 5 px after the last row as in the drawing, to the outline.
BOTTOM_Y, BOTTOM_END = 156, 175

LAMP = (43, 52, 7, 7)  # x, y, width, height in panel_v1.png
LAMP_DARK = (0x3E, 0x27, 0x31)
LIT = (0xFE, 0xE7, 0x61, 255)
GLINT = (0xFF, 0xFF, 0xFF, 255)


def main() -> None:
    panel = Image.open(HERE / "panel_v1.png").convert("RGBA")
    OUT.mkdir(parents=True, exist_ok=True)
    panel.crop((LEFT, TOP_Y, RIGHT, ROW_Y)).save(OUT / "menu_panel_top.png")
    panel.crop((LEFT, ROW_Y, RIGHT, ROW_Y + ROW_H)).save(OUT / "menu_panel_row.png")
    panel.crop((LEFT, BOTTOM_Y, RIGHT, BOTTOM_END)).save(OUT / "menu_panel_bottom.png")

    x, y, w, h = LAMP
    lamp = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    glint = None
    for ly in range(h):
        for lx in range(w):
            if panel.getpixel((x + lx, y + ly))[:3] == LAMP_DARK:
                lamp.putpixel((lx, ly), LIT)
                if glint is None:
                    glint = (lx, ly)
    # The glint one pixel in from the lamp's top-left edge.
    lamp.putpixel((glint[0], glint[1] + 1), GLINT)
    lamp.save(OUT / "menu_lamp_lit.png")


if __name__ == "__main__":
    main()

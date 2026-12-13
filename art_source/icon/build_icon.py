"""Builds the game's icon (docs/ART.md, Game icon) from the worker's idle sprite.

The worker's head and jetpack, cropped 32x32 from game/player/sprites/worker_idle.png
onto the darkest background (181425), then scaled up 8x with nearest neighbour to
the 256x256 Godot asks for (window icon and web favicon; it scales it down itself).
Run it from the repository root: python art_source/icon/build_icon.py
"""

from PIL import Image

SPRITE = "game/player/sprites/worker_idle.png"
# The crop's top left in the sprite: the hard hat, the mask, the tank with its lamp.
CROP_AT = (5, 14)
SIZE = 32
SCALE = 8
BACKGROUND = (0x18, 0x14, 0x25, 255)

sprite = Image.open(SPRITE).convert("RGBA")
icon = Image.new("RGBA", (SIZE, SIZE), BACKGROUND)
x, y = CROP_AT
icon.alpha_composite(sprite.crop((x, y, x + SIZE, y + SIZE)))
icon.save("art_source/icon/icon_32.png")
icon.resize((SIZE * SCALE, SIZE * SCALE), Image.NEAREST).save("game/icon.png")
print("game/icon.png", SIZE * SCALE, "px")

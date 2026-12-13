"""Builds the itch.io page art (docs/ART.md, itch.io page art) into art_source/itch/out/.

Everything is the game's own pixels: frames captured from the running game
(captures/, see itch.md for how), the title logo and the ending's sky. Each
picture is scaled up by a whole number with nearest neighbour, since itch shows
images at their own size and smooths any other scaling.

- cover.png, 630x500: itch's cover (the browse grid). The worker mid-flight in
  the Reactor Core, a 315x250 crop at 2x, with the title logo over a dimmed top
  (as the title screen dims the room behind it).
- background.png, 1920x1392: the page background. The ending's sky over the
  far factory (game/levels/backgrounds/surface_top.png over surface.png) at
  3x, dithered down into 181425 (the page color) at its foot so it never ends
  on a hard edge. Palette colors only.
- banner.png, 600x212: the page's header, the title logo at 2x on transparent.
- screenshot_1..4.png, 1280x720: one view a section at 2x, the game's size
  doubled.
- launch.gif, 640x360: one charge, launch and landing on the first screen, a
  320x180 crop at 2x, 30 frames a second, a short hold on the landing.

Run it from the repository root: python art_source/itch/build_itch.py
"""

from pathlib import Path

from PIL import Image

HERE = Path("art_source/itch")
CAPTURES = HERE / "captures"
OUT = HERE / "out"
GAME = Path("game")
LOGO = GAME / "ui/title/sprites/title_logo.png"
SKY_TOP = GAME / "levels/backgrounds/surface_top.png"
SKY = GAME / "levels/backgrounds/surface.png"

PAGE = (0x18, 0x14, 0x25, 255)

# The cover: where its 315x250 crop starts in the capture, and the dimming
# behind the logo (alpha of 181425 down to this row, then fading out over the
# next rows).
COVER_CAPTURE = CAPTURES / "reactor_core_flight.png"
COVER_AT = (100, 70)
COVER_SIZE = (315, 250)
COVER_DIM = 0.7
COVER_DIM_TO = 100
COVER_DIM_FADE = 35

# The background: scale, and how many rows (before scaling) at its foot
# dither down into the page color.
BACKGROUND_SCALE = 3
BACKGROUND_FADE = 96
BAYER = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]

SCREENSHOTS = ["reactor_core_flight", "cooling_ventilation", "control_room", "loading_bay"]

# The GIF: the crop (left, top) of its 320x180 window in each frame, the frame
# time and the hold on the last frame, ms.
GIF_AT = (240, 140)
GIF_SIZE = (320, 180)
GIF_FRAME_MS = 33
GIF_HOLD_MS = 900


def scaled(image: Image.Image, scale: int) -> Image.Image:
    return image.resize((image.width * scale, image.height * scale), Image.NEAREST)


def cover() -> Image.Image:
    x, y = COVER_AT
    w, h = COVER_SIZE
    picture = Image.open(COVER_CAPTURE).convert("RGBA").crop((x, y, x + w, y + h))
    shade = Image.new("RGBA", picture.size)
    for row in range(h):
        alpha = COVER_DIM if row < COVER_DIM_TO else max(
            0.0, COVER_DIM * (1 - (row - COVER_DIM_TO) / COVER_DIM_FADE))
        shade.paste((*PAGE[:3], round(255 * alpha)), (0, row, w, row + 1))
    picture.alpha_composite(shade)
    logo = Image.open(LOGO).convert("RGBA")
    picture.alpha_composite(logo, ((w - logo.width) // 2, 4))
    return scaled(picture, 2)


def background() -> Image.Image:
    top = Image.open(SKY_TOP).convert("RGBA")
    sky = Image.open(SKY).convert("RGBA")
    picture = Image.new("RGBA", (top.width, top.height + sky.height), PAGE)
    picture.alpha_composite(top, (0, 0))
    picture.alpha_composite(sky, (0, top.height))
    pixels = picture.load()
    start = picture.height - BACKGROUND_FADE
    for row in range(start, picture.height):
        # How far into the fade, 0 to 1: that share of the pixels turns page
        # color, picked by the Bayer matrix so the dither is even.
        share = (row - start + 1) / BACKGROUND_FADE
        for column in range(picture.width):
            if BAYER[row % 4][column % 4] < share * 16:
                pixels[column, row] = PAGE
    return scaled(picture, BACKGROUND_SCALE)


def banner() -> Image.Image:
    return scaled(Image.open(LOGO).convert("RGBA"), 2)


def launch_gif(path: Path) -> None:
    x, y = GIF_AT
    w, h = GIF_SIZE
    frames = [
        scaled(Image.open(f).convert("RGB").crop((x, y, x + w, y + h)), 2)
        .quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        for f in sorted((CAPTURES / "launch").glob("g_*.png"))
    ]
    times = [GIF_FRAME_MS] * len(frames)
    times[-1] = GIF_HOLD_MS
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=times, loop=0,
                   optimize=True, disposal=1)


def main() -> None:
    OUT.mkdir(exist_ok=True)
    cover().save(OUT / "cover.png")
    background().save(OUT / "background.png")
    banner().save(OUT / "banner.png")
    for number, name in enumerate(SCREENSHOTS, 1):
        scaled(Image.open(CAPTURES / f"{name}.png").convert("RGB"), 2).save(
            OUT / f"screenshot_{number}.png")
    launch_gif(OUT / "launch.gif")
    for path in sorted(OUT.iterdir()):
        with Image.open(path) as image:
            print(f"{path}  {image.width}x{image.height}")


if __name__ == "__main__":
    main()

"""Draws the Reactor Core electric fence: a 16x32 tile that repeats up the
left and right screen walls, and the sheets of the arcs crackling on it.

Writes into game/wall/sprites/:
- fence_reactor_left.png, fence_reactor_right.png: the tile. The right one is
  the left mirrored, with highlights moved back to the left side of each
  part, so the light stays top left.
- fence_reactor_arcs_left.png, fence_reactor_arcs_right.png: 4 frames of
  20x96, left to right, a loop at 80 ms a frame. Built from the PixelLab VFX
  export fence_reactor_arcs_pixellab.png (2x2 frames of 16x94, cropped).
  Frame x 0-15 lies over the wall, x 16-19 is the sparks spitting into the
  room (mirrored on the right wall). Frame row 0 lies on tile row 26 (the
  middle of an insulator) and the sheet repeats every 96 px.
And into this folder fence_reactor_8x.png (the tiles) and
fence_reactor_preview.gif (both walls full height with the arcs, at 2x).

Left wall, from the screen edge inward: a riveted steel post with red and
white hazard stripes, a chain-link mesh over the dark, and the live red
busbar along the play side. A steel crossbar with a white ceramic insulator
holds the busbar every 32 px; the arcs (a separate animated overlay) jump
between the insulators. Design from the PixelLab concepts noted in
fence_reactor.md.

Run: python art_source/wall/fence_reactor.py
"""

from pathlib import Path

from PIL import Image

C = {
    "O": "181425", "d": "262b44", "D": "3a4466", "M": "5a6988",
    "L": "8b9bb4", "H": "c0cbdc", "W": "ffffff",
    "R": "e43b44", "r": "a22633",
}
W, H = 16, 32


def draw_left() -> list[list[str]]:
    p = [["O"] * W for _ in range(H)]
    # Chain-link mesh, x 6-12: two diagonal wire sets crossing in 8 px
    # diamonds on the dark, one lit, one in shadow. Period 8 tiles in 32.
    for y in range(H):
        for x in range(6, 13):
            if (x - y) % 8 == 0:
                p[y][x] = "M"
            elif (x + y) % 8 == 0:
                p[y][x] = "D"
    # Steel post, x 0-4, outline at 5: lit left column, shaded right column.
    for y in range(H):
        p[y][0] = "D"
        p[y][1] = "L"
        p[y][2] = "M"
        p[y][3] = "M"
        p[y][4] = "D"
        p[y][5] = "O"
    # Hazard stripes on the post, rows 4-17: diagonal red and white bands,
    # a shade darker on the post's right column.
    for y in range(4, 18):
        for x in range(1, 5):
            red = ((x + y) // 3) % 2 == 0
            if x == 4:
                p[y][x] = "r" if red else "L"
            else:
                p[y][x] = "R" if red else "H"
    for x in range(1, 5):
        p[3][x] = "O"
        p[18][x] = "O"
    # Rivets above and below the stripes.
    for ry in (1, 21):
        p[ry][2] = "H"
        p[ry][3] = "D"
        p[ry + 1][2] = "D"
    # Steel crossbar, rows 24-28, from the post to the busbar.
    for x in range(5, 13):
        p[23][x] = "O"
        p[24][x] = "L"
        p[25][x] = "M"
        p[26][x] = "M"
        p[27][x] = "D"
        p[28][x] = "O"
    p[25][7] = "H"; p[26][7] = "D"  # bolt
    # Live busbar along the play side, x 13-15: outline, lit red, dark red.
    for y in range(H):
        p[y][13] = "O"
        p[y][14] = "R"
        p[y][15] = "r"
    # Ceramic insulator clamping the busbar to the crossbar: white ribs,
    # grey grooves, rows 22-29, x 11-15.
    ins = [
        ".OOOO",
        "OHWWH",
        ".LHHL",
        "OHWWH",
        ".LHHL",
        "OHWWH",
        ".LHHL",
        ".OOOO",
    ]
    for dy, row in enumerate(ins):
        for dx, ch in enumerate(row):
            if ch != ".":
                p[22 + dy][11 + dx] = ch
    return p


def mirror(p: list[list[str]]) -> list[list[str]]:
    """Mirrors the left tile for the right wall, keeping the light top left:
    each part's lit column goes back to its left side."""
    m = [row[::-1] for row in p]
    for y in range(H):
        # Post: left tile x 0-4 -> right x 11-15 (x 15 is the screen edge).
        if 4 <= y < 18:
            # Stripes: keep the bands, move the darker shade to the right.
            m[y][11] = {"r": "R", "L": "H"}[m[y][11]]
            m[y][14] = {"R": "r", "H": "L"}[m[y][14]]
        else:
            m[y][11], m[y][14] = m[y][14], m[y][11]
        # Busbar: lit column on the left (not where the insulator covers it).
        if m[y][0] == "r" and m[y][1] == "R":
            m[y][0], m[y][1] = "R", "r"
    return m


def to_image(p: list[list[str]]) -> Image.Image:
    im = Image.new("RGBA", (W, H))
    for y in range(H):
        for x in range(W):
            v = C[p[y][x]]
            im.putpixel((x, y), tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    return im


ARC_W, ARC_H, ARC_FRAMES = 20, 96, 4
## Tile row under arc frame row 0.
ARC_TILE_ROW = 26


def arc_sheets() -> tuple[Image.Image, Image.Image]:
    """The left and right arc sheets from the PixelLab export."""
    src = Image.open(Path(__file__).with_name("fence_reactor_arcs_pixellab.png")).convert("RGBA")
    fw, fh = src.width // 2, src.height // 2
    left = Image.new("RGBA", (ARC_W * ARC_FRAMES, ARC_H))
    right = Image.new("RGBA", (ARC_W * ARC_FRAMES, ARC_H))
    for i in range(ARC_FRAMES):
        f = src.crop(((i % 2) * fw, (i // 2) * fh, (i % 2 + 1) * fw, (i // 2 + 1) * fh))
        frame = Image.new("RGBA", (ARC_W, ARC_H))
        # The export is cropped to what it draws: canvas x 4-19, y 0-93.
        frame.paste(f, (ARC_W - fw, 0))
        left.paste(frame, (i * ARC_W, 0))
        right.paste(frame.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (i * ARC_W, 0))
    return left, right


def preview(tile_l: Image.Image, tile_r: Image.Image, arcs_l: Image.Image,
        arcs_r: Image.Image) -> None:
    """Both walls at full screen height, 640 apart squeezed to 96, at 2x."""
    gap = 96
    frames = []
    for i in range(ARC_FRAMES):
        im = Image.new("RGBA", (W * 2 + gap, 360), "#181425")
        for y in range(0, 360, H):
            im.paste(tile_l, (0, y))
            im.paste(tile_r, (W + gap, y))
        fl = arcs_l.crop((i * ARC_W, 0, (i + 1) * ARC_W, ARC_H))
        fr = arcs_r.crop((i * ARC_W, 0, (i + 1) * ARC_W, ARC_H))
        for y in range(ARC_TILE_ROW - ARC_H, 360, ARC_H):
            im.alpha_composite(fl, (0, max(y, 0)), (0, max(-y, 0)))
            im.alpha_composite(fr, (W * 2 + gap - ARC_W, max(y, 0)), (0, max(-y, 0)))
        frames.append(im.resize((im.width * 2, im.height * 2), Image.NEAREST))
    frames[0].save(Path(__file__).with_name("fence_reactor_preview.gif"), save_all=True,
            append_images=frames[1:], duration=80, loop=0, disposal=2)


def main() -> None:
    root = Path(__file__).resolve().parents[2]
    out = root / "game" / "wall" / "sprites"
    out.mkdir(parents=True, exist_ok=True)
    left = to_image(draw_left())
    right = to_image(mirror(draw_left()))
    left.save(out / "fence_reactor_left.png")
    right.save(out / "fence_reactor_right.png")
    arcs_l, arcs_r = arc_sheets()
    arcs_l.save(out / "fence_reactor_arcs_left.png")
    arcs_r.save(out / "fence_reactor_arcs_right.png")
    preview(left, right, arcs_l, arcs_r)
    # Preview: both walls three tiles tall on the far background color.
    pv = Image.new("RGBA", (W * 2 + 32, H * 3), "#181425")
    for i in range(3):
        pv.paste(left, (0, i * H))
        pv.paste(right, (W + 32, i * H))
    pv.resize((pv.width * 8, pv.height * 8), Image.NEAREST).save(
        Path(__file__).with_name("fence_reactor_8x.png"))


if __name__ == "__main__":
    main()

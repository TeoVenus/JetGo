"""Builds game/ending/sprites/sky_bird.png: the far birds in the yard's sky
(art_source/ending/sky_life.md), one row per size, far to near reversed: row 0
the nearest (9 px, PixelLab's VFX bird), row 1 5 px, row 2 3 px, row 3 a dot.
Each row is one wingbeat of 4 frames of 9x5: glide, wings up, glide, wings
down. The body sits on column 4, the bottom row the lowest pixel.

Usage, from the repository root:
    python art_source/ending/build_sky_birds.py
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game" / "ending" / "sprites" / "sky_bird.png"
COLOR = (0x3E, 0x27, 0x31, 255)
W, H = 9, 5

# Each frame: rows from the top, centred on column 4 when narrower.
GLIDE_L = ["#########", "...###...", "....#...."]
UP_L = ["#.......#", "##.....##", ".##.#.##.", "...###...", "....#...."]
DOWN_L = ["...###...", ".#######.", "##..#..##"]
GLIDE_M = ["#####", "..#.."]
UP_M = ["#...#", ".#.#.", "..#.."]
DOWN_M = [".###.", "#...#"]
GLIDE_S = ["###"]
UP_S = ["#.#", ".#."]
DOWN_S = [".#.", "#.#"]
DOT = ["#"]

ROWS = [
    [GLIDE_L, UP_L, GLIDE_L, DOWN_L],
    [GLIDE_M, UP_M, GLIDE_M, DOWN_M],
    [GLIDE_S, UP_S, GLIDE_S, DOWN_S],
    [DOT, DOT, DOT, DOT],
]


def main() -> None:
    sheet = Image.new("RGBA", (W * 4, H * len(ROWS)))
    for r, frames in enumerate(ROWS):
        for f, rows in enumerate(frames):
            left = f * W + (W - len(rows[0])) // 2
            top = r * H + H - len(rows)
            for y, row in enumerate(rows):
                for x, c in enumerate(row):
                    if c == "#":
                        sheet.putpixel((left + x, top + y), COLOR)
    sheet.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()

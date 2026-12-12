"""Builds game/levels/backgrounds/exit_sign.png: the lit EXIT sign on the
Loading Bay's wall beside the open dock door on its last screen (screen 7,
`ExitSign` in game/levels/level_28.tscn), its arrow pointing out through the
door. A box sign of dark glass in a steel frame, the letters and arrow lit in
the exit's green (docs/ART.md, Color roles: green means the exit), hung on two
short bolts.

Usage, from the repository root:
    python art_source/backgrounds/loading_bay/exit_sign.py
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "game" / "levels" / "backgrounds" / "exit_sign.png"

BLACK = "181425"
SHADE = "262b44"
LIT_EDGE = "3a4466"
GREEN = "63c74d"
GREEN_DIM = "3e8948"

# 3x5 letters and a 5x5 arrow, "#" lit.
GLYPHS = {
    "E": ["###", "#..", "##.", "#..", "###"],
    "X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
    "I": ["###", ".#.", ".#.", ".#.", "###"],
    "T": ["###", ".#.", ".#.", ".#.", ".#."],
    ">": ["..#..", "...#.", "#####", "...#.", "..#.."],
}
TEXT = "EXIT"
PAD = 2  # glass around the letters
GAP = 2  # between the word and the arrow


def main() -> None:
    word = sum(len(GLYPHS[c][0]) + 1 for c in TEXT) - 1
    face_w = PAD + word + GAP + 5 + PAD
    face_h = PAD + 5 + PAD
    w, h = face_w + 2, face_h + 2
    img = Image.new("RGBA", (w, h + 2))

    def put(x: int, y: int, colour: str) -> None:
        img.putpixel((x, y), (*bytes.fromhex(colour), 255))

    # The bolts it hangs on, then the frame lit from the top left.
    for x in (3, w - 4):
        put(x, 0, SHADE)
        put(x, 1, BLACK)
    for x in range(w):
        put(x, 2, LIT_EDGE if x < w - 1 else BLACK)
        put(x, h + 1, BLACK)
    for y in range(2, h + 2):
        put(0, y, LIT_EDGE if y < h + 1 else BLACK)
        put(w - 1, y, BLACK)
    for y in range(3, h + 1):
        for x in range(1, w - 1):
            put(x, y, BLACK)
    # The letters, then the arrow, lit; their lower edge one step dimmer.
    x0, y0 = 1 + PAD, 3 + PAD
    glyphs = [GLYPHS[c] for c in TEXT]
    cursor = x0
    for glyph in glyphs:
        for gy, row in enumerate(glyph):
            for gx, cell in enumerate(row):
                if cell == "#":
                    put(cursor + gx, y0 + gy, GREEN if gy < 4 else GREEN_DIM)
        cursor += len(glyph[0]) + 1
    cursor += GAP - 1
    for gy, row in enumerate(GLYPHS[">"]):
        for gx, cell in enumerate(row):
            if cell == "#":
                put(cursor + gx, y0 + gy, GREEN if gy < 4 else GREEN_DIM)
    img.save(OUT)
    print(OUT, img.size)


if __name__ == "__main__":
    main()

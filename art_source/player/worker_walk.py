"""Builds the walk, game/player/sprites/worker_walk.png: 8 frames of 48x64,
left to right, facing right, feet on the bottom row.

From worker_walk_pixellab.png (see worker_walk.md): 9 frames of 64x92 in a
row, the idle frame first, sitting at IDLE_AT. Frames 1-8 are one full cycle
(a step with each leg); frame 8 is back on the idle pose, so the loop and the
moves from and to idle need no in-between.

Run: python art_source/player/worker_walk.py
"""

from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
SPRITES = HERE.parents[1] / "game/player/sprites"

CELL = (64, 92)
IDLE_AT = (8, 14)
W, H = 48, 64
FRAMES = range(1, 9)


def main() -> None:
    sheet = Image.open(HERE / "worker_walk_pixellab.png").convert("RGBA")
    out = Image.new("RGBA", (W * len(FRAMES), H))
    for k, i in enumerate(FRAMES):
        cell = sheet.crop((i * CELL[0], 0, (i + 1) * CELL[0], CELL[1]))
        # Nothing of the worker may fall outside the 48x64 frame.
        assert cell.getbbox() is None or (
            cell.crop(cell.getbbox()).size <= (W, H)
            and IDLE_AT[0] <= cell.getbbox()[0] and cell.getbbox()[2] <= IDLE_AT[0] + W
            and IDLE_AT[1] <= cell.getbbox()[1] and cell.getbbox()[3] <= IDLE_AT[1] + H
        ), f"frame {i} reaches past the 48x64 frame"
        out.paste(cell.crop((IDLE_AT[0], IDLE_AT[1], IDLE_AT[0] + W, IDLE_AT[1] + H)), (k * W, 0))
    assert set(out.getchannel("A").get_flattened_data()) <= {0, 255}
    out.save(SPRITES / "worker_walk.png")
    print("wrote", SPRITES / "worker_walk.png")


if __name__ == "__main__":
    main()

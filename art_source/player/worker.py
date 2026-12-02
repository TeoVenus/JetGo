"""Draws the worker sprites pixel by pixel from character grids.

Source of game/player/worker_idle.png (48x64, facing right, feet on the bottom
row centered on x 24). Each grid row is (start column, pixels); one character
is one pixel, mapped to an Endesga 32 color below; '.' is transparent.
Run from this folder with Pillow installed.
"""
from PIL import Image

W, H = 48, 64
OUT_DIR = "../../game/player/"

COLORS = {
    "#": "181425",  # outline
    "Y": "feae34",  # hard hat
    "y": "f77622",  # hard hat shadow
    "S": "e8b796",  # skin
    "s": "c28569",  # skin shadow
    "C": "2ce8f5",  # goggle lens
    "W": "ffffff",  # glint, dial face
    "O": "f77622",  # coveralls
    "R": "be4a2f",  # coveralls shadow
    "D": "733e39",  # coveralls deep shadow, boots, mustache, straps
    "b": "b86f50",  # boot and glove highlight
    "d": "3e2731",  # hair, soles, unlit lamp
    "L": "c0cbdc",  # steel highlight, name patch
    "m": "8b9bb4",  # steel
    "g": "5a6988",  # steel shadow
    "k": "3a4466",  # steel deep shadow
}

IDLE = [
    # jetpack on the back (drawn first, behind the body): lamp, steel tank with dial and straps, taped nozzle
    (29, 12, "#####"),
    (30, 12, "#ddd#"),
    (31, 12, "#ddd#"),
    (32, 10, "##LLLmm##"),
    (33, 9, "#LLLLmmmmg#"),
    (34, 9, "#LLLmmmmgg#"),
    (35, 9, "#LLmmmmmgg#"),
    (36, 9, "#DDDDDDDDD#"),
    (37, 9, "#Lm####mgg#"),
    (38, 9, "#Lm#WWR#gg#"),
    (39, 9, "#Lm#WWW#gg#"),
    (40, 9, "#Lm####mgg#"),
    (41, 9, "#LLmmmmmgg#"),
    (42, 9, "#LLmmmmmgg#"),
    (43, 9, "#LLmmmmkgg#"),
    (44, 9, "#LLmmmkkgg#"),
    (45, 9, "#LLmmmmmgg#"),
    (46, 9, "#DDDDDDDDD#"),
    (47, 9, "#LLmmmmmgg#"),
    (48, 9, "#Lmmmmmggg#"),
    (49, 9, "#mmmmmgggk#"),
    (50, 9, "#gmmmggggk#"),
    (51, 10, "#ggggggk#"),
    (52, 11, "#######"),
    (53, 12, "#mmg#"),
    (54, 12, "#mDg#"),
    (55, 11, "#mmmgg#"),
    (56, 11, "#kkkkk#"),
    (57, 11, "#######"),
    # hard hat, goggles pushed up on it
    (18, 21, "#######"),
    (19, 19, "##YYYYYYY##"),
    (20, 18, "#YYYYYYYYYYY#"),
    (21, 17, "#YYYYYYYYYYYYy#"),
    (22, 17, "#YYYYYYYYYY####"),
    (23, 16, "#gggggggggg#CCW#"),
    (24, 16, "#kkkkkkkkkk#CCC#"),
    (25, 16, "#YYYYYYYYYYY####y#"),
    (26, 15, "#yYYYYYYYYYYYYYYyy#"),
    (27, 14, "#yyyyyyyyyyyyyyyyyyy##"),
    (28, 15, "#####################"),
    # face: hair at the back, eye, big nose, mustache
    (29, 19, "#ddSSSSSSSSSs#"),
    (30, 19, "#dSSSSSSS#SSSS#"),
    (31, 19, "#dSSsSSSSSSSSSS#"),
    (32, 19, "#dSsSSSSSDDDDSS#"),
    (33, 20, "#SSSSSSDDDDDD#"),
    (34, 20, "#sSSSSSSsss#"),
    (35, 21, "##ssss####"),
    # torso, arm hanging in front, name patch, round belly
    (36, 18, "#DDDOOOOOOOO##"),
    (37, 17, "#RRR##OO##OOOOO#"),
    (38, 17, "#RRR#OOOO#LLOOOR#"),
    (39, 17, "#RRR#OOOR#OOOOORR#"),
    (40, 17, "#RRR#OOOR#OOOOORR#"),
    (41, 17, "#RRR#OOOR#OOOOORR#"),
    (42, 17, "#RRR#OOOR#OOOOORR#"),
    (43, 17, "#RRR#OOOR#OOOOORR#"),
    (44, 17, "#RRR#OORR#RRRRRR#"),
    (45, 17, "#DDD#ORRR#DDDDDD#"),
    (46, 17, "#RRR#bbbb#RRRRRR#"),
    (47, 17, "#RRR#bbbD#RRRRR#"),
    (48, 17, "#DDDD####DDDDDD#"),
    # legs: far leg darker
    (49, 17, "#RRRRR##OOOOOO#"),
    (50, 17, "#RRRRR#OOOOOOR#"),
    (51, 17, "#RRRRR#OOOOOOR#"),
    (52, 17, "#RRRRR#OOOOOOR#"),
    (53, 17, "#RRRRR#OOOOOOR#"),
    (54, 17, "#RRRRR#OOOOOOR#"),
    (55, 17, "#RRRRR#OOOOOOR#"),
    (56, 17, "#RRRRR#OOOOOOR#"),
    (57, 17, "#DRRRD#ROOOORR#"),
    (58, 17, "#DDDD#DRRRRRD#"),
    # chunky boots
    (59, 16, "#DDDDD#DDDDDDD#"),
    (60, 15, "#bDDDDD#bDDDDDDD#"),
    (61, 14, "#bDDDDDD#bDDDDDDDD#"),
    (62, 14, "#dddddd#ddddddddddd#"),
    (63, 14, "####################"),
]


def draw(rows: list[tuple[int, int, str]]) -> Image.Image:
    image = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pixels = image.load()
    for y, x0, line in rows:
        assert x0 + len(line) <= W, (y, x0, line)
        for i, ch in enumerate(line):
            if ch != ".":
                hex_color = COLORS[ch]
                pixels[x0 + i, y] = tuple(int(hex_color[j:j + 2], 16) for j in (0, 2, 4)) + (255,)
    return image


if __name__ == "__main__":
    draw(IDLE).save(OUT_DIR + "worker_idle.png")

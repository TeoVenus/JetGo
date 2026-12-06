"""Thins the rust on the Reactor Core wall sheet (see reactor_core.md).

Removes whole rust drips (8-connected groups of the rust color `3e2731`),
spread evenly over the tile, until about SHARE of the rust is gone, and
paints each removed pixel with the wall under it: the seam line if its row
or column is one, else the plate. The plain tile wraps on every edge, so its
drips are found on the wrapped tile and the same pixels are removed from
every tile wherever that tile still shows the plain wall; each feature's own
rust (inside its middle plate) is thinned the same way on its own.
Deterministic: the same sheet every run.

Usage: python reactor_core_rust.py <sheet.png> [share]
Rewrites the sheet in place.
"""
import sys

from PIL import Image

RUST = (0x3E, 0x27, 0x31, 255)
TILE = 128
SHARE = 0.35


def groups(pixels, cells, wrap):
    """8-connected groups of `cells` (a set of (x, y)), wrapping if asked."""
    left = set(cells)
    found = []
    while left:
        start = left.pop()
        group = [start]
        todo = [start]
        while todo:
            x, y = todo.pop()
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    n = (x + dx, y + dy)
                    if wrap:
                        n = (n[0] % TILE, n[1] % TILE)
                    if n in left:
                        left.remove(n)
                        group.append(n)
                        todo.append(n)
        found.append(group)
    return found


def pick(found, total, share):
    """Whole groups spread evenly over the tile: in reading order (32 px
    bands, then left to right), every group whose running share falls
    behind `share`, so each part of the wall loses about the same."""
    def key(group):
        xs = [x for x, _ in group]
        ys = [y for _, y in group]
        return (min(ys) // 32, sum(xs) / len(xs))

    chosen = []
    removed = 0
    seen = 0
    for group in sorted(found, key=key):
        seen += len(group)
        if removed + len(group) <= share * seen + 2:
            chosen.extend(group)
            removed += len(group)
    return set(chosen)


def fill(tile, gone):
    """The wall color under each pixel of `gone`, read from `tile`'s grid:
    a seam line where its row or column is one (most of its other pixels
    share one color that is not the plate's), else the plate."""
    from collections import Counter

    plate = Counter(c for c in tile.values() if c != RUST).most_common(1)[0][0]

    def line(cells):
        counts = Counter(tile[c] for c in cells if tile[c] != RUST)
        color, n = counts.most_common(1)[0]
        return color if color != plate and n >= 0.6 * sum(counts.values()) else None

    rows = {y: line([(x, y) for x in range(TILE)]) for y in range(TILE)}
    columns = {x: line([(x, y) for y in range(TILE)]) for x in range(TILE)}
    return {(x, y): rows[y] or columns[x] or plate for x, y in gone}


def main():
    path = sys.argv[1]
    share = float(sys.argv[2]) if len(sys.argv) > 2 else SHARE
    sheet = Image.open(path).convert("RGBA")
    px = sheet.load()
    count = sheet.width // TILE
    plain = {(x, y): px[x, y] for x in range(TILE) for y in range(TILE)}

    rust = {c for c, v in plain.items() if v == RUST}
    gone = pick(groups(plain, rust, True), len(rust), share)
    colors = fill(plain, gone)
    before = sum(1 for t in range(count) for x in range(TILE) for y in range(TILE)
                 if px[t * TILE + x, y] == RUST)
    for t in range(count):
        own = {}
        for x in range(TILE):
            for y in range(TILE):
                c = px[t * TILE + x, y]
                own[x, y] = c
        # The plain wall's drips, wherever this tile still shows it.
        for (x, y), c in colors.items():
            if own[x, y] == plain[x, y]:
                px[t * TILE + x, y] = c
        if t == 0:
            continue
        # The feature's own rust, where it differs from the plain wall.
        feature_rust = {xy for xy, c in own.items() if c == RUST and plain[xy] != RUST}
        if feature_rust:
            mine = pick(groups(own, feature_rust, False), len(feature_rust), share)
            for xy, c in fill(own, mine).items():
                px[t * TILE + xy[0], xy[1]] = c
    after = sum(1 for t in range(count) for x in range(TILE) for y in range(TILE)
                if px[t * TILE + x, y] == RUST)
    sheet.save(path)
    print(f"rust pixels {before} -> {after} ({1 - after / before:.0%} removed)")


if __name__ == "__main__":
    main()

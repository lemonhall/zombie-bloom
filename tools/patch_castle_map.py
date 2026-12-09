"""Patch the castle map generator: 120 rooms, sensible save/boss placement."""
from __future__ import annotations

import io

P = r"E:\development\zombie-bloom\tools\build_castle_map.py"

OLD_SPECIAL = '''SAVE_ROOMS = {(7, 4), (13, 8), (3, 9), (14, 11)}
BOSS_ROOMS = {(5, 10), (6, 13)}
ENTRANCE = (5, 8)'''

NEW_SPECIAL = '''SAVE_ROOMS = {
    (13, 8),    # near the entrance
    (2, 7),     # west end of the ground floor
    (5, 4),     # upper halls
    (9, 2),     # clock tower
    (3, 9),     # crypt entry
    (12, 10),   # deep crypt
    (2, 11),    # bone well
    (6, 12),    # abyss door
}
BOSS_ROOMS = {
    (14, 4),    # the long gallery's end
    (2, 5),     # west wing
    (9, 0),     # crown of bells (top of the tower)
    (4, 10),    # flooded cell
    (6, 13),    # throne of ash (final)
}
ENTRANCE = (5, 8)
TARGET_ROOMS = 120'''

OLD_MAIN = '''def main() -> None:
    rooms = []'''

NEW_MAIN = '''def connected(cells: set, start) -> bool:
    if start not in cells:
        return False
    seen = {start}
    stack = [start]
    while stack:
        x, y = stack.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n in cells and n not in seen:
                seen.add(n)
                stack.append(n)
    return len(seen) == len(cells)


def carve(layout, target):
    """Remove rooms until `target` remain, never orphaning part of the castle."""
    rows = [list(r) for r in layout]
    cells = {(x, y) for y, row in enumerate(rows) for x, ch in enumerate(row) if ch != "."}

    def score(c):
        x, y = c
        return (sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                    if (x + dx, y + dy) in cells), y)

    guard = 0
    while len(cells) > target and guard < 4000:
        guard += 1
        cands = [c for c in cells if c != ENTRANCE and c not in SAVE_ROOMS and c not in BOSS_ROOMS]
        cands.sort(key=score)
        changed = False
        for c in cands:
            trial = cells - {c}
            if connected(trial, ENTRANCE):
                cells = trial
                rows[c[1]][c[0]] = "."
                changed = True
                break
        if not changed:
            break
    return ["".join(r) for r in rows]


def main() -> None:
    global LAYOUT
    layout = carve(LAYOUT, TARGET_ROOMS)
    for row in layout:
        print("  ", row)
    LAYOUT = layout
    rooms = []'''

OLD_HEADER = '''    d.text((pad, 8), f"CASTLE — {len(rooms)} rooms", fill=(240, 236, 220))
    legend = "  ".join(f"{ZONE_THEME[z]['label']}" for z in ZONE_THEME)
    d.text((pad + 220, 8), legend, fill=(160, 164, 186))'''

NEW_HEADER = '''    d.text((pad, 8), f"CASTLE  -  {len(rooms)} rooms", fill=(240, 236, 220))
    lx = pad + 220
    for z in ZONE_THEME:
        theme = ZONE_THEME[z]
        d.rectangle([lx, 9, lx + 12, 20], fill=tuple(int(c * 0.55) for c in theme["tint"]),
                    outline=theme["accent"], width=1)
        d.text((lx + 18, 9), theme["label"], fill=(176, 178, 196))
        lx += 40 + 7 * len(theme["label"])'''


def main() -> None:
    text = io.open(P, encoding="utf-8").read()
    for old, new in ((OLD_SPECIAL, NEW_SPECIAL), (OLD_MAIN, NEW_MAIN), (OLD_HEADER, NEW_HEADER)):
        if old not in text:
            raise SystemExit("block not found: " + old[:48])
        text = text.replace(old, new)
    io.open(P, "w", encoding="utf-8", newline="\n").write(text)
    print("patched generator")


main()

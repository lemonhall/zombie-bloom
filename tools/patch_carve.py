"""Carve rule fix: keep the tower intact, hollow the wide floors instead."""
from __future__ import annotations

import io

P = r"E:\development\zombie-bloom\tools\build_castle_map.py"

OLD = '''    def score(c):
        x, y = c
        return (sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                    if (x + dx, y + dy) in cells), y)

    guard = 0
    while len(cells) > target and guard < 4000:
        guard += 1
        cands = [c for c in cells if c != ENTRANCE and c not in SAVE_ROOMS and c not in BOSS_ROOMS]'''

NEW = '''    def score(c):
        x, y = c
        n = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + dx, y + dy) in cells)
        # hollow the ends of the wide floors first; never touch the tower spire
        return (n, -abs(x - 9), -y)

    guard = 0
    while len(cells) > target and guard < 4000:
        guard += 1
        cands = [c for c in cells
                 if c != ENTRANCE and c not in SAVE_ROOMS and c not in BOSS_ROOMS
                 and c[1] >= 5]'''

text = io.open(P, encoding="utf-8").read()
if OLD not in text:
    raise SystemExit("carve block not found")
io.open(P, "w", encoding="utf-8", newline="\n").write(text.replace(OLD, NEW))
print("patched carve")

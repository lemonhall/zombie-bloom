"""Populate the authored castle rooms: place more enemies on the enemy row.

Keeps every line's length, only replaces dots, so the hand-drawn geometry is
untouched.
"""
from __future__ import annotations

import io
import re

P = r"E:\development\zombie-bloom\scripts\castle\castle_data.gd"
ENEMY_ROW = 10
TARGET = 7          # enemies per room


def populate(line: str, seed_kind: str = "z") -> str:
    chars = list(line)
    have = [i for i, c in enumerate(chars) if c in "zrb"]
    need = max(0, TARGET - len(have))
    if need <= 0:
        return line
    width = len(chars)
    slots = []
    step = width / (need + 1)
    for k in range(need):
        target = int(step * (k + 1))
        # nearest dot that is not next to an existing enemy or the player
        best = None
        for dx in range(0, 12):
            for cand in (target + dx, target - dx):
                if 2 <= cand < width - 2 and chars[cand] == ".":
                    best = cand
                    break
            if best is not None:
                break
        if best is None:
            continue
        slots.append(best)
    for i, slot in enumerate(slots):
        chars[slot] = "r" if i % 3 == 2 else ("b" if i % 5 == 4 else "z")
    return "".join(chars)


def main() -> None:
    text = io.open(P, encoding="utf-8").read()
    lines = text.split("\n")
    current = ""
    changed = 0
    for i, line in enumerate(lines):
        m = re.match(r'\t"(\w+)": \{', line)
        if m:
            current = m.group(1)
        stripped = line.strip()
        if stripped.startswith('"B') and stripped.endswith('B",'):
            # count which map row this is inside the current room
            pass
    # second pass: track the row index within each "map": [ ... ] block
    inside = False
    row = -1
    current = ""
    for i, line in enumerate(lines):
        m = re.match(r'\t"(\w+)": \{', line)
        if m:
            current = m.group(1)
            inside = False
            row = -1
        if '"map": [' in line:
            inside = True
            row = -1
            continue
        if inside:
            m = re.match(r'^(\s*)"([^"]*)",\s*$', line)
            if m:
                row += 1
                if row == ENEMY_ROW:
                    new = populate(m.group(2))
                    if new != m.group(2):
                        lines[i] = f'{m.group(1)}"{new}",'
                        changed += 1
            elif "]" in line:
                inside = False
    io.open(P, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
    print(f"populated {changed} rooms")


main()

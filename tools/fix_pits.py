"""No pit in an authored room may be wider than she can jump.

Jump: vy -730, gravity 2150 -> apex 124 px at 0.34 s, airtime ~0.68 s, run speed
190 px/s => ~129 px of travel = 4 tiles. Cap every pit at 3 tiles (96 px) so a
single jump always clears it.
"""
from __future__ import annotations

import io
import re

P = r"E:\development\zombie-bloom\scripts\castle\castle_data.gd"
MAX_PIT = 3
FLOOR_ROWS = (13, 14, 15)


def shrink(line: str) -> str:
    out = list(line)
    i = 0
    while i < len(out):
        if out[i] == ".":
            j = i
            while j < len(out) and out[j] == ".":
                j += 1
            if j - i > MAX_PIT:
                for k in range(i + MAX_PIT, j):
                    out[k] = "#"
            i = j
        else:
            i += 1
    return "".join(out)


def main() -> None:
    lines = io.open(P, encoding="utf-8").read().split("\n")
    inside = False
    row = -1
    changed = 0
    for i, line in enumerate(lines):
        if '"map": [' in line:
            inside = True
            row = -1
            continue
        if inside:
            m = re.match(r'^(\s*)"([^"]*)",\s*$', line)
            if m:
                row += 1
                if row in FLOOR_ROWS:
                    new = shrink(m.group(2))
                    if new != m.group(2):
                        lines[i] = f'{m.group(1)}"{new}",'
                        changed += 1
            elif "]" in line:
                inside = False
    io.open(P, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
    print(f"narrowed pits in {changed} rows")


main()

"""Cosmetic fix: keep the name, theme chip and SAVE/BOSS tag from overlapping."""
from __future__ import annotations

import io

P = r"E:\development\zombie-bloom\tools\build_castle_map.py"

OLD = '''        tc = THEME_COLOR.get(r["theme"], (150, 150, 158))
        d.rectangle([px + 4, py + cell_h - 12, px + 12, py + cell_h - 6], fill=tc)
        d.text((px + 16, py + cell_h - 16), r["theme"], fill=(180, 182, 198))
        if r["kind"] in ("boss", "save", "entrance"):
            tag = {"boss": "BOSS", "save": "SAVE", "entrance": "ENTRANCE"}[r["kind"]]
            d.text((px + 6, py + 32), tag, fill=outline)'''

NEW = '''        tc = THEME_COLOR.get(r["theme"], (150, 150, 158))
        d.rectangle([px + 4, py + cell_h - 15, px + 11, py + cell_h - 9], fill=tc)
        d.text((px + 15, py + cell_h - 18), r["theme"], fill=(172, 174, 190))
        if r["kind"] in ("boss", "save", "entrance"):
            tag = {"boss": "BOSS", "save": "SAVE", "entrance": "ENTRANCE"}[r["kind"]]
            tw = 6 * len(tag) + 6
            d.rectangle([px + cell_w - tw - 8, py + 5, px + cell_w - 6, py + 20],
                        fill=(10, 10, 14), outline=outline, width=1)
            d.text((px + cell_w - tw - 4, py + 7), tag, fill=outline)'''

text = io.open(P, encoding="utf-8").read()
if OLD not in text:
    raise SystemExit("render block not found")
text = text.replace(OLD, NEW)
# names are wider now that the tag sits on the right: allow 17 chars on line 1
text = text.replace("if len(line1) + len(w) + 1 <= 16:", "if len(line1) + len(w) + 1 <= 15:")
text = text.replace("d.text((px + 6, py + 8), line1", "d.text((px + 6, py + 6), line1")
text = text.replace("d.text((px + 6, py + 22), line2", "d.text((px + 6, py + 20), line2")
io.open(P, "w", encoding="utf-8", newline="\n").write(text)
print("patched layout")

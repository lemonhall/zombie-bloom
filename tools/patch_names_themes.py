"""Names first, theme derived from the name (the order that was asked for)."""
from __future__ import annotations

import io

P = r"E:\development\zombie-bloom\tools\build_castle_map.py"

SPECIAL = '''
# ---------------------------------------------------------------- 2b. special rooms
# These rooms are named for what they are, not by pool order: the entrance is
# the foyer, save rooms are chapels/vigils, bosses get their own titles.
SPECIAL_NAMES = {
    (5, 8):  "Grand Foyer",             # entrance
    (13, 8): "Vigil Chapel",            # save, near the entrance
    (2, 7):  "West Shrine",             # save
    (5, 4):  "Chapel of Ash",           # save
    (9, 2):  "Bell Vigil",              # save, tower
    (3, 9):  "Mourner's Rest",          # save, crypt
    (12, 10): "Cold Reliquary",         # save, deep crypt
    (2, 11): "Bone Well Vigil",         # save
    (9, 0):  "The Bell That Never Tolls",   # boss, tower top
    (14, 4): "The Unread Archive",          # boss, east
    (2, 5):  "Warden of the West Wing",     # boss, west
    (4, 10): "The Chained Warden",          # boss, crypt
    (6, 13): "Throne of Ash",               # boss, final
}

# ---------------------------------------------------------------- 3. theme from the name
# The theme is NOT chosen by hand per room: it is derived from the room's name,
# so renaming a room re-themes it. First matching keyword wins.
THEME_KEYWORDS = [
    ("bone", ["bone", "skull", "ossuary", "coffin", "crypt", "tomb", "grave", "mourner"]),
    ("water", ["water", "pool", "cistern", "drain", "flood", "spring", "well", "sluice",
               "drip", "pipe", "moldy", "cold cellar"]),
    ("book", ["library", "shelf", "archive", "scriptorium", "atlas", "reading", "map room",
              "study", "forbidden"]),
    ("brass", ["bell", "clock", "gear", "pendulum", "chime", "windlass", "toll", "vane",
               "crown", "roof"]),
    ("cloth", ["silk", "velvet", "banner", "portrait", "mirror", "ballroom", "dance",
               "music", "organ", "hymn", "choir", "feast", "guest"]),
    ("iron", ["chain", "iron", "cell", "dungeon", "prison", "gate", "barrack", "armory",
              "guard", "drill", "warden", "weapon", "lance", "whetstone"]),
    ("candle", ["candle", "altar", "chapel", "shrine", "reliquary", "vigil", "stained",
                "confessional", "nave", "holy"]),
    ("food", ["kitchen", "pantry", "dining", "wine", "barrel", "cask", "scullery",
              "dumbwaiter", "cold cellar", "silver"]),
    ("garden", ["courtyard", "fountain", "garden", "herb", "green", "kennel", "stable"]),
]

THEME_COLOR = {
    "bone": (196, 196, 178),
    "water": (96, 168, 190),
    "book": (176, 142, 96),
    "brass": (214, 176, 92),
    "cloth": (188, 128, 176),
    "iron": (150, 158, 176),
    "candle": (228, 196, 128),
    "food": (176, 148, 104),
    "garden": (128, 176, 120),
    "stone": (150, 150, 158),
}


def theme_of(name: str) -> str:
    low = name.lower()
    for theme, words in THEME_KEYWORDS:
        for w in words:
            if w in low:
                return theme
    return "stone"

'''


def main() -> None:
    text = io.open(P, encoding="utf-8").read()

    # inject the special/theme block before the generator functions
    anchor = "def connected(cells: set, start) -> bool:"
    if "SPECIAL_NAMES" not in text:
        text = text.replace(anchor, SPECIAL.lstrip("\n") + "\n" + anchor)

    old_assign = '''            pool = NAME_POOLS[zone]
            idx = counters[zone]
            if idx >= len(pool):
                name = f"{ZONE_THEME[zone]['label'].title()} Annex {idx + 1}"
            else:
                name = pool[idx]
            counters[zone] += 1'''
    new_assign = '''            name = SPECIAL_NAMES.get((x, y))
            if name is None:
                pool = NAME_POOLS[zone]
                while counters[zone] < len(pool) and pool[counters[zone]] in used:
                    counters[zone] += 1
                idx = counters[zone]
                if idx >= len(pool):
                    name = f"{ZONE_THEME[zone]['label'].title()} Annex {idx + 1}"
                else:
                    name = pool[idx]
                counters[zone] += 1
            used.add(name)'''
    if old_assign not in text:
        raise SystemExit("assign block not found")
    text = text.replace(old_assign, new_assign)

    text = text.replace('''    rooms = []
    counters = {z: 0 for z in NAME_POOLS}''', '''    used = set(SPECIAL_NAMES.values())
    rooms = []
    counters = {z: 0 for z in NAME_POOLS}''')

    text = text.replace('''            rooms.append({
                "id": f"r{x:02d}{y:02d}",
                "name": name,
                "zone": zone,
                "kind": kind,''', '''            rooms.append({
                "id": f"r{x:02d}{y:02d}",
                "name": name,
                "zone": zone,
                "theme": theme_of(name),
                "kind": kind,''')

    text = text.replace('''        out.append(
            f'\\t{{"id": "{r["id"]}", "name": "{r["name"]}", "zone": "{r["zone"]}", '
            f'"kind": "{r["kind"]}", "grid": Vector2i({r["grid"][0]}, {r["grid"][1]}), '
            f'"links": {{{links}}}}},')''', '''        out.append(
            f'\\t{{"id": "{r["id"]}", "name": "{r["name"]}", "zone": "{r["zone"]}", '
            f'"theme": "{r["theme"]}", "kind": "{r["kind"]}", '
            f'"grid": Vector2i({r["grid"][0]}, {r["grid"][1]}), '
            f'"links": {{{links}}}}},')''')

    # markdown: theme column
    text = text.replace('''    lines = ["# The Castle — 120 rooms", "",
             "| # | name | zone | kind | grid | doors |", "| --- | --- | --- | --- | --- | --- |"]''',
                       '''    lines = ["# The Castle — 120 rooms", "",
             "Theme is derived from the name (see THEME_KEYWORDS in the generator).", "",
             "| # | name | zone | theme | kind | grid | doors |",
             "| --- | --- | --- | --- | --- | --- | --- |"]''')
    text = text.replace('''        lines.append(f"| {i + 1} | {r['name']} | {r['zone']} | {r['kind']} | "
                     f"{r['grid'][0]},{r['grid'][1]} | {doors} |")''', '''        lines.append(f"| {i + 1} | {r['name']} | {r['zone']} | {r['theme']} | {r['kind']} | "
                     f"{r['grid'][0]},{r['grid'][1]} | {doors} |")''')

    # png: theme bar along the bottom of each cell
    text = text.replace('''        if r["kind"] in ("boss", "save", "entrance"):''',
                        '''        tc = THEME_COLOR.get(r["theme"], (150, 150, 158))
        d.rectangle([px + 4, py + cell_h - 12, px + 12, py + cell_h - 6], fill=tc)
        d.text((px + 16, py + cell_h - 16), r["theme"], fill=(180, 182, 198))
        if r["kind"] in ("boss", "save", "entrance"):''')
    text = text.replace('''            d.text((px + 6, py + cell_h - 18), tag, fill=outline)''',
                        '''            d.text((px + 6, py + 32), tag, fill=outline)''')

    io.open(P, "w", encoding="utf-8", newline="\n").write(text)
    print("patched names/theme")


main()

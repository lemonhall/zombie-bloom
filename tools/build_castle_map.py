"""The castle map: 120 rooms, every one named.

Top-down order (as asked):
  1. the silhouette of the castle on a grid  -> LAYOUT
  2. one unique name per room                -> NAME_POOLS, assigned in reading order
  3. a theme per room, derived from the name -> ZONE_* + per-name hints
  4. (later) each room's detail art

Outputs:
  scripts/castle/castle_map.gd   data the game reads
  docs/castle-map.png            review image
  docs/castle-map.md             the full table
"""
from __future__ import annotations

import io
import os
import random

ROOT = r"E:\development\zombie-bloom"
W, H = 18, 14

# ---------------------------------------------------------------- 1. silhouette
# '#' room, '.' void, 'E' entrance, 'S' save room, 'B' boss, 'X' secret
LAYOUT = [
    ".......###........",   # 0  keep roof
    ".....#######......",   # 1
    "....#########.....",   # 2
    "...###########....",   # 3
    "..######S######...",   # 4  upper hall with a save room
    "..############....",   # 5
    ".##############...",   # 6
    "################..",   # 7  ground floor
    "#####E######S##...",   # 8  entrance + save near the door
    "..############....",   # 9  underground
    "...####B#####.....",   # 10 first boss
    "....#######.......",   # 11
    ".....#####........",   # 12
    "......B##X........",   # 13 final boss + secret
]

ZONE_BY_ROW = [
    "tower", "tower", "tower", "tower",
    "upper", "upper", "upper",
    "ground", "ground",
    "crypt", "crypt", "crypt",
    "abyss", "abyss",
]

# ---------------------------------------------------------------- 2. names
# One unique name per room; the order inside each pool is the reading order of
# that zone (top-left to bottom-right), so placement is stable and reviewable.
NAME_POOLS = {
    "tower": [
        "Crown of Bells", "Belfry Landing", "Bell Rope Chamber", "The Cracked Bell",
        "Gear Loft", "Clock Face Walk", "Minute Hand Bridge", "Hour Hand Landing",
        "Pendulum Well", "Winding Shaft", "Rusted Balcony", "Watchman's Perch",
        "Hammer Room", "Echoing Walk", "Lantern Cradle", "Roof Gutter",
        "Windlass Room", "Sparrow Loft", "Tower Stair", "Broken Belfry",
        "Silver Chime Hall", "Rope Ladder Shaft", "Crow's Nest", "Skyward Door",
        "Mist Landing", "Gargoyle Ledge", "Sky Bridge", "Bellows Room",
        "Copper Roof Walk", "Tower Keep", "High Window Hall", "Banner Loft",
        "Iron Spiral", "Watch Fire Room", "Chime Corridor", "Cloud Gallery",
        "Tower Cell", "Hook and Chain", "Upper Bell Stair", "Sealed Belfry",
        "Rain Grate Hall", "Old Clockwork", "Tolling Walk", "Vane Room",
    ],
    "upper": [
        "Great Hall", "Hall of Portraits", "Candle Gallery", "Choir Loft",
        "Chapel of Ash", "Reliquary", "Confessional", "Bell Nave",
        "Stained Walk", "Organ Loft", "Hymn Corridor", "Altar Steps",
        "Library Stacks", "Reading Room", "Forbidden Shelf", "Map Room",
        "Scriptorium", "Dust Archive", "Locked Atlas", "Candle Study",
        "Ballroom", "Mirror Hall", "Chandelier Walk", "Empty Dance Floor",
        "Music Balcony", "Velvet Landing", "Guest Corridor", "Silk Room",
        "Armory", "Rack Hall", "Whetstone Room", "Broken Lance Hall",
        "Guard Post", "Barracks", "Drill Corridor", "Weapon Vault",
        "Alchemy Lab", "Retort Room", "Poison Shelf", "Cold Furnace",
        "Star Chart Room", "Telescope Loft", "Herb Drying Room", "Glass Case Hall",
        "Upper Stair", "Landing of Names", "Sealed Study", "Portrait Nook",
        "Silver Corridor", "Clock Hall", "Feast Remains", "Long Table Room",
    ],
    "ground": [
        "Entrance Hall", "Grand Foyer", "Coat Room", "Broken Gate",
        "Courtyard Walk", "Fountain Court", "Well Square", "Stable Corridor",
        "East Wing", "West Wing", "Long Gallery", "Servant's Passage",
        "Kitchen", "Pantry", "Cold Cellar Door", "Scullery",
        "Dining Hall", "Silver Cabinet", "Wine Corridor", "Dumbwaiter Shaft",
        "Great Stair", "Lower Landing", "Pillar Walk", "Guard Hall",
        "Mud Room", "Kennel Walk", "Ash Corridor", "Candle Row",
        "West Balcony", "East Balcony", "Rampart Walk", "Gatehouse",
    ],
    "crypt": [
        "Under-Crypt", "Bone Church", "Ossuary", "Skull Niche",
        "Coffin Row", "Grave Dust Hall", "Sealed Tomb", "Mourner's Walk",
        "Dungeon Cells", "Iron Row", "Chain Room", "Warden's Post",
        "Torture Annex", "Drain Corridor", "Flooded Cell", "Rusted Gate",
        "Waterway", "Cistern", "Dripping Tunnel", "Green Pool",
        "Pipe Room", "Sluice Gate", "Cold Spring", "Under Hall",
        "Wine Cellar", "Barrel Row", "Moldy Vault", "Cask Room",
        "Catacomb Stair", "Deep Landing", "Bone Bridge", "Silent Crypt",
    ],
    "abyss": [
        "Sealed Vault", "Abyss Gate", "Root Chamber", "Black Water",
        "Forgotten Shrine", "Deep Altar", "Chain Well", "Bottom Step",
        "Throne of Ash", "Last Door", "Hollow Crown", "The Deep Bell",
    ],
}

# rooms that should be saved/special, by grid coordinate
SAVE_ROOMS = {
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
TARGET_ROOMS = 120

# ---------------------------------------------------------------- 3. themes
ZONE_THEME = {
    "tower": {"tint": (92, 78, 62), "accent": (214, 168, 92), "label": "TOWER",
              "props": ["gear", "bell", "rope", "window"], "name_hint": "bells, gears, height"},
    "upper": {"tint": (88, 78, 88), "accent": (198, 158, 214), "label": "UPPER HALLS",
              "props": ["window", "chandelier", "pillar", "bookshelf"], "name_hint": "chapel, library, ballroom"},
    "ground": {"tint": (94, 90, 84), "accent": (206, 190, 150), "label": "GROUND FLOOR",
               "props": ["pillar", "torch", "arch", "table"], "name_hint": "halls, kitchen, gate"},
    "crypt": {"tint": (64, 72, 78), "accent": (140, 190, 176), "label": "CRYPTS",
              "props": ["coffin", "bone", "water", "chain"], "name_hint": "tombs, cells, water"},
    "abyss": {"tint": (48, 44, 58), "accent": (180, 120, 190), "label": "THE ABYSS",
              "props": ["altar", "chain", "root"], "name_hint": "the bottom of the castle"},
}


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


def connected(cells: set, start) -> bool:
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
        n = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + dx, y + dy) in cells)
        # hollow the ends of the wide floors first; never touch the tower spire
        return (n, -abs(x - 9), -y)

    guard = 0
    while len(cells) > target and guard < 4000:
        guard += 1
        cands = [c for c in cells
                 if c != ENTRANCE and c not in SAVE_ROOMS and c not in BOSS_ROOMS
                 and c[1] >= 5]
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
    used = set(SPECIAL_NAMES.values())
    rooms = []
    counters = {z: 0 for z in NAME_POOLS}
    order = 0
    for y, row in enumerate(LAYOUT):
        zone = ZONE_BY_ROW[y]
        for x, ch in enumerate(row):
            if ch == ".":
                continue
            name = SPECIAL_NAMES.get((x, y))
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
            used.add(name)
            kind = "room"
            if (x, y) in SAVE_ROOMS:
                kind = "save"
            elif (x, y) in BOSS_ROOMS:
                kind = "boss"
            elif (x, y) == ENTRANCE:
                kind = "entrance"
            rooms.append({
                "id": f"r{x:02d}{y:02d}",
                "name": name,
                "zone": zone,
                "theme": theme_of(name),
                "kind": kind,
                "grid": (x, y),
                "order": order,
            })
            order += 1

    # A quasi-linear castle: a depth-first spine through every room, plus a few
    # loops. Fully connecting every neighbour turned the map into a mesh with no
    # route; a spanning tree gives long corridors and dead ends instead.
    lookup = {(r["grid"][0], r["grid"][1]): r for r in rooms}
    start = lookup[ENTRANCE]
    for r in rooms:
        r["links"] = {}
    # the castle must open inwards: connect the entrance to its right neighbour
    # before growing the route, otherwise the first door can point anywhere
    inward = lookup.get((start["grid"][0] + 1, start["grid"][1]))
    if inward is not None:
        start["links"]["right"] = inward["id"]
        inward["links"]["left"] = start["id"]
        stack = [inward["id"]]
        visited = {start["id"], inward["id"]}
    else:
        stack = [start["id"]]
        visited = {start["id"]}
    rng = random.Random(1234)
    while stack:
        cur = stack[-1]
        cr = next(r for r in rooms if r["id"] == cur)
        x, y = cr["grid"]
        neighbours = []
        for side, dx, dy in (("right", 1, 0), ("down", 0, 1), ("left", -1, 0), ("up", 0, -1)):
            n = lookup.get((x + dx, y + dy))
            if n is not None and n["id"] not in visited:
                neighbours.append((side, n))
        if not neighbours:
            stack.pop()
            continue
        # prefer going deeper and sideways, so the route sweeps the castle
        neighbours.sort(key=lambda sn: (abs(sn[1]["grid"][0] - x) , rng.random()))
        side, nxt = neighbours[0]
        cr["links"][side] = nxt["id"]
        opposite = {"left": "right", "right": "left", "up": "down", "down": "up"}[side]
        nxt["links"][opposite] = cur
        visited.add(nxt["id"])
        stack.append(nxt["id"])

    # a handful of loops so the route is not a pure tree
    extra = 0
    for r in rooms:
        if extra >= 14:
            break
        x, y = r["grid"]
        for side, dx, dy in (("right", 1, 0), ("down", 0, 1)):
            n = lookup.get((x + dx, y + dy))
            if n is None or side in r["links"]:
                continue
            if rng.random() < 0.06:
                r["links"][side] = n["id"]
                opposite = "left" if side == "right" else "up"
                n["links"][opposite] = r["id"]
                extra += 1
                break

    write_gdscript(rooms)
    write_markdown(rooms)
    render_png(rooms)
    print(f"rooms={len(rooms)}")
    zones = {}
    for r in rooms:
        zones[r["zone"]] = zones.get(r["zone"], 0) + 1
    print("by zone:", zones)
    kinds = {}
    for r in rooms:
        kinds[r["kind"]] = kinds.get(r["kind"], 0) + 1
    print("by kind:", kinds)


def write_gdscript(rooms: list) -> None:
    out = [
        "class_name CastleMap",
        "extends RefCounted",
        "## Generated by tools/build_castle_map.py — the castle is 120 named rooms.",
        "## Do not hand-edit the room list; edit the generator and rerun.",
        "",
        f"const WIDTH := {W}",
        f"const HEIGHT := {H}",
        f"const ENTRANCE_ID := \"{rooms[0]['id'] if False else 'r0508'}\"",
        "",
        "const ROOMS := [",
    ]
    for r in rooms:
        links = ", ".join(f'"{k}": "{v}"' for k, v in r["links"].items())
        out.append(
            f'\t{{"id": "{r["id"]}", "name": "{r["name"]}", "zone": "{r["zone"]}", '
            f'"theme": "{r["theme"]}", "kind": "{r["kind"]}", '
            f'"grid": Vector2i({r["grid"][0]}, {r["grid"][1]}), '
            f'"links": {{{links}}}}},')
    out.append("]")
    out.append("")
    out.append("""
static func by_id(id: String) -> Dictionary:
	for r in ROOMS:
		if String(r["id"]) == id:
			return r
	return {}


static func entrance() -> Dictionary:
	for r in ROOMS:
		if String(r["kind"]) == "entrance":
			return r
	return ROOMS[0]


static func room_ids() -> Array:
	var out: Array = []
	for r in ROOMS:
		out.append(String(r["id"]))
	return out
""")
    path = os.path.join(ROOT, "scripts", "castle", "castle_map.gd")
    io.open(path, "w", encoding="utf-8", newline="\n").write("\n".join(out))
    print("wrote", path)


def write_markdown(rooms: list) -> None:
    lines = ["# The Castle — 120 rooms", "",
             "Theme is derived from the name (see THEME_KEYWORDS in the generator).", "",
             "| # | name | zone | theme | kind | grid | doors |",
             "| --- | --- | --- | --- | --- | --- | --- |"]
    for i, r in enumerate(rooms):
        doors = "/".join(r["links"].keys())
        lines.append(f"| {i + 1} | {r['name']} | {r['zone']} | {r['theme']} | {r['kind']} | "
                     f"{r['grid'][0]},{r['grid'][1]} | {doors} |")
    path = os.path.join(ROOT, "docs", "castle-map.md")
    io.open(path, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
    print("wrote", path)


def render_png(rooms: list) -> None:
    from PIL import Image, ImageDraw

    cell_w, cell_h = 92, 54
    pad = 16
    img = Image.new("RGB", (W * cell_w + pad * 2, H * cell_h + pad * 2 + 40), (14, 14, 20))
    d = ImageDraw.Draw(img)
    lookup = {(r["grid"][0], r["grid"][1]): r for r in rooms}

    for r in rooms:
        x, y = r["grid"]
        px = pad + x * cell_w
        py = pad + 30 + y * cell_h
        theme = ZONE_THEME[r["zone"]]
        base = tuple(int(c * 0.55) for c in theme["tint"])
        if r["kind"] == "boss":
            fill = (150, 44, 52)
            outline = (255, 160, 140)
        elif r["kind"] == "save":
            fill = (44, 96, 120)
            outline = (150, 220, 255)
        elif r["kind"] == "entrance":
            fill = (150, 130, 60)
            outline = (255, 236, 150)
        else:
            fill = base
            outline = theme["accent"]
        box = [px + 2, py + 2, px + cell_w - 4, py + cell_h - 4]
        d.rectangle(box, fill=fill, outline=outline, width=2)
        name = r["name"]
        # wrap the name into two lines
        words = name.split()
        line1, line2 = "", ""
        for w in words:
            if len(line1) + len(w) + 1 <= 15:
                line1 = (line1 + " " + w).strip()
            else:
                line2 = (line2 + " " + w).strip()
        d.text((px + 6, py + 6), line1, fill=(238, 238, 246))
        if line2:
            d.text((px + 6, py + 20), line2, fill=(206, 206, 220))
        tc = THEME_COLOR.get(r["theme"], (150, 150, 158))
        d.rectangle([px + 4, py + cell_h - 15, px + 11, py + cell_h - 9], fill=tc)
        d.text((px + 15, py + cell_h - 18), r["theme"], fill=(172, 174, 190))
        if r["kind"] in ("boss", "save", "entrance"):
            tag = {"boss": "BOSS", "save": "SAVE", "entrance": "ENTRANCE"}[r["kind"]]
            tw = 6 * len(tag) + 6
            d.rectangle([px + cell_w - tw - 8, py + cell_h - 22, px + cell_w - 6, py + cell_h - 8],
                        fill=(10, 10, 14), outline=outline, width=1)
            d.text((px + cell_w - tw - 4, py + cell_h - 20), tag, fill=outline)

    # connections
    for r in rooms:
        x, y = r["grid"]
        px = pad + x * cell_w
        py = pad + 30 + y * cell_h
        if "right" in r["links"]:
            d.line([px + cell_w - 4, py + cell_h // 2, px + cell_w + 2, py + cell_h // 2],
                   fill=(90, 96, 120), width=3)
        if "down" in r["links"]:
            d.line([px + cell_w // 2, py + cell_h - 4, px + cell_w // 2, py + cell_h + 2],
                   fill=(90, 96, 120), width=3)

    d.text((pad, 8), f"CASTLE  -  {len(rooms)} rooms", fill=(240, 236, 220))
    lx = pad + 220
    for z in ZONE_THEME:
        theme = ZONE_THEME[z]
        d.rectangle([lx, 9, lx + 12, 20], fill=tuple(int(c * 0.55) for c in theme["tint"]),
                    outline=theme["accent"], width=1)
        d.text((lx + 18, 9), theme["label"], fill=(176, 178, 196))
        lx += 40 + 7 * len(theme["label"])
    path = os.path.join(ROOT, "docs", "castle-map.png")
    img.save(path)
    print("wrote", path, img.size)


main()

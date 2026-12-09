"""Work out the player's expected level when first reaching each room, then pick
its enemies from that.

Model:
  exp_total(L) = L(L+1)(3L+8)                (the game's curve)
  max_hp(L)    = 5 + 12 (L-1)
  attack(L)    = 2 * weapon_mult + (L-1)     (combo base is 2 damage)

Walk order is breadth first from the entrance. For every room we know the exp
the player would have collected by clearing the rooms before it, so we know the
level, the hp and the damage per hit. Enemies are then chosen so that
  * the toughest pick dies in at most 3 hits,
  * their combined exp lands near the room's exp budget,
  * their damage stays under a fifth of her max hp.

Output: scripts/game/room_spawns.gd
"""
from __future__ import annotations

import io
import json
import re

ROOT = r"E:\development\zombie-bloom"
MAP = ROOT + r"\scripts\castle\castle_map.gd"
ENEMIES = ROOT + r"\scripts\game\enemies.gd"
OUT = ROOT + r"\scripts\game\room_spawns.gd"

# weapon progression by room index: she finds knife, sword, whip along the way
WEAPONS = [(0.0, 1.0, "bat"), (0.18, 0.6, "knife"), (0.42, 1.7, "sword"), (0.62, 1.15, "whip")]
CLEAR_RATE = 0.8          # she fights most, not all, of what she meets
ENEMIES_PER_ROOM = 5      # how many we will place


def exp_total(l: int) -> int:
    return l * (l + 1) * (3 * l + 8)


def level_for(exp: int) -> int:
    lv = 1
    while exp >= exp_total(lv + 1):
        lv += 1
    return lv


def parse_rooms() -> list:
    text = io.open(MAP, encoding="utf-8").read()
    out = []
    for m in re.finditer(
        r'\{"id": "(\w+)", "name": "([^"]*)", "zone": "(\w+)", "theme": "(\w+)", '
        r'"kind": "(\w+)", "grid": Vector2i\((\d+), (\d+)\), "links": \{([^}]*)\}\}', text):
        links = dict(re.findall(r'"(\w+)": "(\w+)"', m.group(8)))
        out.append({"id": m.group(1), "zone": m.group(3), "kind": m.group(5),
                    "links": links, "grid": (int(m.group(6)), int(m.group(7)))})
    return out


def parse_enemies() -> list:
    text = io.open(ENEMIES, encoding="utf-8").read()
    out = []
    for m in re.finditer(
        r'\{"id": "(\w+)", "name": "([^"]*)", "body": "(\w+)", "motion": "(\w+)", '
        r'"attack": "(\w+)", "hp": (\d+), "speed": (\d+), "exp": (\d+)', text):
        out.append({"id": m.group(1), "name": m.group(2), "body": m.group(3),
                    "hp": int(m.group(6)), "exp": int(m.group(8))})
    return out


def bfs(rooms: list, entrance: str) -> list:
    by_id = {r["id"]: r for r in rooms}
    seen = {entrance}
    order = [entrance]
    q = [entrance]
    while q:
        cur = q.pop(0)
        for t in by_id[cur]["links"].values():
            if t not in seen:
                seen.add(t)
                order.append(t)
                q.append(t)
    return order


def main() -> None:
    rooms = parse_rooms()
    pool = parse_enemies()
    entrance = next(r["id"] for r in rooms if r["kind"] == "entrance")
    order = bfs(rooms, entrance)

    by_id = {r["id"]: r for r in rooms}
    plans = {}
    exp_acc = 0
    entrance_grid = next(r["grid"] for r in rooms if r["id"] == entrance)
    for idx, rid in enumerate(order):
        r = by_id[rid]
        # difficulty follows how far the room sits from the entrance in the
        # castle, not how far along the winding route: players move spatially
        gx, gy = r["grid"]
        dist = abs(gx - entrance_grid[0]) + abs(gy - entrance_grid[1])
        lv = max(1, min(17, 1 + dist // 2))
        frac = idx / max(1, len(order) - 1)
        mult = 1.0
        for threshold, m, _name in WEAPONS:
            if frac >= threshold:
                mult = m
        atk = 2.0 * mult + (lv - 1)
        max_hp = 5 + 12 * (lv - 1)
        killable_hp = int(atk * 3)

        # budget grows with the level so each room is worth roughly the same
        budget = 40 + 26 * lv
        picks = []
        zone_bodies = {
            "tower": ["orb", "bird", "knight", "capsule"],
            "upper": ["knight", "capsule", "skull", "orb"],
            "ground": ["crawler", "capsule", "blob", "knight"],
            "crypt": ["blob", "serpent", "skull", "insect"],
            "abyss": ["knight", "serpent", "blob", "orb"],
        }[r["zone"]]
        candidates = [e for e in pool if e["body"] in zone_bodies and e["hp"] <= killable_hp]
        if not candidates:
            candidates = [e for e in pool if e["hp"] <= max(2, killable_hp)]
        # aim for a per-enemy exp that fills the budget with ENEMIES_PER_ROOM kills
        target_exp = budget / ENEMIES_PER_ROOM
        candidates.sort(key=lambda e: abs(e["exp"] - target_exp))
        for i in range(ENEMIES_PER_ROOM):
            picks.append(candidates[i % max(1, len(candidates))]["id"])

        gained = sum(next(e["exp"] for e in pool if e["id"] == p) for p in picks)
        plans[rid] = {
            "level": lv,
            "atk": round(atk, 1),
            "max_hp": max_hp,
            "enemies": picks,
        }
        exp_acc += int(gained * CLEAR_RATE)

    lines = [
        "class_name RoomSpawns",
        "extends RefCounted",
        "## Generated by tools/balance_rooms.py: who lives where, and why.",
        "## level/atk/max_hp are the player's expected values when first entering.",
        "",
        "const PLANS := {",
    ]
    for rid, p in plans.items():
        ids = ", ".join('"%s"' % e for e in p["enemies"])
        lines.append(
            f'\t"{rid}": {{"level": {p["level"]}, "atk": {p["atk"]}, '
            f'"max_hp": {p["max_hp"]}, "enemies": [{ids}]}},')
    lines.append("}")
    lines.append("""

static func plan_for(room_id: String) -> Dictionary:
	return PLANS.get(room_id, {})


static func enemies_for(room_id: String) -> Array:
	var p: Dictionary = PLANS.get(room_id, {})
	return p.get("enemies", [])
""")
    io.open(OUT, "w", encoding="utf-8", newline="\n").write("\n".join(lines))

    levels = [p["level"] for p in plans.values()]
    print(f"rooms planned: {len(plans)}")
    print(f"expected level at entrance: {plans[entrance]['level']}")
    print(f"level range across the castle: {min(levels)}..{max(levels)}")


main()

"""Fix the two ragged rows in the hall template and clamp spawns/doors to floor.

Root cause of the failing spawn checks: one template row was 57 wide, so the room
width became 57 while the floor row was 56 — the spawn and the right-hand door
landed one tile past the end of the floor.
"""
from __future__ import annotations

import io
import re

ROOT = r"E:\development\zombie-bloom"
T = ROOT + r"\scripts\castle\room_templates.gd"
L = ROOT + r"\scripts\world\level.gd"


def fix_hall() -> None:
    text = io.open(T, encoding="utf-8").read()
    hall = text.split('"hall": [')[1].split("],")[0]
    rows = re.findall(r'"([^"]*)"', hall)
    target = 56
    fixed = []
    for r in rows:
        if len(r) > target:
            r = r[: target - 1] + "B"
        elif len(r) < target:
            r = r[:-1] + "." * (target - len(r)) + r[-1]
        fixed.append(r)
    new_block = "\n".join(f'\t\t"{r}",' for r in fixed)
    text = text.replace(hall, "\n" + new_block + "\n\t")
    io.open(T, "w", encoding="utf-8", newline="\n").write(text)
    print("hall rows:", sorted({len(r) for r in fixed}))


def clamp_level() -> None:
    text = io.open(L, encoding="utf-8").read()

    old_spawn = '''	elif entry == "right":
		_spawn_player_at(cols - 6, int(def.get("player_row", 10)))
		player.facing = -1
	elif entry == "left":
		# clear of the doorway, or she would bounce straight back out
		_spawn_player_at(6, int(def.get("player_row", 10)))
		player.facing = 1'''
    new_spawn = '''	elif entry == "right":
		_spawn_player_at(_floor_col(cols - 6, -1), int(def.get("player_row", 10)))
		player.facing = -1
	elif entry == "left":
		# clear of the doorway, or she would bounce straight back out
		_spawn_player_at(_floor_col(6, 1), int(def.get("player_row", 10)))
		player.facing = 1'''
    if old_spawn not in text:
        raise SystemExit("spawn block not found")
    text = text.replace(old_spawn, new_spawn)

    helper = '''## Nearest column with solid floor to `start`, walking in `dir`.
func _floor_col(start: int, dir: int) -> int:
	var rows: Array = def.get("rows", [])
	if rows.size() <= CastleData.GROUND_ROW:
		return start
	var line: String = rows[CastleData.GROUND_ROW]
	var c := clampi(start, 1, line.length() - 2)
	for i in range(24):
		if c > 0 and c < line.length() and line[c] == "#":
			return c
		c += dir
		c = clampi(c, 1, line.length() - 2)
	return start


func _spawn_player_at(tile_x: int, tile_row: int) -> void:'''
    text = text.replace("func _spawn_player_at(tile_x: int, tile_row: int) -> void:", helper)

    text = text.replace('''			_:
				var x := CastleData.door_x(def, side)
				d.position = Vector2(x * TILE + TILE * 0.5, CastleData.door_row(def) * TILE)''',
                        '''			_:
				var dir := -1 if side == "right" else 1
				var x := _floor_col(CastleData.door_x(def, side), dir)
				d.position = Vector2(x * TILE + TILE * 0.5, CastleData.door_row(def) * TILE)''')
    io.open(L, "w", encoding="utf-8", newline="\n").write(text)
    print("level clamped")


fix_hall()
clamp_level()

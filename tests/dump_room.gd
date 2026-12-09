extends SceneTree
## Dump a room's floor row against the spawn/door columns, to catch spawns that
## stand over a pit.

func _init() -> void:
	for id in ["stair", "vault", "hall"]:
		var d: Dictionary = CastleData.room_def(id, "right")
		var rows: Array = d["rows"]
		var floor_row: String = rows[CastleData.GROUND_ROW]
		var w := floor_row.length()
		print(id, " width=", w, " spawn_right_x=", w - 6, " spawn_left_x=", 6)
		print("  floor: ", floor_row)
		print("  at spawn_right: ", floor_row[w - 6] if w - 6 < w else "?")
		print("  at spawn_left:  ", floor_row[6] if 6 < w else "?")
	quit()

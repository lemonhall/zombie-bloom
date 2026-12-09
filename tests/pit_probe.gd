extends SceneTree
func _init():
	var bad := 0
	var samples := []
	for id in CastleMap.room_ids():
		var d := RoomTemplates.build(CastleMap.by_id(id), "start")
		var rows: Array = d["rows"]
		var fr := int(d["floor_row"])
		var line: String = rows[fr]
		var floor2: String = rows[mini(fr + 2, rows.size() - 1)]
		var w := line.length()
		for x in range(1, w - 1):
			if line[x] == "#":
				continue
			# a hole must have a floor two rows down
			if x < floor2.length() and floor2[x] != "#":
				bad += 1
				if samples.size() < 6:
					samples.append("room %s col %d has no pit floor" % [id, x])
				break
	print("columns that still fall out of the world: ", bad)
	for s in samples:
		print("  ", s)
	quit()
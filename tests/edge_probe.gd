extends SceneTree
func _init():
	var holes := 0
	var samples := []
	for id in CastleMap.room_ids():
		var d := RoomTemplates.build(CastleMap.by_id(id), "start")
		var rows: Array = d["rows"]
		var fr := int(d["floor_row"])
		var line: String = rows[fr]
		var w := line.length()
		# the walkable strip is columns 1..w-2 (0 and w-1 are walls)
		var bad := []
		for x in range(1, w - 1):
			if line[x] != "#":
				bad.append(x)
		# is there a hole in the last 6 walkable columns?
		var tail := bad.filter(func(x): return x > w - 8)
		if tail.size() > 0:
			holes += 1
			if samples.size() < 8:
				samples.append("%s w=%d holes=%s  |%s" % [id, w, str(tail), line.substr(max(0, w - 14))])
	print("rooms with a hole in the last 6 columns: ", holes, " / 120")
	for s in samples:
		print("  ", s)
	quit()
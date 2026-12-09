extends SceneTree
func _init():
	var d := RoomTemplates.build(CastleMap.by_id("r0700"), "start")
	var rows: Array = d["rows"]
	var fr := int(d["floor_row"])
	print("floor_row=", fr, " rows=", rows.size())
	for y in range(fr - 1, mini(fr + 4, rows.size())):
		var line: String = rows[y]
		print("  row ", y, ": ", line.substr(30, 24))
	quit()
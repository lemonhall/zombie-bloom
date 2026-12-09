extends SceneTree
## Dump a room's left edge and floor line, to see why she cannot walk left.

func _init() -> void:
	var id := "r0608"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--room="):
			id = a.split("=")[1]
	var meta := CastleMap.by_id(id)
	var d := RoomTemplates.build(meta, "right")
	print("room ", id, " links=", meta["links"], " floor_row=", d["floor_row"], " rows=", (d["rows"] as Array).size())
	var rows: Array = d["rows"]
	for y in range(rows.size()):
		print("%2d |%s" % [y, String(rows[y]).substr(0, 34)])
	print("doors=", d["doors"])
	quit()

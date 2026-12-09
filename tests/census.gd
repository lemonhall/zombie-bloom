extends SceneTree
func _init():
	var t := 0
	var c := 0
	var o := 0
	for id in CastleMap.room_ids():
		var d := RoomTemplates.build(CastleMap.by_id(id), "start")
		for s in d["spawns"]:
			if String(s["kind"]) == "bone": t += 1
			if String(s["kind"]) == "charger": c += 1
		for yy in d["rows"]:
			if String(yy).contains("o"): o += 1
	print("throwers=", t, " chargers=", c, " rock-trap-rows=", o)
	quit()
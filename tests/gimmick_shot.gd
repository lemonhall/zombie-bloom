extends Node
## Screenshot the first authored room that contains a given gimmick marker.
## godot --path . res://tests/gimmick_shot.tscn -- --marker=m

var castle: Node


func _ready() -> void:
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	Game.reset()
	await get_tree().physics_frame

	var want := "m"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--marker="):
			want = a.split("=")[1]

	var found := ""
	for id in CastleMap.room_ids():
		var d := RoomTemplates.build(CastleMap.by_id(id), "start")
		var rows: Array = d["rows"]
		var hit := false
		for line: String in rows:
			if line.contains(want):
				hit = true
				break
		if hit:
			found = id
			break
	print("room with ", want, ": ", found)
	if found == "":
		get_tree().quit()
		return

	castle._enter(found, "start")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var room: Node2D = castle.current
	# stand just left of the marker so the screenshot shows both
	var rows: Array = room.def["rows"]
	var mx := 0
	var my := 0
	for y in range(rows.size()):
		var x: int = String(rows[y]).find(want)
		if x >= 0:
			mx = x
			my = y
			break
	var p: Player = room.player
	p.global_position = Vector2((mx - 7) * 32, 12 * 32)
	if room.camera:
		room.camera.global_position = Vector2((mx - 2) * 32, 9 * 32)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/gimmick_%s.png" % want)
	get_tree().quit()

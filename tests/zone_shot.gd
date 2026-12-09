extends Node
## Screenshot one room per castle floor, to compare their structure.
## godot --path . res://tests/zone_shot.tscn -- --zone=tower

var castle: Node


func _ready() -> void:
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	Game.reset()
	await get_tree().physics_frame

	var want := "tower"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--zone="):
			want = a.split("=")[1]

	var found := ""
	for id in CastleMap.room_ids():
		var meta := CastleMap.by_id(id)
		if String(meta["zone"]) == want and String(meta["kind"]) == "room":
			found = id
			break
	print("zone ", want, " room: ", found)
	if found == "":
		get_tree().quit()
		return

	castle._enter(found, "start")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var room: Node2D = castle.current
	var p: Player = room.player
	var floor_row := int(room.def.get("floor_row", 13))
	p.global_position = Vector2(int(room.cols * 32 * 0.4), (floor_row - 2) * 32)
	if room.camera:
		room.camera.global_position = Vector2(int(room.cols * 32 * 0.4), (floor_row - 8) * 32)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/zone_%s.png" % want)
	get_tree().quit()

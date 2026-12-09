extends Node
## Screenshot rooms that show a set piece: one per landmark kind.
## godot --path . res://tests/setpiece_shot.tscn -- --kind=organ

var castle: Node


func _ready() -> void:
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	Game.reset()
	await get_tree().physics_frame

	var want := "organ"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kind="):
			want = a.split("=")[1]

	var found := ""
	for id in CastleMap.room_ids():
		var d := RoomTemplates.build(CastleMap.by_id(id), "start")
		if String(d.get("setpiece", "")) == want:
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
	var p: Player = room.player
	# stand in front of the landmark
	p.global_position = Vector2(int(room.cols * 32 * 0.42) - 30, 11 * 32)
	if room.camera:
		room.camera.global_position = Vector2(int(room.cols * 32 * 0.42), 8 * 32)
	await get_tree().create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/setpiece_%s.png" % want)
	get_tree().quit()

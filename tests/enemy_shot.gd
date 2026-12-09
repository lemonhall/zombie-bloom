extends Node
var castle: Node
func _ready():
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	Game.reset()
	await get_tree().physics_frame
	var found := ""
	for id in CastleMap.room_ids():
		var d := RoomTemplates.build(CastleMap.by_id(id), "start")
		var has_k := false
		for s in d["spawns"]:
			if String(s["kind"]) == "charger": has_k = true
		if has_k:
			found = id
			break
	print("charger room: ", found)
	if found == "": get_tree().quit(); return
	castle._enter(found, "start")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var room: Node2D = castle.current
	for c in room.get_children():
		if c.is_in_group("chargers"):
			var p: Player = room.player
			p.global_position = c.global_position + Vector2(-120, -40)
			if room.camera: room.camera.global_position = c.global_position + Vector2(-40, -60)
			break
	await get_tree().create_timer(1.1).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/enemy_charger.png")
	get_tree().quit()
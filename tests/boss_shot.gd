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
		if String(CastleMap.by_id(id)["kind"]) == "boss":
			found = id
			break
	print("boss room: ", found)
	if found == "": get_tree().quit(); return
	castle._enter(found, "start")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var room: Node2D = castle.current
	for c in room.get_children():
		if c.is_in_group("bosses"):
			var p: Player = room.player
			p.global_position = c.global_position + Vector2(-170, -60)
			if room.camera: room.camera.global_position = c.global_position + Vector2(-70, -70)
			break
'	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null:
		var bar := hud.get_node_or_null("Root/BossBar")
		print("boss bar visible=", bar.visible if bar else "nil", " size=", bar.size if bar else "nil")
	await get_tree().create_timer(1.4).timeout'
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/boss.png")
	get_tree().quit()
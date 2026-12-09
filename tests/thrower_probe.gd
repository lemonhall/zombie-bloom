extends Node
## Does the bone thrower actually throw, and does the bone hurt?
## godot --headless --path . res://tests/thrower_probe.tscn

var castle: Node


func _ready() -> void:
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	Game.reset()
	await get_tree().physics_frame

	var found := ""
	for id in CastleMap.room_ids():
		var d := RoomTemplates.build(CastleMap.by_id(id), "start")
		for s: Dictionary in d["spawns"]:
			if String(s["kind"]) == "bone":
				found = id
				break
		if found != "":
			break
	print("room: ", found)
	castle._enter(found, "start")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var room: Node2D = castle.current

	var thrower: Node2D = null
	for c in room.get_children():
		if c.is_in_group("bone_throwers"):
			thrower = c
			break
	print("thrower: ", thrower != null)
	if thrower == null:
		get_tree().quit(1)
		return

	var p: Player = room.player
	p.global_position = thrower.global_position + Vector2(-140, 0)
	p.velocity = Vector2.ZERO
	Game.hp = Game.max_hp
	await get_tree().physics_frame
	print("player in group: ", p.is_in_group("player"))
	print("thrower sees player: ", get_tree().get_first_node_in_group("player") != null)

	var hp_before: int = Game.hp
	var bones_seen := 0
	for i in range(240):
		await get_tree().physics_frame
		var n := 0
		for c in thrower.get_children():
			if c is Area2D:
				n += 1
		bones_seen = maxi(bones_seen, n)
		if Game.hp < hp_before:
			break
	print("bones alive (max): ", bones_seen, "  hp: ", hp_before, " -> ", Game.hp)
	print("thrower cool: ", thrower.get("_cool"))
	if room.camera:
		room.camera.global_position = thrower.global_position + Vector2(-110, -70)
	# throw once on demand and photograph the middle of the flight
	thrower._throw(p)
	for step in range(4):
		for f in range(11):
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.preview/bone_%d.png" % step)
		var names := ""
		for b in get_tree().get_nodes_in_group("bones"):
			names += str(b.global_position) + " "
		print("frame ", step, " bones=", names)
	get_tree().quit(0)

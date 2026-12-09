extends Node
## Photograph a real castle room so the spawned roster shows up.
var castle: Node
func _ready():
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	Game.reset()
	await get_tree().physics_frame
	castle.start("")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var room: Node2D = castle.current
	var p: Player = room.player
	var names: Array = []
	for c in room.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("enemy.gd"):
			names.append(String(c.data.get("name", "?")))
	if room.camera:
		room.camera.global_position = p.position + Vector2(220, -40)
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/real_room.png")
	print("enemies in the entrance room: ", names.size())
	for n in names.slice(0, 12):
		print("  - ", n)
	get_tree().quit()
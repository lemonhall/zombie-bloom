extends Node
## Photograph a crowd of roster enemies.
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
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var ids: Array = []
	for i in range(9):
		ids.append(Enemies.pick_for_zone(String(room.def.get("zone","ground")), rng))
	var floor_y := float(int(room.def.get("floor_row", 13)) - 1) * 32.0
	for i in range(ids.size()):
		var n: Node2D = load("res://scenes/actors/enemy.tscn").instantiate()
		n.enemy_id = String(ids[i])
		n.position = p.position + Vector2(-240 + i * 60, 0)
		room.add_child(n)
	if room.camera:
		room.camera.global_position = p.position + Vector2(0, -40)
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/enemy_crowd.png")
	print("crowd: ", ids)
	get_tree().quit()
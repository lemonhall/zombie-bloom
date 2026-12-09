extends Node
var castle: Node
func _ready():
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	Game.reset()
	Game.revive()
	castle.start("r0700")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var room: Node2D = castle.current
	var p: Player = room.player
	var rows: Array = room.def["rows"]
	var fr := int(room.def["floor_row"])
	var pit_x: int = String(rows[fr]).find(".")
	p.global_position = Vector2(pit_x * 32 + 16, (fr + 2) * 32 - 40)
	Game.hp = 999
	Game.max_hp = 999
	for f in range(60):
		await get_tree().physics_frame
	print("in pit: pos=", p.global_position, " floor=", p.is_on_floor(), " state=", p.state, " vy=", p.velocity.y)
	Input.action_press("jump")
	for f in range(10):
		await get_tree().physics_frame
		if f == 0 or f == 1:
			print("  jump f", f, " vy=", p.velocity.y, " state=", p.state, " floor=", p.is_on_floor())
	Input.action_release("jump")
	for f in range(30):
		await get_tree().physics_frame
	print("after: pos=", p.global_position, " floor=", p.is_on_floor())
	get_tree().quit(0)
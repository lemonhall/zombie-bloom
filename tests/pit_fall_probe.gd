extends Node
## Fall into a room pit: it must cost one hit, not the run.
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
	var line: String = rows[fr]
	var pit_x := line.find(".")
	print("pit column: ", pit_x)
	p.global_position = Vector2(pit_x * 32 + 16, (fr - 1) * 32)
	Game.hp = Game.max_hp
	var before: int = Game.hp
	for f in range(120):
		await get_tree().physics_frame
	print("after falling in: hp ", before, " -> ", Game.hp, " alive=", Game.running, " y=", int(p.global_position.y))
	# can she jump back out?
	Input.action_press("jump")
	for f in range(16):
		await get_tree().physics_frame
	Input.action_release("jump")
	for f in range(40):
		await get_tree().physics_frame
	print("after jumping: y=", int(p.global_position.y), " on_floor=", p.is_on_floor())
	get_tree().quit(0)
extends Node
var castle: Node
func _ready():
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	var ids := ["r0508", "r0608", "r0708"]
	for id in ids:
		Game.reset()
		Game.revive()
		castle.start(id)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var p: Player = castle.current.player
		Game.hp = Game.max_hp
		var start_hp: int = Game.hp
		for f in range(300):
			await get_tree().physics_frame
		print(id, ": hp ", start_hp, " -> ", Game.hp, "  alive=", Game.running)
	get_tree().quit(0)
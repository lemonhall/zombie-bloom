extends Node
## Can the player actually kill a roster enemy? And how crowded is the spawn?
## godot --headless --fixed-fps 60 --path . res://tests/kill_probe.tscn

var level: Node2D
var player: Player


func _ready() -> void:
	level = load("res://scenes/world/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = level.player
	Game.reset()
	Game.revive()
	Game.hp = 999
	Game.max_hp = 999

	var e: Node2D = load("res://scenes/actors/enemy.tscn").instantiate()
	e.enemy_id = "crypt_rat"
	e.position = player.position + Vector2(40, 0)
	level.add_child(e)
	await get_tree().physics_frame
	print("enemy hp: ", e.hp, " layer: ", e.collision_layer)

	var before: int = e.hp
	for i in range(6):
		player.facing = 1
		player._attack_cd = 0.0
		player._combo = 0
		player.state = Player.State.IDLE
		player._begin_attack()
		for f in range(14):
			await get_tree().physics_frame
		if not is_instance_valid(e):
			break
	if is_instance_valid(e):
		print("after 6 swings hp: ", e.hp, " (was ", before, ")")
	else:
		print("enemy died")

	# how many enemies sit near the spawn of a real room?
	var castle: Node = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	castle.start("")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var room: Node2D = castle.current
	var p: Player = room.player
	var near := 0
	var total := 0
	for c in room.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("enemy.gd"):
			total += 1
			if absf(c.global_position.x - p.global_position.x) < 300.0:
				near += 1
	print("room enemies: ", total, "  within 300px of the spawn: ", near)
	get_tree().quit(0)

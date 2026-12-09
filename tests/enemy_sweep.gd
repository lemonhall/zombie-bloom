extends Node
## Spawn every roster enemy in turn and let it run, to catch broken behaviours.
## godot --headless --fixed-fps 60 --path . res://tests/enemy_sweep.tscn

const ENEMY := preload("res://scenes/actors/enemy.tscn")

var level: Node2D
var player: Player
var broken: Array[String] = []


func _ready() -> void:
	level = load("res://scenes/world/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = level.player
	Game.reset()
	Game.revive()
	Game.hp = 9999
	Game.max_hp = 9999

	for e in Enemies.LIST:
		var id := String(e["id"])
		var n: Node2D = ENEMY.instantiate()
		n.enemy_id = id
		n.position = player.position + Vector2(160, 0)
		level.add_child(n)
		for f in range(20):
			await get_tree().physics_frame
		if not is_instance_valid(n):
			broken.append(id + " vanished")
		elif n.hp <= 0:
			broken.append(id + " died on its own")
		if is_instance_valid(n):
			n.queue_free()
		await get_tree().physics_frame
		if not broken.is_empty():
			break

	if broken.is_empty():
		print("ENEMY SWEEP OK (all %d kinds ran)" % Enemies.LIST.size())
	else:
		for b in broken:
			print("ENEMY SWEEP FAIL: ", b)
	get_tree().quit(0 if broken.is_empty() else 1)

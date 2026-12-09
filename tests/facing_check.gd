extends Node
## Facing sanity check: whip and kick, facing left vs facing right.
## godot --path . res://tests/facing_check.tscn

var level: Node2D
var player: Player


func _ready() -> void:
	level = load("res://scenes/world/level_01.tscn").instantiate()
	add_child(level)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = level.player
	Game.add_weapon("whip")
	for z in get_tree().get_nodes_in_group("zombies"):
		if absf(z.global_position.x - 2200.0) < 260.0:
			z.global_position.x += 400.0
	await get_tree().create_timer(0.3).timeout

	await _shot("whip_right", 1, "whip", 0)
	await _shot("whip_left", -1, "whip", 0)
	await _shot("kick_right", 1, "bat", 2)
	await _shot("kick_left", -1, "bat", 2)
	await _sweep_shot("sweep_right", 1)
	await _sweep_shot("sweep_left", -1)
	await _sweep_shot("crouchwhip_right", 1, "whip")
	await _sweep_shot("crouchwhip_left", -1, "whip")
	get_tree().quit()


func _shot(name: String, facing: int, weapon: String, step: int) -> void:
	Game.set_weapon(weapon)
	player.global_position = Vector2(2200, 512)
	player.velocity = Vector2.ZERO
	player.facing = facing
	player.state = Player.State.IDLE
	player._attack_cd = 0.0
	player._combo = step
	if level.camera:
		level.camera.global_position = player.global_position + Vector2(0, -14)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player._begin_attack()
	await _frames(6)
	await _capture(name)
	await _frames(30)


func _sweep_shot(name: String, facing: int, weapon: String = "bat") -> void:
	Game.set_weapon(weapon)
	player.global_position = Vector2(2200, 512)
	player.velocity = Vector2.ZERO
	player.facing = facing
	player.state = Player.State.IDLE
	player._attack_cd = 0.0
	player._combo = 0
	Input.action_press("crouch")
	await _frames(6)
	if level.camera:
		level.camera.global_position = player.global_position + Vector2(0, -14)
	await _frames(2)
	player._begin_attack()
	await _frames(6)
	await _capture(name)
	Input.action_release("crouch")
	await _frames(24)


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/face_%s.png" % name)

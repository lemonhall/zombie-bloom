extends Node
## Captures the new actions for eyeballing: crouch attack, combo finisher
## (kick), double jump. Calls the player API directly so timing is exact.
## godot --path . res://tests/action_shots.tscn

var level: Node2D
var player: Player


func _ready() -> void:
	level = load("res://scenes/world/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = level.player
	player.global_position = Vector2(300, 512)
	for z in get_tree().get_nodes_in_group("zombies"):
		if absf(z.global_position.x - 300.0) < 220.0:
			z.global_position.x += 320.0
	await get_tree().create_timer(0.3).timeout
	player.facing = 1

	# --- crouch attack
	Input.action_press("crouch")
	await _frames(6)
	player._begin_attack()
	await _frames(4)
	print("crouch shot: state=%d anim=%s" % [player.state, player.sprite.animation])
	await _capture("shot_crouch")
	await _frames(20)
	Input.action_release("crouch")
	await _frames(6)

	# --- combo finisher: the kick
	player._combo = 2
	player._attack_cd = 0.0
	player.state = Player.State.IDLE
	player._begin_attack()
	await _frames(4)
	print("kick shot: state=%d anim=%s" % [player.state, player.sprite.animation])
	await _capture("shot_kick")
	await _frames(30)

	# --- double jump
	player.velocity = Vector2.ZERO
	player.global_position = Vector2(300, 500)
	await _frames(4)
	player._ground_jump()
	await _frames(9)
	player._air_jump()
	await _frames(6)
	print("air jump: vy=%.1f left=%d" % [player.velocity.y, player.air_jumps])
	await _capture("shot_airjump")

	get_tree().quit()


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://.preview/%s.png" % name)

extends Node
## Captures the new Castlevania loop: candle -> drop -> pickup -> sub weapon.
## godot --path . res://tests/gameplay_shots.tscn

var level: Node2D
var player: Player


func _ready() -> void:
	level = load("res://scenes/world/level_01.tscn").instantiate()
	add_child(level)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = level.player
	Game.add_hearts(3)
	Game.set_sub("dagger")

	# stand next to the first candle and swing through it
	player.global_position = Vector2(9 * 32 - 40, 512)
	player.facing = 1
	await get_tree().create_timer(0.5).timeout
	await _capture("shot_candle")

	player._combo = 0
	player._attack_cd = 0.0
	player._begin_attack()
	await _frames(8)
	await _capture("shot_break")

	# walk over the drop
	Input.action_press("move_right")
	await _frames(18)
	Input.action_release("move_right")
	await _frames(4)
	await _capture("shot_pickup")

	# throw the dagger at the nearest zombie
	var z: Zombie = null
	for n in get_tree().get_nodes_in_group("zombies"):
		if n.state != Zombie.State.DEAD:
			z = n
			break
	if z:
		z.global_position = player.global_position + Vector2(150, 0)
	player.facing = 1
	Input.action_press("sub")
	await _frames(2)
	Input.action_release("sub")
	await _frames(6)
	await _capture("shot_dagger")

	# equip the sword and swing it so the weapon change is visible
	Game.set_weapon("sword")
	await _frames(4)
	player.state = Player.State.IDLE
	player._attack_cd = 0.0
	player._combo = 0
	player._begin_attack()
	await _frames(5)
	await _capture("shot_sword")
	await _frames(24)

	# knife, for comparison
	Game.set_weapon("knife")
	await _frames(4)
	player.state = Player.State.IDLE
	player._attack_cd = 0.0
	player._combo = 0
	player._begin_attack()
	await _frames(4)
	await _capture("shot_knife")
	await _frames(24)

	# whip
	Game.set_weapon("whip")
	await _frames(6)
	player.state = Player.State.IDLE
	player._attack_cd = 0.0
	player._combo = 0
	player._begin_attack()
	await _frames(6)
	await _capture("shot_whip")
	await _frames(30)

	# throwing the dagger (pose)
	Game.set_weapon("bat")
	Game.set_sub("dagger")
	Game.add_hearts(3)
	await _frames(6)
	player.facing = 1
	player._sub_cd = 0.0
	Input.action_press("sub")
	await _frames(3)
	Input.action_release("sub")
	await _frames(2)
	await _capture("shot_throw")
	await _frames(30)

	# running while carrying the sword: no more bat in the run frames
	Game.set_weapon("sword")
	Input.action_press("move_right")
	await _frames(16)
	await _capture("shot_sword_run")
	Input.action_release("move_right")
	await _frames(10)

	# whip lash, checking the crack sits at the far tip
	Game.set_weapon("whip")
	player.state = Player.State.IDLE
	player._attack_cd = 0.0
	player._combo = 0
	player._begin_attack()
	await _frames(9)
	await _capture("shot_whip2")
	await _frames(30)

	# weapon carry: run and crouch with each weapon
	var shots := [["bat", "carry_bat_run", "run"], ["sword", "carry_sword_run", "run"], ["whip", "carry_whip_run", "run"], ["bat", "carry_bat_crouch", "crouch"]]
	for s in shots:
		Game.set_weapon(s[0])
		await _frames(4)
		if s[2] == "run":
			Input.action_press("move_right")
			await _frames(14)
			await _capture(String(s[1]))
			Input.action_release("move_right")
		else:
			Input.action_press("crouch")
			await _frames(8)
			await _capture(String(s[1]))
			Input.action_release("crouch")
		await _frames(6)

	get_tree().quit()


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/%s.png" % name)

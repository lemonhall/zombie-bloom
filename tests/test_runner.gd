extends Node
## Headless smoke suite for the M0 slice.
## Run:  godot --headless --path . res://tests/test_runner.tscn
## Exit code 0 = all pass, 1 = at least one failure.

var failures: Array[String] = []
var checks := 0

var level: Node2D
var player: Player


func _ready() -> void:
	await _run()
	print("")
	if failures.is_empty():
		print("SMOKE OK (%d checks)" % checks)
		get_tree().quit(0)
	else:
		for f in failures:
			print("SMOKE FAIL: %s" % f)
		print("SMOKE FAILED (%d of %d checks)" % [failures.size(), checks])
		get_tree().quit(1)


func _run() -> void:
	_test_sprite_frames()
	await _boot_level()
	_test_level_geometry()
	await _test_attack_hits()
	await _test_kill_count()
	await _test_combo()
	await _test_crouch()
	await _test_double_jump()
	await _test_pit_death()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("  FAIL  %s" % label)
	else:
		print("  ok    %s" % label)


# ------------------------------------------------------------------
func _test_sprite_frames() -> void:
	print("[animations]")
	var frames := SpriteSheet.hero_frames()
	for a in ["idle", "walk", "jump", "fall", "attack", "hurt", "dead"]:
		check(frames.has_animation(a), "hero has '%s'" % a)
		check(frames.get_frame_count(a) >= 1, "hero '%s' has frames" % a)
	var zf := SpriteSheet.zombie_frames("walker")
	for a in ["idle", "walk", "attack", "dead"]:
		check(zf.has_animation(a), "zombie has '%s'" % a)


func _boot_level() -> void:
	print("[level]")
	level = load("res://scenes/world/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = level.player


func _test_level_geometry() -> void:
	check(level.tiled.get_used_cells().size() > 700, "tile map built (%d cells)" % level.tiled.get_used_cells().size())
	var zombies := get_tree().get_nodes_in_group("zombies")
	check(zombies.size() == 20, "20 zombies spawned (got %d)" % zombies.size())
	check(player != null and player.is_inside_tree(), "player spawned")
	check(level.camera != null, "camera exists")


func _test_attack_hits() -> void:
	print("[combat]")
	var z: Zombie = null
	for n in get_tree().get_nodes_in_group("zombies"):
		if n.kind == "walker":
			z = n
			break
	check(z != null, "found a walker")
	if z == null:
		return
	z.global_position = player.global_position + Vector2(14, 0)
	z.set_physics_process(false)
	var hp_before := z.hp
	player._begin_attack()
	for i in range(24):
		await get_tree().physics_frame
	check(z.hp < hp_before, "slash reduced zombie hp (%d -> %d)" % [hp_before, z.hp])


func _test_kill_count() -> void:
	var before := Game.kills
	var victim: Zombie = null
	for n in get_tree().get_nodes_in_group("zombies"):
		if n.state != Zombie.State.DEAD:
			victim = n
			break
	check(victim != null, "found a living zombie")
	if victim == null:
		return
	victim.take_damage(99, player.global_position.x)
	await get_tree().physics_frame
	check(victim.state == Zombie.State.DEAD, "lethal damage kills zombie")
	check(Game.kills == before + 1, "kill counter incremented (%d)" % Game.kills)


func _test_combo() -> void:
	print("[combo]")
	player.global_position = Vector2(200, 512)
	await get_tree().physics_frame
	player._combo = 0
	player._begin_attack()
	check(String(player._cfg["anim"]) == "attack", "hit 1 uses the bat")
	await _wait_frames(14)
	check(player._combo == 1, "combo advanced to hit 2 (got %d)" % player._combo)
	player._combo_window = 0.4
	player._begin_attack()
	check(int(player._cfg["dmg"]) == 2, "hit 2 is a light swing")
	await _wait_frames(14)
	player._combo_window = 0.4
	player._begin_attack()
	check(String(player._cfg["anim"]) == "kick", "hit 3 is the kick")
	check(int(player._cfg["dmg"]) > 2, "hit 3 hits harder (%d)" % int(player._cfg["dmg"]))
	await _wait_frames(24)


func _test_crouch() -> void:
	print("[crouch]")
	var stand_h := (player.body_shape.shape as RectangleShape2D).size.y
	Input.action_press("crouch")
	await _wait_frames(3)
	var crouch_h := (player.body_shape.shape as RectangleShape2D).size.y
	check(crouch_h < stand_h, "crouch shrinks the hitbox (%.0f -> %.0f)" % [stand_h, crouch_h])
	check(player.crouching, "crouch state is active while held")
	player._begin_attack()
	check(String(player._cfg["anim"]) == "sweep", "crouch attack uses the sweep pose")
	check(float(player._cfg["hit_y"]) > -30.0, "crouch attack sweeps low")
	await _wait_frames(18)
	Input.action_release("crouch")
	await _wait_frames(3)
	check((player.body_shape.shape as RectangleShape2D).size.y == stand_h, "standing restores the hitbox")


func _test_double_jump() -> void:
	print("[jump]")
	player.global_position = Vector2(260, 512)
	player.velocity = Vector2.ZERO
	for i in range(6):
		await get_tree().physics_frame
	check(player.air_jumps == Player.AIR_JUMPS, "air jump is charged on the ground")
	player._ground_jump()
	await get_tree().physics_frame
	var first_vy := player.velocity.y
	player._air_jump()
	await get_tree().physics_frame
	check(player.velocity.y < 0.0, "second jump pushes upward")
	check(player.velocity.y > first_vy, "second jump is weaker than the first")
	check(player.air_jumps == 0, "air jump is consumed")
	player._air_jump()
	check(player.air_jumps == 0, "no third jump")


func _wait_frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _test_pit_death() -> void:
	print("[death]")
	Game.reset()
	player.global_position = Vector2(100, 900)
	for i in range(10):
		await get_tree().physics_frame
	check(Game.hp == 0, "falling out of the world costs all hp")
	check(player.state == Player.State.DEAD, "player enters DEAD state")
	check(Game.result == "dead", "run result is 'dead'")

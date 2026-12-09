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


func _test_pit_death() -> void:
	print("[death]")
	Game.reset()
	player.global_position = Vector2(100, 900)
	for i in range(10):
		await get_tree().physics_frame
	check(Game.hp == 0, "falling out of the world costs all hp")
	check(player.state == Player.State.DEAD, "player enters DEAD state")
	check(Game.result == "dead", "run result is 'dead'")

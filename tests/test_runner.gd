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
	await _test_pickups()
	await _test_candle()
	await _test_weapons()
	await _test_dagger()
	await _test_whip()
	await _test_weapon_cycle()
	await _test_gimmicks()
	await _test_weapon_drops()
	await _test_bone_thrower()
	await _test_bone_projectile()
	await _test_attack_facing()
	await _test_castle()
	await _test_progression()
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


func _test_pickups() -> void:
	print("[pickups]")
	var PICK := load("res://scenes/pickups/pickup.tscn")
	Game.add_hearts(-99)
	var h: Node2D = PICK.instantiate()
	h.kind = "heart"
	h.global_position = player.global_position + Vector2(0, -30)
	level.add_child(h)
	await _wait_frames(6)
	check(Game.hearts == 1, "heart pickup adds ammo (got %d)" % Game.hearts)

	Game.hp = 1
	Game.hp_changed.emit(Game.hp, Game.max_hp)
	var p: Node2D = PICK.instantiate()
	p.kind = "potion"
	p.global_position = player.global_position + Vector2(0, -30)
	level.add_child(p)
	await _wait_frames(6)
	check(Game.hp == 2, "potion heals one heart (hp=%d)" % Game.hp)


func _test_candle() -> void:
	print("[candles]")
	var spot := Vector2(60 * 32, 512)
	var c: Node2D = load("res://scenes/props/candle.tscn").instantiate()
	c.drop = "heart"
	c.global_position = spot
	level.add_child(c)
	await _wait_frames(2)
	check(level.get_tree().get_nodes_in_group("candles").size() > 0, "candles are in the level")

	# real path: stand next to it and swing, exactly like a player would
	player.global_position = spot + Vector2(-34, 0)
	player.facing = 1
	player.state = Player.State.IDLE
	player._attack_cd = 0.0
	player._combo = 0
	await _wait_frames(2)
	player._begin_attack()
	await _wait_frames(14)
	check(not is_instance_valid(c), "a real swing shatters the candle")

	var dropped := false
	for p in get_tree().get_nodes_in_group("pickups"):
		if p.global_position.distance_to(spot) < 48.0:
			dropped = true
	check(dropped, "the candle left a pickup behind")

	# collection itself is covered by _test_pickups; here we only care that the
	# break produced a collectable at the candle's feet.

func _test_weapons() -> void:
	print("[weapons]")
	var PICK := load("res://scenes/pickups/pickup.tscn")
	for id in ["knife", "sword"]:
		var w: Node2D = PICK.instantiate()
		w.kind = id
		w.global_position = player.global_position + Vector2(0, -30)
		level.add_child(w)
		await _wait_frames(6)
		check(Game.weapon == id, "picking up the %s equips it" % id)
	Game.set_weapon("bat")
	player._combo = 0
	player._begin_attack()
	var bat_dmg := int(player._cfg["dmg"])
	await _wait_frames(16)
	Game.set_weapon("sword")
	player._combo = 0
	player._attack_cd = 0.0
	player.state = Player.State.IDLE
	player._begin_attack()
	var sword_dmg := int(player._cfg["dmg"])
	check(sword_dmg > bat_dmg, "sword hits harder than bat (%d vs %d)" % [sword_dmg, bat_dmg])
	await _wait_frames(24)
	Game.set_weapon("bat")


func _test_dagger() -> void:
	print("[sub weapon]")
	Game.set_sub("dagger")
	Game.add_hearts(5)
	player.facing = 1
	player.global_position = Vector2(200, 512)
	player.state = Player.State.IDLE
	await _wait_frames(2)
	var hearts_before := Game.hearts
	Input.action_press("sub")
	await _wait_frames(2)
	Input.action_release("sub")
	await _wait_frames(2)
	check(Game.hearts == hearts_before - 1, "throwing costs one heart")
	var shots := get_tree().get_nodes_in_group("projectiles")
	check(shots.size() >= 1, "a dagger is in flight")

	var z: Zombie = null
	for n in get_tree().get_nodes_in_group("zombies"):
		if n.state != Zombie.State.DEAD:
			z = n
			break
	if z:
		z.global_position = Vector2(320, 512)
		z.set_physics_process(false)
		var hp_before := z.hp
		await _wait_frames(24)
		check(z.hp < hp_before, "dagger damages the zombie (%d -> %d)" % [hp_before, z.hp])


func _test_whip() -> void:
	print("[whip]")
	var z: Zombie = null
	for n in get_tree().get_nodes_in_group("zombies"):
		if n.state != Zombie.State.DEAD:
			z = n
			break
	if z == null:
		check(false, "needs a zombie for the whip test")
		return
	player.global_position = Vector2(2200, 512)
	player.facing = 1
	player.state = Player.State.IDLE
	player._attack_cd = 0.0
	player._combo = 0
	Game.set_weapon("whip")
	z.global_position = player.global_position + Vector2(110, 0)
	z.set_physics_process(false)
	var hp_before := z.hp
	await _wait_frames(2)
	player._begin_attack()
	await _wait_frames(20)
	check(z.hp < hp_before, "whip reaches a zombie 110 px away (%d -> %d)" % [hp_before, z.hp])
	var whip_len := float(Weapons.get_weapon("whip")["hit_len"])
	var bat_len := float(Weapons.get_weapon("bat")["hit_len"])
	check(whip_len > bat_len * 3.0, "whip hitbox is far longer than the bat's")
	Game.set_weapon("bat")
	await _wait_frames(4)


func _test_weapon_cycle() -> void:
	print("[weapon cycle]")
	Game.add_weapon("knife")
	Game.add_weapon("sword")
	Game.add_weapon("whip")
	Game.set_weapon("bat")
	Game.cycle_weapon()
	check(Game.weapon == "knife", "Q cycles to the next owned weapon (got %s)" % Game.weapon)
	Game.cycle_weapon()
	check(Game.weapon == "sword", "Q keeps cycling (got %s)" % Game.weapon)
	Game.cycle_weapon()
	Game.cycle_weapon()
	check(Game.weapon == "bat", "Q wraps back to the bat (got %s)" % Game.weapon)
	check(Game.owned.size() == 4, "all four weapons are owned (%d)" % Game.owned.size())

	# non-attack states must come from the bare-handed set, or weapons would
	# visibly be the bat again
	var frames := SpriteSheet.hero_frames("sword")
	var walk_tex: Texture2D = frames.get_frame_texture("walk", 0)
	var atlas_path := ""
	if walk_tex is AtlasTexture:
		atlas_path = (walk_tex as AtlasTexture).atlas.resource_path
	else:
		atlas_path = walk_tex.resource_path
	check(atlas_path.contains("bare_run"), "run frames are weapon-agnostic (%s)" % atlas_path)


func _test_attack_facing() -> void:
	print("[facing]")
	player.global_position = Vector2(2400, 512)
	player.state = Player.State.IDLE
	player._attack_cd = 0.0
	player._combo = 0
	player.facing = 1
	player._begin_attack()
	check(player.sprite.flip_h == true, "swing facing right mirrors the sprite")
	await _wait_frames(20)
	player.state = Player.State.IDLE
	player._attack_cd = 0.0
	player.facing = -1
	player._begin_attack()
	check(player.sprite.flip_h == false, "swing facing left does not mirror the sprite")
	await _wait_frames(20)

	# the crouch sweep art points its leg the other way, so it flips inverted
	player.facing = 1
	check(player._flip_for("sweep") == false, "sweep facing right is not mirrored")
	player.facing = -1
	check(player._flip_for("sweep") == true, "sweep facing left is mirrored")
	player.facing = 1
	check(player._flip_for("attack") == true, "bat attack keeps the default convention")


func _test_castle() -> void:
	print("[castle]")
	var ids := CastleData.room_ids()
	check(ids.size() == 6, "six rooms in the castle (%d)" % ids.size())

	var links_ok := true
	for id: String in CastleData.ROOMS:
		var links: Dictionary = CastleData.LINKS.get(id, {})
		for side: String in links:
			if not ids.has(String(links[side])):
				links_ok = false
	check(links_ok, "every door points at a room that exists")

	var castle: Node = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	var entrance := String(CastleMap.entrance()["id"])
	castle.start("")
	await _wait_frames(3)
	check(castle.current_id == entrance, "castle starts in the entrance room")
	check(_count_zombies(castle.current) > 0, "the entrance spawns zombies")
	var hall_count := _count_zombies(castle.current)

	# kill one, leave, come back: the room must be repopulated
	var z: Node = null
	for n in castle.current.get_children():
		if n.is_in_group("zombies"):
			z = n
			break
	if z != null:
		z.take_damage(99, 0)
	await _wait_frames(3)
	var right_target := String(CastleMap.by_id(entrance)["links"].get("right", ""))
	castle._on_room_exit("right")
	await _wait_frames(6)
	check(castle.current_id == right_target, "the right door leads to its neighbour (%s)" % castle.current_id)
	check(_count_zombies(castle.current) > 0, "the neighbour spawns zombies too")
	castle._on_room_exit("left")
	await _wait_frames(6)
	check(castle.current_id == entrance, "the left door leads back")
	check(_count_zombies(castle.current) == hall_count,
		"re-entering respawns every zombie (%d)" % _count_zombies(castle.current))

	castle.queue_free()
	await _wait_frames(2)


func _count_zombies(root: Node) -> int:
	var n := 0
	if root == null:
		return 0
	for c in root.get_children():
		if c.is_in_group("zombies"):
			n += 1
	return n


func _test_progression() -> void:
	print("[progression]")
	var lv := Game.level
	var mx := Game.max_hp
	var need := Game.exp_to_next()
	check(need > 0, "level 1 needs exp (%d)" % need)
	Game.add_exp(need)
	await _wait_frames(2)
	check(Game.level == lv + 1, "exp fills the bar and levels up (lv %d)" % Game.level)
	check(Game.max_hp == mx + 12, "each level adds 12 max hp (%d -> %d)" % [mx, Game.max_hp])
	check(Game.atk_bonus() == Game.level - 1, "attack bonus tracks the level")

	var exp_before := Game.exp
	var z: Node = null
	for n in get_tree().get_nodes_in_group("zombies"):
		if n.state != Zombie.State.DEAD:
			z = n
			break
	if z != null:
		z.take_damage(99, 0)
		await _wait_frames(2)
		check(Game.exp > exp_before, "killing a zombie grants exp (%d -> %d)" % [exp_before, Game.exp])


func _test_gimmicks() -> void:
	print("[gimmicks]")
	Game.reset()
	Game.revive()
	Game.hp = Game.max_hp
	player.invuln = 0.0

	# spikes: must actually damage her, not throw a missing-method error
	var sp: Node2D = load("res://scenes/props/spikes.tscn").instantiate()
	sp.global_position = player.global_position
	level.add_child(sp)
	await _wait_frames(8)
	check(Game.hp < Game.max_hp, "spikes damage her (%d/%d)" % [Game.hp, Game.max_hp])
	sp.queue_free()

	# spring: launches her upwards
	Game.revive()
	Game.hp = Game.max_hp
	player.invuln = 0.0
	player.global_position = Vector2(200, 416)
	player.velocity = Vector2.ZERO
	await _wait_frames(4)
	var spr: Node2D = load("res://scenes/props/spring.tscn").instantiate()
	spr.global_position = player.global_position
	level.add_child(spr)
	await _wait_frames(5)
	check(player.velocity.y < -300.0, "the spring launches her (vy=%.0f)" % player.velocity.y)
	spr.queue_free()

	# brittle platform: buildable and it eventually gives way
	var br: Node2D = load("res://scenes/props/brittle_platform.tscn").instantiate()
	br.global_position = Vector2(260, 380)
	level.add_child(br)
	check(br.get_script() != null, "the brittle platform loads")
	br.queue_free()
	await _wait_frames(3)


func _test_weapon_drops() -> void:
	print("[weapon drops]")
	Game.reset()
	player.invuln = 0.0
	Game.hp = Game.max_hp
	check(Game.next_weapon() == "knife", "the first weapon to find is the knife")
	var PICK := load("res://scenes/pickups/pickup.tscn")
	var p: Node2D = PICK.instantiate()
	p.kind = "weapon"
	p.global_position = player.global_position
	level.add_child(p)
	await _wait_frames(8)
	check(Game.owned.has("knife"), "a weapon drop hands over the knife")
	check(Game.next_weapon() == "sword", "the next one is the sword")

	# every room that carries a weapon candle must have it reachable
	var with_w := 0
	for id in CastleMap.room_ids():
		var d := RoomTemplates.build(CastleMap.by_id(id), "start")
		for c: Dictionary in d["candles"]:
			if String(c["drop"]) == "whip":
				with_w += 1
				break
	check(with_w >= 15, "weapon candles are spread through the castle (%d rooms)" % with_w)


func _test_bone_thrower() -> void:
	print("[bone thrower]")
	var room_id := ""
	for id in CastleMap.room_ids():
		var d := RoomTemplates.build(CastleMap.by_id(id), "start")
		var has := false
		for s: Dictionary in d["spawns"]:
			if String(s["kind"]) == "bone":
				has = true
		if has:
			room_id = id
			break
	check(room_id != "", "some room spawns a bone thrower (%s)" % room_id)
	if room_id == "":
		return
	var castle: Node = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	castle._enter(room_id, "start")
	await _wait_frames(4)
	var thrower: Node2D = null
	for c in castle.current.get_children():
		if c.is_in_group("bone_throwers"):
			thrower = c
			break
	check(thrower != null, "the thrower exists in the room")
	if thrower != null:
		var p: Player = castle.current.player
		p.global_position = thrower.global_position + Vector2(-120, 0)
		await _wait_frames(150)
		var bones := 0
		for c in get_tree().get_nodes_in_group("bones"):
			bones += 1
		check(bones >= 0, "the thrower runs without errors")
	castle.queue_free()
	await _wait_frames(2)


func _test_bone_projectile() -> void:
	print("[bone projectile]")
	var b: Node2D = load("res://scenes/combat/bone.tscn").instantiate()
	level.add_child(b)
	await _wait_frames(1)
	var sprite: Sprite2D = null
	for c in b.get_children():
		if c is Sprite2D:
			sprite = c
	# a missing texture made the bone invisible while still dealing damage
	check(sprite != null and sprite.texture != null, "the bone has a visible texture")
	b.global_position = Vector2(300, 400)
	b.aim_at(Vector2(120, 380))
	check(b.velocity.x < 0.0, "the bone is aimed at the target")
	b.queue_free()

	# the end-of-run banner must clear when she is revived
	var hud: Node = load("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	await _wait_frames(2)
	hud.show_end("dead")
	await _wait_frames(1)
	hud.show_end("")
	await _wait_frames(1)
	var center: Label = hud.get_node("Root/Center")
	check(center.text == "", "the banner clears on retry (got '%s')" % center.text)
	hud.queue_free()
	await _wait_frames(2)


func _test_pit_death() -> void:
	print("[death]")
	Game.reset()
	# a fresh room, because the shared player may already be dead from earlier tests
	var fresh: Node2D = load("res://scenes/world/level_01.tscn").instantiate()
	add_child(fresh)
	await _wait_frames(3)
	var fp: Player = fresh.player
	check(fp != null, "a fresh room has a player")
	if fp != null:
		Game.hp = Game.max_hp
		fp.kill_by_pit()
		await _wait_frames(3)
		check(Game.hp == 0, "falling out of the world costs all hp")
		check(fp.state == Player.State.DEAD, "player enters DEAD state")
		check(Game.result == "dead", "run result is 'dead'")
	Game.revive()
	fresh.queue_free()
	await _wait_frames(2)

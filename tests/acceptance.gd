extends Node
## Self-acceptance pass: drive the castle with real input and report what
## actually works. Not a unit test — it walks, jumps, enters doors and fights.
## godot --headless --fixed-fps 60 --path . res://tests/acceptance.tscn

var failures: Array[String] = []
var notes: Array[String] = []
var checks := 0

var castle: Node


func _ready() -> void:
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	Game.reset()

	await _check_room_data()
	await _check_spawn_safety()
	await _walk_the_whole_castle()
	await _check_respawn_by_walking()
	await _check_level_up_in_play()
	await _check_save_room()
	await _check_death_revive()

	print("")
	if failures.is_empty():
		print("ACCEPT OK (%d checks)" % checks)
	else:
		for f in failures:
			print("ACCEPT FAIL: ", f)
		print("ACCEPT FAILED (%d of %d)" % [failures.size(), checks])
	for n in notes:
		print("note: ", n)
	get_tree().quit(0 if failures.is_empty() else 1)


func check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("  ok    ", label)
	else:
		failures.append(label)
		print("  FAIL  ", label)


# ------------------------------------------------------------------
func _check_room_data() -> void:
	print("[1] room data")
	check(CastleData.room_ids().size() == 6, "6 rooms")
	for id in CastleData.room_ids():
		var d := CastleData.room_def(id, "start")
		check(not d.is_empty(), "%s has a def" % id)
		var doors: Dictionary = d["doors"]
		check(doors.size() > 0, "%s has at least one door" % id)
		for side: String in doors:
			check(CastleData.room_ids().has(String(doors[side])),
				"%s.%s -> %s exists" % [id, side, doors[side]])
		check(int(d["spawns"].size()) >= 5, "%s has a real horde (%d)" % [id, d["spawns"].size()])
		# ground coverage: every door must stand on ground, not over a pit
		var covered := _door_on_ground(d)
		check(covered, "%s puts both doors on solid ground" % id)


func _door_on_ground(d: Dictionary) -> bool:
	var rows: Array = d["rows"]
	var row: int = CastleData.GROUND_ROW
	if rows.size() <= row:
		return false
	for side in ["left", "right"]:
		if not d["doors"].has(side):
			continue
		var x: int = CastleData.door_x(d, side)
		var line: String = rows[row]
		if x >= line.length() or line[x] != "#":
			return false
	return true


func _check_spawn_safety() -> void:
	print("[2] spawn safety")
	for id in CastleData.room_ids():
		for entry in ["left", "right"]:
			castle._enter(id, entry)
			await _frames(3)
			var room: Node2D = castle.current
			var p: Player = room.player
			check(p != null, "%s/%s spawns a player" % [id, entry])
			# not stuck inside a wall: she should be able to stand
			await _frames(24)
			check(p.is_on_floor(), "%s/%s player lands on the floor (at %.0f,%.0f st=%d)" % [id, entry, p.global_position.x, p.global_position.y, p.state])
			# and not standing inside a door (that would bounce rooms forever)
			var nearest := 9999.0
			for c in room.get_children():
				if c.get_script() != null and c.get_script().resource_path.ends_with("door.gd"):
					nearest = minf(nearest, absf(c.global_position.x - p.global_position.x))
			check(nearest > 40.0, "%s/%s spawn is clear of the door (%.0f px)" % [id, entry, nearest])


func _godmode(on: bool) -> void:
	if on:
		Game.max_hp = 9999
		Game.hp = 9999
		Game.revive()
	else:
		Game.max_hp = 5 + (Game.level - 1) * 12
		Game.hp = Game.max_hp
	Game.hp_changed.emit(Game.hp, Game.max_hp)


func _walk_the_whole_castle() -> void:
	print("[3] walk the castle with real input")
	_godmode(true)
	Game.revive()
	castle.start("hall")
	await _frames(4)
	var route := ["hall", "gallery", "chapel"]
	for i in range(route.size() - 1):
		var from: String = route[i]
		var to: String = route[i + 1]
		var ok := await _walk_to_door()
		check(ok and castle.current_id == to, "%s -> %s by walking (got %s)" % [from, to, castle.current_id])
		if not ok:
			return
	# and back again, which also proves the respawn path
	var back := await _walk_to_door(true)
	check(back and castle.current_id == "gallery", "chapel -> gallery by walking (got %s)" % castle.current_id)


## Hold right (or left) and jump at walls/pits until the room changes.
func _walk_to_door(go_left: bool = false) -> bool:
	var room: Node2D = castle.current
	var start_id: String = castle.current_id
	var p: Player = room.player
	if p == null:
		return false
	var dir_action := "move_left" if go_left else "move_right"
	Input.action_press(dir_action)
	var hold := 0
	var trace: Array = []
	for f in range(1500):
		if castle._busy:
			# room swap is deferred to the next idle frame
			await get_tree().process_frame
			continue
		if castle.current_id != start_id:
			Input.action_release(dir_action)
			Input.action_release("jump")
			return true
		if not is_instance_valid(p) or not Game.running:
			break
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release("jump")
		elif p.is_on_floor() and (p.is_on_wall() or _pit_ahead(p, go_left) or _pit_ahead(p, go_left, 72.0)):
			Input.action_press("jump")
			hold = 24
		elif not p.is_on_floor() and p.velocity.y > 60.0 and p.air_jumps > 0:
			# second jump when the gap is wider than one jump
			Input.action_press("jump")
			await get_tree().physics_frame
			Input.action_release("jump")
		if is_instance_valid(p):
			trace.append("f=%d x=%.0f y=%.0f floor=%s vy=%.0f jumps=%d" % [f, p.global_position.x, p.global_position.y, str(p.is_on_floor()), p.velocity.y, p.air_jumps])
			if trace.size() > 26:
				trace.pop_front()
		await get_tree().physics_frame
	Input.action_release(dir_action)
	Input.action_release("jump")
	notes.append("stuck in %s at x=%.0f running=%s" % [start_id, p.global_position.x if is_instance_valid(p) else -1, str(Game.running)])
	for s in trace:
		notes.append("    " + String(s))
	return false


func _pit_ahead(p: Player, go_left: bool, dist: float = 40.0) -> bool:
	var space := p.get_world_2d().direct_space_state
	var ahead := -dist if go_left else dist
	var from: Vector2 = p.global_position + Vector2(ahead, -6)
	var to: Vector2 = p.global_position + Vector2(ahead, 40)
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	return space.intersect_ray(q).is_empty()


func _check_respawn_by_walking() -> void:
	print("[4] respawn on re-entry")
	_godmode(true)
	castle.start("hall")
	await _frames(4)
	var hall: Node = castle.current
	var before := _count_zombies(hall)
	var z: Node = null
	for c in hall.get_children():
		if c.is_in_group("zombies"):
			z = c
			break
	if z != null:
		z.take_damage(99, 0)
	await _frames(70)
	check(_count_zombies(hall) == before - 1, "killing a zombie removes it (%d -> %d)" % [before, _count_zombies(hall)])
	var ok := await _walk_to_door()
	check(ok, "walked out of the hall")
	var back := await _walk_to_door(true)
	check(back, "walked back into the hall")
	_godmode(false)
	await _frames(4)
	check(_count_zombies(castle.current) == before,
		"the hall repopulated to %d" % _count_zombies(castle.current))


func _count_zombies(root: Node) -> int:
	var n := 0
	if root == null:
		return 0
	for c in root.get_children():
		if c.is_in_group("zombies"):
			n += 1
	return n


func _check_level_up_in_play() -> void:
	print("[5] levelling in play")
	Game.reset()
	castle.start("gallery")
	await _frames(4)
	var lv := Game.level
	var mx := Game.max_hp
	# kill enough zombies to level up for real
	var guard := 0
	while Game.level == lv and guard < 40:
		guard += 1
		var z: Node = null
		for c in castle.current.get_children():
			if c.is_in_group("zombies") and c.state != Zombie.State.DEAD:
				z = c
				break
		if z == null:
			break
		z.take_damage(99, 0)
		await _frames(3)
	check(Game.level > lv, "killing zombies levels her up (lv %d)" % Game.level)
	check(Game.max_hp > mx, "max hp grew (%d -> %d)" % [mx, Game.max_hp])
	check(Game.atk_bonus() >= 1, "attack bonus from level (%d)" % Game.atk_bonus())


func _check_save_room() -> void:
	print("[7] save room")
	Save.wipe()
	Game.reset()
	castle.start("chapel")
	await _frames(4)
	var sp: Node2D = null
	for c in castle.current.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("save_point.gd"):
			sp = c
			break
	check(sp != null, "the chapel has a save coffin")
	if sp == null:
		return
	var p: Player = castle.current.player
	p.global_position = sp.global_position + Vector2(0, -8)
	await _frames(8)
	check(not Save.has_save(), "no save file before touching the coffin")
	Input.action_press("interact")
	await _frames(2)
	Input.action_release("interact")
	await _frames(4)
	check(Save.has_save(), "pressing UP at the coffin writes a save")
	var d := Save.read()
	check(String(d.get("room", "")) == "chapel", "the save remembers the room (%s)" % d.get("room", ""))
	check(int(d.get("level", 0)) >= 1, "the save stores the level (%s)" % str(d.get("level")))
	Save.wipe()
	check(not Save.has_save(), "wiping removes the file")


func _check_death_revive() -> void:
	print("[6] death and revive")
	castle.start("hall")
	await _frames(4)
	var p: Player = castle.current.player
	var lv := Game.level
	p.kill_by_pit()
	await _frames(6)
	check(Game.running == false, "death stops the run")
	Game.revive()
	castle.retry()
	await _frames(6)
	check(Game.hp == Game.max_hp, "revive restores full hp")
	check(Game.level == lv, "level survives death")
	check(castle.current.player != null, "room rebuilt after retry")


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame

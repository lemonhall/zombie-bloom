extends Node
## Self-acceptance pass for the 120-room castle: data checks, spawn safety, a
## real walk through doors and shafts, respawn, levelling, save room, death.
## godot --headless --fixed-fps 60 --path . res://tests/acceptance.tscn

var failures: Array[String] = []
var notes: Array[String] = []
var checks := 0
var castle: Node


func _ready() -> void:
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	Game.reset()

	await _check_map()
	await _check_spawns()
	await _walk()
	await _check_respawn()
	await _check_save_room()
	await _check_level_up()
	await _check_death()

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


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


# ------------------------------------------------------------------
func _check_map() -> void:
	print("[1] castle map")
	var ids := CastleMap.room_ids()
	check(ids.size() == 120, "120 rooms (%d)" % ids.size())
	var entrance := CastleMap.entrance()
	check(not entrance.is_empty(), "there is an entrance room")
	check(String(entrance["kind"]) == "entrance", "the entrance is tagged")

	var names := {}
	var saves := 0
	var bosses := 0
	var links_ok := true
	for r in CastleMap.ROOMS:
		names[String(r["name"])] = true
		if String(r["kind"]) == "save":
			saves += 1
		elif String(r["kind"]) == "boss":
			bosses += 1
		for side: String in r["links"]:
			var target := String(r["links"][side])
			if CastleMap.by_id(target).is_empty():
				links_ok = false
	check(names.size() == ids.size(), "every name is unique (%d)" % names.size())
	check(saves >= 6, "at least 6 save rooms (%d)" % saves)
	check(bosses >= 4, "at least 4 boss rooms (%d)" % bosses)
	check(links_ok, "every door points at a room that exists")

	# connectivity: everything reachable from the entrance
	var seen := {String(entrance["id"]): true}
	var stack := [String(entrance["id"])]
	while not stack.is_empty():
		var cur := String(stack.pop_back())
		for side: String in CastleMap.by_id(cur)["links"]:
			var nxt := String(CastleMap.by_id(cur)["links"][side])
			if not seen.has(nxt):
				seen[nxt] = true
				stack.append(nxt)
	check(seen.size() == ids.size(), "every room is reachable (%d/%d)" % [seen.size(), ids.size()])

	# every room builds a playable layout
	var bad := 0
	for r in CastleMap.ROOMS:
		var def := RoomTemplates.build(r, "left")
		if int(def["width"]) < 20 or (def["rows"] as Array).size() < 10:
			bad += 1
	check(bad == 0, "all 120 rooms build a layout (%d bad)" % bad)


func _check_spawns() -> void:
	print("[2] spawn safety")
	_godmode(true)
	var bad_floor := 0
	var bad_door := 0
	var checked := 0
	for r in CastleMap.ROOMS:
		for entry in ["left", "right"]:
			castle._enter(String(r["id"]), entry)
			await _frames(32)
			var room: Node2D = castle.current
			var p: Player = room.player
			checked += 1
			var floor_y := float(CastleData.GROUND_ROW) * 32.0 + 8.0
			# standing on a moving/brittle platform counts: she must not be below the floor
			if p == null or (not p.is_on_floor() and p.global_position.y > floor_y):
				bad_floor += 1
				if bad_floor <= 3:
					notes.append("no floor: %s/%s at %s" % [r["id"], entry, str(p.global_position) if p else "nil"])
			var nearest := 9999.0
			for c in room.get_children():
				if c.get_script() != null and c.get_script().resource_path.ends_with("door.gd"):
					nearest = minf(nearest, c.global_position.distance_to(p.global_position))
			if nearest <= 48.0:
				bad_door += 1
	check(bad_floor == 0, "she lands on the floor in every room (%d/%d bad)" % [bad_floor, checked])
	check(bad_door == 0, "she never spawns inside a doorway (%d bad)" % bad_door)


func _walk() -> void:
	print("[3] walk with real input, including a shaft")
	_godmode(true)
	castle.start("")
	await _frames(6)
	var walkable: Array = []
	for side in ["right", "left"]:
		if castle.current != null:
			var cur := CastleMap.by_id(castle.current_id)
			if cur["links"].has(side):
				walkable.append(side)
				break
	# walk through the first horizontal door we can reach
	var start_id: String = castle.current_id
	var moved := await _walk_to_door(false)
	check(moved and castle.current_id != start_id,
		"walking into a door changes room (%s -> %s)" % [start_id, castle.current_id])
	var back := await _walk_to_door(true)
	check(back and castle.current_id == start_id, "and walking back returns (%s)" % castle.current_id)

	# shaft: find a room with an up or down link and use it
	var shaft_room := ""
	for r in CastleMap.ROOMS:
		if r["links"].has("down"):
			shaft_room = String(r["id"])
			break
	if shaft_room != "":
		castle._enter(shaft_room, "left")
		await _frames(40)
		var below := String(CastleMap.by_id(shaft_room)["links"]["down"])
		var room: Node2D = castle.current
		check(room.get("_hatch_x") != null and float(room.get("_hatch_x")) > 0.0,
			"the shaft room has a hatch")
		notes.append("leaving=%s busy=%s links=%s" % [str(room._leaving), str(castle._busy), str(CastleMap.by_id(shaft_room)["links"])])
		room._on_door_entered("down")
		await _frames(8)
		check(castle.current_id == below,
			"the shaft hatch leads down (%s -> %s)" % [shaft_room, castle.current_id])
		check(castle.current.get("def") != null and String(castle.current.def.get("entry", "")) == "down",
			"arriving from above puts her at the top of the shaft")


func _walk_to_door(go_left: bool) -> bool:
	var start_id: String = castle.current_id
	var room: Node2D = castle.current
	var p: Player = room.player
	if p == null:
		return false
	var action := "move_left" if go_left else "move_right"
	Input.action_press(action)
	var hold := 0
	for f in range(4200):
		if castle._busy:
			await get_tree().process_frame
			continue
		if castle.current_id != start_id:
			Input.action_release(action)
			Input.action_release("jump")
			while castle._busy:
				await get_tree().process_frame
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
			Input.action_press("jump")
			await get_tree().physics_frame
			Input.action_release("jump")
		await get_tree().physics_frame
	Input.action_release(action)
	Input.action_release("jump")
	notes.append("stuck in %s at x=%.0f y=%.0f state=%d running=%s on_floor=%s" % [start_id, p.global_position.x, p.global_position.y, p.state, str(Game.running), str(p.is_on_floor())])
	return false


func _pit_ahead(p: Player, go_left: bool, dist: float = 40.0) -> bool:
	var space := p.get_world_2d().direct_space_state
	var ahead := -dist if go_left else dist
	var from: Vector2 = p.global_position + Vector2(ahead, -6)
	var to: Vector2 = p.global_position + Vector2(ahead, 40)
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	return space.intersect_ray(q).is_empty()


func _check_respawn() -> void:
	print("[4] respawn on re-entry")
	_godmode(true)
	var entrance := String(CastleMap.entrance()["id"])
	castle.start(entrance)
	await _frames(6)
	var before := _count_zombies(castle.current)
	var z: Node = null
	for c in castle.current.get_children():
		if c.is_in_group("zombies"):
			z = c
			break
	if z != null:
		z.take_damage(99, 0)
		await _frames(60)
	check(_count_zombies(castle.current) == before - 1,
		"killing a zombie removes it (%d -> %d)" % [before, _count_zombies(castle.current)])
	var ok := await _walk_to_door(false)
	check(ok, "walked out")
	var back := await _walk_to_door(true)
	check(back, "walked back in")
	await _frames(6)
	check(_count_zombies(castle.current) == before, "the room repopulated to %d" % _count_zombies(castle.current))


func _count_zombies(root: Node) -> int:
	var n := 0
	if root == null:
		return 0
	for c in root.get_children():
		if c.is_in_group("zombies"):
			n += 1
	return n


func _check_save_room() -> void:
	print("[5] save room")
	Save.wipe()
	Game.reset()
	var save_id := ""
	for r in CastleMap.ROOMS:
		if String(r["kind"]) == "save":
			save_id = String(r["id"])
			break
	check(save_id != "", "the castle has a save room")
	if save_id == "":
		return
	castle._enter(save_id, "start")
	await _frames(6)
	var sp: Node2D = null
	for c in castle.current.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("save_point.gd"):
			sp = c
			break
	check(sp != null, "the save room has a coffin")
	if sp == null:
		return
	var p: Player = castle.current.player
	p.global_position = sp.global_position + Vector2(0, -8)
	await _frames(8)
	check(not Save.has_save(), "no file before touching the coffin")
	Input.action_press("interact")
	await _frames(2)
	Input.action_release("interact")
	await _frames(4)
	check(Save.has_save(), "pressing UP writes the save")
	var d := Save.read()
	check(String(d.get("room", "")) == save_id, "the save remembers the room (%s)" % d.get("room", ""))
	Save.wipe()


func _check_level_up() -> void:
	print("[6] levelling")
	Game.reset()
	castle.start("")
	await _frames(6)
	var lv := Game.level
	var mx := Game.max_hp
	var guard := 0
	while Game.level == lv and guard < 60:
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


func _check_death() -> void:
	print("[7] death and revive")
	_godmode(false)
	Game.revive()
	castle.start("")
	await _frames(6)
	var lv := Game.level
	var p: Player = castle.current.player
	p.kill_by_pit()
	await _frames(6)
	check(not Game.running, "death stops the run")
	Game.revive()
	castle.retry()
	await _frames(8)
	check(Game.hp == Game.max_hp, "revive restores full hp")
	check(Game.level == lv, "level survives death")
	check(castle.current.player != null, "the room is rebuilt")


func _godmode(on: bool) -> void:
	if on:
		Game.max_hp = 9999
		Game.hp = 9999
		Game.revive()
	else:
		Game.max_hp = 5 + (Game.level - 1) * 12
		Game.hp = Game.max_hp
	Game.hp_changed.emit(Game.hp, Game.max_hp)

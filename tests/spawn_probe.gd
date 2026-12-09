extends SceneTree
func _init():
	var castle = load("res://scenes/castle/castle.tscn").instantiate()
	print("castle script ok: ", castle != null)
	var d := RoomTemplates.build(CastleMap.by_id("r0508"), "start")
	var kinds := {}
	for s in d["spawns"]:
		kinds[String(s["kind"])] = kinds.get(String(s["kind"]), 0) + 1
	print("entrance spawn kinds: ", kinds)
	var rng := RandomNumberGenerator.new()
	var picked := {}
	for s in d["spawns"]:
		rng.seed = int(s.get("seed", 1)) + 7919
		picked[Enemies.pick_for_zone("ground", rng)] = true
	print("distinct enemies in the entrance: ", picked.size(), " -> ", picked.keys())
	quit()
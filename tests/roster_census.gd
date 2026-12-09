extends SceneTree
func _init():
	var rng := RandomNumberGenerator.new()
	var seen := {}
	for zone in ["tower","upper","ground","crypt","abyss"]:
		rng.seed = 7
		for i in range(40):
			var id := Enemies.pick_for_zone(zone, rng)
			seen[id] = true
	print("distinct enemies picked across zones: ", seen.size())
	print("roster size: ", Enemies.LIST.size())
	# every entry must have 3 frames on disk
	var missing := 0
	for e in Enemies.LIST:
		for f in range(3):
			var p := "res://assets/hd/enemies/%s_%02d.png" % [String(e["id"]), f]
			if not ResourceLoader.exists(p):
				missing += 1
	print("missing frames: ", missing)
	quit()
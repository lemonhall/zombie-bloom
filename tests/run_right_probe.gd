extends Node
## Run right from the entrance and report where (if anywhere) she dies.
## godot --headless --fixed-fps 60 --path . res://tests/run_right_probe.tscn

var castle: Node


func _ready() -> void:
	castle = load("res://scenes/castle/castle.tscn").instantiate()
	add_child(castle)
	add_child(load("res://scenes/ui/hud.tscn").instantiate())
	Game.reset()
	castle.start("")
	await get_tree().physics_frame
	await get_tree().physics_frame

	Game.max_hp = 999
	Game.hp = 999
	Input.action_press("move_right")
	var last_room := castle.current_id
	var hold := 0
	for f in range(900):
		await get_tree().physics_frame
		if not Game.running:
			var p: Player = castle.current.player
			print("DIED in ", castle.current_id, " at ", p.global_position, " frame ", f)
			break
		if castle.current_id != last_room:
			last_room = castle.current_id
			print("room -> ", last_room, " (frame ", f, ")")
		var p2: Player = castle.current.player if castle.current != null else null
		if p2 != null:
			if hold > 0:
				hold -= 1
				if hold == 0:
					Input.action_release("jump")
			elif p2.is_on_floor() and p2.is_on_wall():
				Input.action_press("jump")
				hold = 20
	Input.action_release("move_right")
	Input.action_release("jump")
	print("final room: ", castle.current_id, " hp: ", Game.hp, " running=", Game.running)
	get_tree().quit(0)

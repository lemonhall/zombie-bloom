extends Node
## Autoplay probe: can the girl actually traverse stage 01?
## Run:  godot --headless --fixed-fps 60 --path . res://tests/traversal_probe.tscn
## Hold right, jump when the probe sees a wall or a pit, report progress.
## Pass `-- --zombies` to keep the horde alive (combat stress run).

var level: Node2D
var player: Player
var max_x := 0.0
var frames := 0
var damage_events := 0

const MAX_FRAMES := 5400  # 90 s of fixed 60 fps
const JUMP_HOLD := 22


func _ready() -> void:
	var keep_zombies := "--zombies" in OS.get_cmdline_user_args()
	level = load("res://scenes/world/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = level.player
	if not keep_zombies:
		for z in get_tree().get_nodes_in_group("zombies"):
			z.queue_free()
	Game.hp_changed.connect(func(_h: int, _m: int) -> void: damage_events += 1)
	Input.action_press("move_right")
	await _drive()


func _drive() -> void:
	var hold := 0
	while frames < MAX_FRAMES:
		frames += 1
		max_x = maxf(max_x, player.global_position.x)
		if player.state == Player.State.DEAD or Game.result != "":
			break
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release("jump")
		elif _need_jump():
			Input.action_press("jump")
			hold = JUMP_HOLD
		elif _enemy_near():
			Input.action_press("attack")
			await get_tree().physics_frame
			Input.action_release("attack")
		await get_tree().physics_frame
		if frames % 600 == 0:
			print("  t=%4.1fs  x=%6.1f  hp=%d" % [frames / 60.0, player.global_position.x, Game.hp])
		if "--combat-trace" in OS.get_cmdline_user_args() and frames < 400 and frames % 15 == 0:
			var line := "    f=%d x=%.1f hp=%d state=%d" % [frames, player.global_position.x, Game.hp, player.state]
			for z in get_tree().get_nodes_in_group("zombies"):
				if z.state != Zombie.State.DEAD:
					line += " | z@%.0f d=%.1f hp=%d st=%d" % [z.global_position.x, z.global_position.x - player.global_position.x, z.hp, z.state]
			print(line)
		if "--trace" in OS.get_cmdline_user_args() and player.global_position.x > 1080.0:
			print("    f=%d x=%.1f y=%.1f floor=%s vy=%.1f jump=%s" % [
				frames, player.global_position.x, player.global_position.y,
				str(player.is_on_floor()), player.velocity.y, str(_need_jump())])
	Input.action_release("move_right")
	Input.action_release("jump")

	var reached := int(max_x / 16.0)
	var verdict := "CLEARED" if Game.result == "clear" else ("DIED" if Game.result == "dead" else "STUCK")
	print("")
	print("PROBE verdict=%s x=%.1f tiles=%d frames=%d hp=%d damage_events=%d" % [
		verdict, max_x, reached, frames, Game.hp, damage_events])
	get_tree().quit(0 if Game.result == "clear" else 1)


func _need_jump() -> bool:
	if not player.is_on_floor():
		return false
	if player.is_on_wall():
		return true
	var space := player.get_world_2d().direct_space_state
	var from := player.global_position + Vector2(40, -6)
	var to := player.global_position + Vector2(40, 40)
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	return space.intersect_ray(q).is_empty()

func _enemy_near() -> bool:
	for z in get_tree().get_nodes_in_group("zombies"):
		if z.state == Zombie.State.DEAD:
			continue
		var d: Vector2 = z.global_position - player.global_position
		if absf(d.x) < 24.0 and absf(d.y) < 26.0:
			return true
	return false
extends Node2D
## Boots the castle, owns the death/retry loop, the map screen and the debug
## screenshot hook.

@onready var castle: Node = $Castle
@onready var hud: CanvasLayer = $HUD
@onready var map: CanvasLayer = $Map

var _dead := false


func _ready() -> void:
	Game.reset()
	castle.room_changed.connect(_on_room_changed)
	castle.map_changed.connect(_on_map_changed)
	map.castle = castle
	Game.run_ended.connect(_on_run_end)
	var room := String(CastleMap.entrance()["id"])
	var visited: Array = []
	if Save.has_save():
		var saved_room := Save.apply_to_game()
		if saved_room != "" and not CastleMap.by_id(saved_room).is_empty():
			room = saved_room
		visited = Save.saved_visited()
		hud.toast("CONTINUED  LV %d" % Game.level)
	castle.start(room, visited)
	if "--shot" in OS.get_cmdline_user_args():
		_shot_run()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		map.toggle()
	elif event.is_action_pressed("pause") and map.visible:
		map.toggle()
	elif _dead and event.is_action_pressed("restart"):
		_retry()


func _on_room_changed(_id: String, room_name: String) -> void:
	hud.set_room(room_name)


func _on_map_changed() -> void:
	map.refresh()


func _on_run_end(result: String) -> void:
	if result != "dead":
		return
	_dead = true
	hud.show_end("dead")
	await get_tree().create_timer(1.9).timeout
	_retry()


func _retry() -> void:
	_dead = false
	Game.revive()
	hud.show_end("")
	castle.retry()


## Scripted run for the screenshot harness.
func _shot_run() -> void:
	await get_tree().create_timer(0.5).timeout
	Input.action_press("move_right")
	await get_tree().create_timer(1.2).timeout
	await _capture("shot_castle")
	Input.action_release("move_right")
	await get_tree().create_timer(0.2).timeout
	Input.action_press("jump")
	await get_tree().create_timer(0.1).timeout
	Input.action_release("jump")
	await get_tree().create_timer(0.3).timeout
	Input.action_press("attack")
	await get_tree().create_timer(0.07).timeout
	Input.action_release("attack")
	await get_tree().create_timer(0.06).timeout
	await _capture("shot_castle_hit")
	await get_tree().create_timer(0.2).timeout
	castle._enter("chapel", "start")
	await get_tree().create_timer(0.7).timeout
	await _capture("shot_chapel")
	await get_tree().create_timer(0.1).timeout
	map.toggle()
	await get_tree().create_timer(0.2).timeout
	await _capture("shot_map")
	map.toggle()
	get_tree().quit()


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/%s.png" % name)

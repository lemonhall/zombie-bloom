extends Node2D
## Boots one stage, owns the end-of-run loop and the debug screenshot hook.

@onready var level: Node2D = $Level
@onready var hud: CanvasLayer = $HUD

var _ending := false


func _ready() -> void:
	Game.reset()
	Game.run_ended.connect(_on_run_end)
	if "--shot" in OS.get_cmdline_user_args():
		_shot_run()


func _unhandled_input(event: InputEvent) -> void:
	if _ending and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


func _on_run_end(result: String) -> void:
	if _ending:
		return
	_ending = true
	hud.show_end(result)
	await get_tree().create_timer(2.2).timeout
	if is_inside_tree():
		get_tree().reload_current_scene()


## Drives a short scripted run so a windowed launch can be screenshotted with
## real gameplay on screen: one while running, one on the swing.
func _shot_run() -> void:
	await get_tree().create_timer(0.4).timeout
	Input.action_press("move_right")
	await get_tree().create_timer(1.35).timeout
	await _capture("shot_run")
	await get_tree().create_timer(0.45).timeout
	Input.action_release("move_right")
	await get_tree().create_timer(0.12).timeout
	Input.action_press("jump")
	await get_tree().create_timer(0.1).timeout
	Input.action_release("jump")
	await get_tree().create_timer(0.3).timeout
	Input.action_press("attack")
	await get_tree().create_timer(0.07).timeout
	Input.action_release("attack")
	await get_tree().create_timer(0.05).timeout
	await _capture("shot_attack")
	get_tree().quit()


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://.preview/%s.png" % name)

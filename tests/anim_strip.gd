extends Node
## Captures six consecutive run frames so the cycle can be inspected as a strip.
## godot --path . res://tests/anim_strip.tscn

var level: Node2D
var player: Player


func _ready() -> void:
	level = load("res://scenes/world/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = level.player
	for z in get_tree().get_nodes_in_group("zombies"):
		z.queue_free()
	await get_tree().create_timer(0.3).timeout
	Input.action_press("move_right")
	await get_tree().create_timer(0.9).timeout
	for i in range(6):
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		# exact screen position of the girl, so the crop always frames her
		var screen: Vector2 = player.get_global_transform_with_canvas().origin
		# canvas coords are 640x360 while the captured image is the window size
		var k := float(img.get_width()) / get_viewport().get_visible_rect().size.x
		screen *= k
		var r := Rect2i(int(screen.x) - 140, int(screen.y) - 210, 280, 230)
		r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		img.get_region(r).save_png("res://.preview/anim_%02d.png" % i)
		await get_tree().create_timer(0.085).timeout
	Input.action_release("move_right")
	get_tree().quit()

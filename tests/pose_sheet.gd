extends Node
## One-to-one scale check: every hero frame drawn at the exact in-game scale,
## feet on one line. If a pose looks taller here, it is taller in game.
## godot --path . res://tests/pose_sheet.tscn

func _ready() -> void:
	var dir := DirAccess.open("res://assets/hd/hero")
	var names: Array[String] = []
	if dir:
		for f in dir.get_files():
			if f.ends_with(".png"):
				names.append(f)
	names.sort()

	var cols := 5
	var spacing := 124.0
	var rows := [232.0, 344.0]
	var root := Node2D.new()
	add_child(root)

	for r in rows:
		var line := ColorRect.new()
		line.color = Color(0.30, 0.34, 0.44, 1)
		line.position = Vector2(0, r)
		line.size = Vector2(640, 2)
		root.add_child(line)

	for i in range(names.size()):
		var n := names[i]
		var s := Sprite2D.new()
		s.texture = load("res://assets/hd/hero/" + n)
		s.centered = false
		s.scale = Vector2(0.5, 0.5)
		var col := i % cols
		var row: float = rows[i / cols]
		s.position = Vector2(14 + col * spacing, row - 99.0)
		root.add_child(s)
		print("(%d,%d) = %s" % [i % cols, i / cols, n])

	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/pose_sheet.png")
	get_tree().quit()

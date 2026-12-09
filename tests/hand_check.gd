extends Node
## Diagnostic: draw every bare pose with a marker at the hand offset the game
## would use, so wrong numbers are obvious at a glance.
## godot --path . res://tests/hand_check.tscn

const POSES := [
	"bare_run_00", "bare_run_01", "bare_jump_00", "bare_fall_00", "bare_hurt_00",
	"bare_kick_00", "bare_crouch_00", "bare_sweep_00", "hero_bare_idle",
]

# canvas coordinates of her weapon hand in each bare pose (220x200 canvas)
const HAND := {
	"hero_bare_idle": Vector2(150, 128),
	"bare_run_00": Vector2(95, 115),
	"bare_run_01": Vector2(105, 110),
	"bare_jump_00": Vector2(85, 75),
	"bare_fall_00": Vector2(60, 85),
	"bare_hurt_00": Vector2(95, 95),
	"bare_kick_00": Vector2(75, 75),
	"bare_crouch_00": Vector2(105, 150),
	"bare_sweep_00": Vector2(85, 95),
}


func _ready() -> void:
	var root := Node2D.new()
	add_child(root)
	var cols := 5
	var spacing := 124.0
	var rows := [214.0, 344.0]
	for i in range(POSES.size()):
		var pname: String = POSES[i]
		var tex: Texture2D = load("res://assets/hd/hero/%s.png" % pname)
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = true
		s.scale = Vector2(0.5, 0.5)
		var col := i % cols
		var row: float = rows[i / cols]
		s.position = Vector2(60 + col * spacing, row - 50.0)
		root.add_child(s)

		# canvas -> local offset, same maths as the player
		var c: Vector2 = HAND.get(pname, Vector2(110, 100))
		var local := Vector2((c.x - 110.0) * 0.5, (c.y - 100.0) * 0.5)
		var dot := ColorRect.new()
		dot.color = Color(1, 0.2, 0.8, 1)
		dot.size = Vector2(3, 3)
		dot.position = s.position + local - Vector2(1.5, 1.5)
		dot.z_index = 5
		root.add_child(dot)

		# the held weapon the game would draw there
		var w := Sprite2D.new()
		w.texture = load("res://assets/hd/weapons/bat.png")
		w.centered = false
		w.offset = Vector2(-w.texture.get_width() * 0.5, 0.0)
		w.scale = Vector2(0.5, 0.5)
		w.position = s.position + local
		w.rotation = 0.5
		root.add_child(w)

	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.preview/hand_check.png")
	get_tree().quit()

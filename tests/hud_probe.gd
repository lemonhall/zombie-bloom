extends Node
func _ready():
	var hud = load("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	await get_tree().physics_frame
	print("has show_boss: ", hud.has_method("show_boss"))
	print("boss_bar node: ", hud.get_node_or_null("Root/BossBar"))
	hud.show_boss("TEST", 0.5)
	await get_tree().physics_frame
	var bar = hud.get_node_or_null("Root/BossBar")
	print("visible: ", bar.visible if bar else "nil", " fill: ", bar.get_node("Fill").size if bar else "nil")
	get_tree().quit()
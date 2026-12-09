extends CanvasLayer
## Castle map screen: one cell per room, lit when visited, gold when current.

var castle: Node = null
var _panel: Control


func _ready() -> void:
	visible = false
	_panel = $Panel
	_panel.draw.connect(_draw_map)


func toggle() -> void:
	visible = not visible
	if visible:
		_panel.queue_redraw()


func refresh() -> void:
	if visible:
		_panel.queue_redraw()


func _draw_map() -> void:
	var cell := 42.0
	var origin := Vector2(190.0, 132.0)
	var font := ThemeDB.fallback_font

	_panel.draw_rect(Rect2(0, 0, 640, 360), Color(0.02, 0.03, 0.06, 0.82))
	_panel.draw_string(font, Vector2(origin.x, origin.y - 26), "THE CASTLE",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.9, 0.85, 0.7))

	for id: String in CastleData.ROOMS:
		var r: Dictionary = CastleData.ROOMS[id]
		var g: Vector2i = r["grid"]
		var rect := Rect2(origin + Vector2(g.x * cell, g.y * cell), Vector2(cell - 6, cell - 6))
		var seen: bool = castle != null and castle.visited.has(id)
		var col := Color(0.18, 0.22, 0.34, 0.95) if not seen else Color(0.34, 0.46, 0.62, 0.95)
		if castle != null and castle.current_id == id:
			col = Color(0.95, 0.78, 0.30, 0.95)
		_panel.draw_rect(rect, col)
		_panel.draw_rect(rect, Color(0.55, 0.62, 0.78, 0.85), false, 2.0)
		if seen:
			var label := String(r["name"])
			_panel.draw_string(font, rect.position + Vector2(4, 18), label.substr(0, 3),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.92, 0.95, 1.0))

	_panel.draw_string(font, Vector2(origin.x, origin.y + 116),
		"M / ESC TO CLOSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.74, 0.86))

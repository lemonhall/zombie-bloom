extends CanvasLayer
## Castle map screen: one cell per room of the 120-room castle, lit when visited,
## gold for the room you are standing in.

const CELL := 17.0
const ORIGIN := Vector2(172.0, 86.0)

const ZONE_COLOR := {
	"tower": Color(0.62, 0.52, 0.34),
	"upper": Color(0.56, 0.46, 0.60),
	"ground": Color(0.58, 0.54, 0.46),
	"crypt": Color(0.36, 0.46, 0.52),
	"abyss": Color(0.34, 0.28, 0.40),
}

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
	var font := ThemeDB.fallback_font
	_panel.draw_rect(Rect2(0, 0, 640, 360), Color(0.02, 0.03, 0.06, 0.88))
	var visited := 0
	for r in CastleMap.ROOMS:
		var g: Vector2i = r["grid"]
		var rect := Rect2(ORIGIN + Vector2(g.x * CELL, g.y * CELL), Vector2(CELL - 2, CELL - 2))
		var seen: bool = castle != null and castle.visited.has(String(r["id"]))
		var current: bool = castle != null and castle.current_id == String(r["id"])
		var col: Color = ZONE_COLOR.get(String(r["zone"]), Color(0.4, 0.4, 0.45))
		if seen:
			visited += 1
			col = col.lightened(0.28)
		else:
			col = col.darkened(0.55)
		if String(r["kind"]) == "boss":
			col = col.lerp(Color(0.75, 0.22, 0.26), 0.55 if seen else 0.28)
		elif String(r["kind"]) == "save":
			col = col.lerp(Color(0.30, 0.55, 0.78), 0.50 if seen else 0.24)
		if current:
			col = Color(0.96, 0.82, 0.32)
		_panel.draw_rect(rect, col)
		_panel.draw_rect(rect, Color(0.62, 0.68, 0.82, 0.55), false, 1.0)

	var cur := CastleMap.by_id(String(castle.current_id)) if castle != null else {}
	_panel.draw_string(font, Vector2(ORIGIN.x, 62), "THE CASTLE", HORIZONTAL_ALIGNMENT_LEFT, -1,
		18, Color(0.92, 0.86, 0.70))
	_panel.draw_string(font, Vector2(ORIGIN.x + 150, 62),
		"%d / %d ROOMS" % [visited, CastleMap.ROOMS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1,
		13, Color(0.66, 0.70, 0.84))
	if not cur.is_empty():
		_panel.draw_string(font, Vector2(ORIGIN.x, 336), String(cur["name"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.96, 0.92, 0.78))
		_panel.draw_string(font, Vector2(ORIGIN.x, 352), "M / ESC TO CLOSE",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.60, 0.64, 0.78))

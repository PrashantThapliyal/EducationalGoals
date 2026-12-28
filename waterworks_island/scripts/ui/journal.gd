class_name Journal
extends Control
## The Atlas: every pattern found so far, grouped by the place it was found.

signal closed

var _t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var b: IconButton = IconButton.make("close")
	b.pressed.connect(func() -> void: closed.emit())
	b.position = Vector2(24, 22)
	add_child(b)
	resized.connect(queue_redraw)


func _draw() -> void:
	var m := MeshPaint.new()
	m.quad(Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y), Color(0.08, 0.05, 0.14, 0.82), Color(0.08, 0.05, 0.14, 0.92), 0.0)
	var o: Vector2 = size * 0.5 + Vector2(0, 14)
	var r := Rect2(o - Vector2(560, 318), Vector2(1120, 636))
	m.rounded(r.grow(10), 20, Color("8a4a3c"), Color("5d2f35"))
	m.rounded(r, 12, Pal.PAPER, Pal.PAPER_LOW)
	m.line(o + Vector2(0, -318), o + Vector2(0, 318), 2, Color(0.4, 0.2, 0.1, 0.35))
	m.flush(self)
	var ids: Array = GameState.sites.keys().filter(func(id: String) -> bool: return not GameState.stages(id).is_empty())
	for i in ids.size():
		var id: String = ids[i]
		var c: Vector2 = o + Vector2(-280 + 560 * (i / 3), -304 + 210 * (i % 3))
		var n: int = GameState.done(id)
		Pal.centered(self, Pal.TITLE, GameState.sites[id]["name"] if n > 0 else "?", c + Vector2(0, 18), 25, Pal.TERRACOTTA.darkened(0.2) if n > 0 else Pal.STONE_MID)
		var lines: Array = GameState.stages(id).slice(0, n)
		var per_row: int = 1 if GameState.stages(id).size() <= 2 else 2
		var rows: int = ceili(GameState.stages(id).size() / float(per_row))
		for j in lines.size():
			var alone: bool = per_row == 1 or (j == lines.size() - 1 and j % 2 == 0)
			var line: Array = lines[j]["reveal"]
			var s: float = minf(42.0 if rows > 1 else 52.0, (520.0 if alone else 252.0) / Tokens.total_width(line, 1.0))
			Tokens.draw(self, line, c + Vector2(0 if alone else (-132 + 264 * (j % 2)), 74 + 84 * (j / per_row) + (24 if rows == 1 else 0)), s)

class_name IslandMap
extends Control
## The island from above. Shows where she is, what comes next and what is mended. Picking a place sends her there on foot.

signal picked(id: String)
signal sea_chart
signal closed

const SPAN := 76.0       # metres from the middle to the edge of the drawing

var island: Island
var rows: Array = []     # places in the order to mend them, and the boat

var _picture: ImageTexture
var _way: PackedVector2Array = []
var _over: String = ""
var _t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	rows = GameState.sites.keys()
	rows.append("boat")
	_picture = _draw_land()
	var goal: String = GameState.next_goal()
	if goal != "":
		_way = PackedVector2Array([island.pos])
		_way.append_array(island.terrain.route(island.pos, island.goal_spot(goal)))
	var b: IconButton = IconButton.make("close")
	b.pressed.connect(func() -> void: closed.emit())
	b.position = Vector2(24, 22)
	add_child(b)


## Dry land is straw coloured and watered land green, as it is outside.
func _draw_land() -> ImageTexture:
	var t: Terrain = island.terrain
	var from: int = int(t.half - SPAN)
	var n: int = int(SPAN * 2.0)
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	var wet: Array = island.site_at.keys().filter(func(id: String) -> bool: return id != "boat" and GameState.restored(id)).map(func(id: String) -> Vector2: return island.site_at[id])
	for z in n:
		for x in n:
			var i: int = (z + from) * t.n + x + from
			var h: float = t.heights[i]
			var c: Color
			if h < 0.0:
				c = Color("8fdbe0").lerp(Color("3d9fb4"), clampf(-h / 5.0, 0.0, 1.0))
			else:
				var p := Vector2(x - SPAN, z - SPAN)
				var green: bool = GameState.all_restored() or wet.any(func(o: Vector2) -> bool: return o.distance_to(p) < Island.BLOOM * 0.8)
				c = (Color("a9cc74") if green else Color("e3c384")).lerp(Color("5f9a5c") if green else Color("b58a5b"), clampf((h - 2.0) / 11.0, 0.0, 1.0))
				c = c.lerp(Color("f4dfae"), 1.0 - smoothstep(0.6, 1.8, h))
				c = c.lerp(Color("fbeecb"), t.wear[i] / 255.0 * 0.85)
				c = c.lightened(clampf((t.heights[i + 1] - t.heights[i - 1] + t.heights[i + t.n] - t.heights[i - t.n]) * 0.07, 0.0, 0.3)).darkened(clampf((t.heights[i - 1] - t.heights[i + 1] + t.heights[i - t.n] - t.heights[i + t.n]) * 0.07, 0.0, 0.3))
			img.set_pixel(x, z, c)
	img.resize(n * 4, n * 4, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(img)


func _sheet() -> Rect2:
	return Rect2(size * 0.5 - Vector2(500, 318) + Vector2(20, 0), Vector2(1000, 636))


func _land() -> Rect2:
	return Rect2(_sheet().position + Vector2(18, 18), Vector2(600, 600))


## Where a point of the island is on the map.
func spot(p: Vector2) -> Vector2:
	return _land().get_center() + p / SPAN * _land().size.x * 0.5


func row(i: int) -> Rect2:
	return Rect2(_sheet().position + Vector2(636, 76 + i * 60), Vector2(346, 54))


func _under(at: Vector2) -> String:
	for i in rows.size():
		if row(i).has_point(at) or at.distance_to(spot(island.site_at[rows[i]])) < 24.0:
			return rows[i]
	for id: String in island.items:
		if id == GameState.next_goal() and at.distance_to(spot(island.items[id])) < 24.0:
			return id
	return "chart" if _chart_button().has_point(at) else ""


func _chart_button() -> Rect2:
	return Rect2(_sheet().position + Vector2(636, 564), Vector2(346, 54))


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_over = _under(e.position)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		if _over == "chart":
			sea_chart.emit()
		elif _over != "":
			picked.emit(_over)
		elif not _sheet().grow(10).has_point(e.position):
			closed.emit()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var goal: String = GameState.next_goal()
	var s: Rect2 = _sheet()
	var m := MeshPaint.new()
	var texts: Array = []            # words, place, size, colour, from the left
	m.quad(Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y), Color(0.08, 0.05, 0.14, 0.72), Color(0.08, 0.05, 0.14, 0.84), 0.0)
	m.rounded(s.grow(10), 20, Color("8a4a3c"), Color("5d2f35"))
	m.rounded(s, 12, Pal.PAPER, Pal.PAPER_LOW)
	m.flush(self)
	draw_texture_rect(_picture, _land(), false)
	m = MeshPaint.new()
	var line: PackedVector2Array = []
	for p in _way:
		line.append(spot(p))
	if line.size() > 1:
		m.dashes(line, _t * 14.0, 13.0, 8.0, 7.0, Color(1, 1, 1, 0.9))
		m.dashes(line, _t * 14.0, 13.0, 8.0, 4.0, Color("1b74b0"))
	for i in rows.size():
		var id: String = rows[i]
		var o: Vector2 = spot(island.site_at[id])
		var r: Rect2 = row(i)
		var next: bool = id == goal
		var lit: bool = id == _over
		if next:
			m.arc(o, 23 + 3 * sin(_t * 4.0), 0, TAU, 4, Color("1b74b0"), 32)
		m.ellipse(o, Vector2(18, 18) * (1.15 if lit else 1.0), Pal.BRASS_DARK)
		m.ellipse(o, Vector2(15, 15) * (1.15 if lit else 1.0), Pal.PAPER, Pal.PAPER_LOW)
		Icons.draw(m, _icon(id), o, 9)
		m.rounded(r, 12, Color("cdebf2") if next else (Color("fff8e6") if lit else Color(1, 1, 1, 0.45)))
		Icons.draw(m, _icon(id), r.position + Vector2(28, 27), 13)
		var name_: String = "The Jetty" if id == "boat" else GameState.sites[id]["name"]
		var why: String = _why(id)
		if why == "" and id != "boat" and not GameState.stages(id).is_empty():
			why = "Mended" if GameState.restored(id) else "%d of %d puzzles" % [GameState.done(id), GameState.stages(id).size()]
		elif id == "garden" and why == "":
			why = "Build what you like"
		elif id == "boat":
			why = "Your boat"
		texts.append([name_, r.position + Vector2(56, 24), 21, Pal.INK, true])
		texts.append([("Next: " if next else "") + why, r.position + Vector2(56, 44), 17, Color("14608f") if next else Pal.STONE_DARK, true])
		texts.append([name_, o + Vector2(0, 31), 17, Pal.INK, false])
	if island.items.has(goal):
		var o: Vector2 = spot(island.items[goal])
		m.arc(o, 23 + 3 * sin(_t * 4.0), 0, TAU, 4, Color("1b74b0"), 32)
		m.ellipse(o, Vector2(18, 18), Color("1b74b0"))
		m.ellipse(o, Vector2(15, 15), Pal.PAPER, Pal.PAPER_LOW)
		Icons.draw(m, goal, o, 10)
		texts.append(["The " + goal, o + Vector2(0, 31), 17, Color("14608f"), false])
	# her: an arrow that points the way she faces
	var her: Vector2 = spot(island.pos)
	var f: Vector2 = Vector2.from_angle(PI * 0.5 - island.player.rotation.y)
	for k: float in [1.35, 1.0]:
		m.poly([her + f * 15 * k, her + (f.orthogonal() * 10 - f * 10) * k, her - f * 5 * k, her + (-f.orthogonal() * 10 - f * 10) * k], Color.WHITE if k > 1.0 else Pal.TERRACOTTA)
	texts.append(["You", her + Vector2(24 if her.x < _land().end.x - 40 else -24, -8), 18, Pal.TERRACOTTA.darkened(0.25), false])
	var b: Rect2 = _chart_button()
	m.rounded(b.grow(2), 14, Pal.BRASS, Pal.BRASS_DARK)
	m.rounded(b, 12, Color("fff8e6") if _over == "chart" else Pal.PAPER, Pal.PAPER_LOW)
	Icons.draw(m, "sail", b.position + Vector2(28, 27), 13)
	texts.append(["Sea chart: choose an island", b.position + Vector2(56, 34), 21, Pal.INK, true])
	m.flush(self)
	Pal.centered(self, Pal.TITLE, "Where to?", Vector2(s.position.x + 809, s.position.y + 42), 34, Pal.TERRACOTTA.darkened(0.2))
	for t: Array in texts:
		if t[4]:
			draw_string(Pal.BODY, t[1], t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2], t[3])
		else:
			var w: float = Pal.BODY.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2]).x
			var at: Vector2 = t[1] + Vector2(-w * 0.5, t[2] * 0.34)
			draw_string_outline(Pal.BODY, at, t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2], 6, Color(Pal.PAPER, 0.9))
			draw_string(Pal.BODY, at, t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2], t[3])


func _icon(id: String) -> String:
	if id == "boat":
		return "sail"
	if _why(id) != "":
		return "lock"
	if GameState.restored(id):
		return "check"
	return "fountain" if id == "garden" else "drop"


func _why(id: String) -> String:
	return "" if id == "boat" else GameState.why_locked(id)

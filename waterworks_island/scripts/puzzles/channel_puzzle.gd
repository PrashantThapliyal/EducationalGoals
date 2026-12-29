class_name ChannelPuzzle
extends PuzzleView
## Drag to dig channels, or tap along a row or column to dig straight there from the marked end. A fork shares water equally; streams that meet add up.

const PIECES: Array[String] = ["dig", "fountain", "flower", "mill", "rock"]

var net := FlowNetwork.new()
var lens := false

var _half := Vector2(56, 30)
var _origin := Vector2.ZERO
var _drag_from := Vector2i(-1, -1)
var _dragging := false
var _moved := false
var _undo: Array = []
var _levels: Dictionary = {}  # cell -> water height shown now
var _touched := false
var _hint_path: int = 0
var _shake: float = 0.0
var _was_ok: Dictionary = {}
var _piece: String = "dig"
var _palette: Dictionary = {}
var _tip := Vector2i(-1, -1)      # where a tap digs from


func _free() -> bool:
	return site["kind"] == "garden"


func _tools() -> Array[String]:
	var t: Array[String] = ["reset", "undo"]
	if not _free():
		t.append("hint")
	if GameState.has_lens():
		t.append("lens")
	return t


func _tool_pressed(k: String) -> void:
	match k:
		"undo":
			if not busy and not _undo.is_empty():
				_restore(_undo.pop_back())
		"reset":
			if not busy:
				_remember()
				for c: Vector2i in net.links.keys():
					net.remove_cell(c)
				if _free():
					net.basins.clear()
					net.blocked.clear()
				_after_change()
		"hint":
			ask_hint(5.0)
			_hint_path = _first_missing()
		"lens":
			lens = not lens
			_buttons["lens"].on = lens


func _load_stage() -> void:
	net = FlowNetwork.new()
	_undo.clear()
	_levels.clear()
	_was_ok.clear()
	_touched = false
	if _free():
		net.size = FlowNetwork.cell(site["grid"])
		net.source = FlowNetwork.cell(site["source"])
		_load_garden()
		net.compute()
		_make_palette()
	else:
		net.load_level(level())
	_tip = net.source
	var span: int = net.size.x + net.size.y
	var hw: float = minf(62.0, 830.0 / span)
	_half = Vector2(hw, hw * 0.55)
	_origin = Vector2(-(net.size.x - net.size.y) * 0.5 * _half.x, -(span - 2) * 0.5 * _half.y + (40 if not _free() else -18))
	queue_redraw()


func spot(c: Vector2, h: float = 0.0) -> Vector2:
	return _origin + Vector2((c.x - c.y) * _half.x, (c.x + c.y) * _half.y - h)


func cell_under(at: Vector2) -> Vector2i:
	var s: Vector2 = at - size * 0.5 - _origin
	var g := Vector2(s.x / _half.x + s.y / _half.y, s.y / _half.y - s.x / _half.x) * 0.5
	return Vector2i(g.round())


# --- input ---------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if busy:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var c: Vector2i = cell_under(e.position)
			if net.in_bounds(c):
				if _free() and _piece != "dig":
					_put_piece(c)
				else:
					_drag_from = c
					_dragging = true
					_moved = false
		else:
			if _dragging and not _moved:
				_tap(_drag_from)
			_dragging = false
	elif e is InputEventMouseMotion and _dragging:
		_drag_to(cell_under(e.position))


func _drag_to(target: Vector2i) -> void:
	var guard: int = 0
	while target != _drag_from and guard < 16:
		guard += 1
		var d: Vector2i = target - _drag_from
		var step := Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
		var next: Vector2i = _drag_from + step
		if not net.in_bounds(next):
			return
		_moved = true
		if net.has_link(next, _drag_from):
			_remember()
			if net.unlink(next, _drag_from):
				Sfx.dig()
				_after_change()
		elif not net.has_link(_drag_from, next):
			var before: Dictionary = net.snapshot()
			if not net.link(_drag_from, next):
				_shake = 0.3
				_dragging = false
				Sfx.nope()
				return
			_push(before)
			Sfx.dig()
			_after_change()
		_drag_from = next
		if not net.basins.has(next):
			_tip = next
		if net.basins.has(next):
			_dragging = false
			return


func _tap(c: Vector2i) -> void:
	if _tip != c and (net.has_channel(c) or c == net.source) and not net.basins.has(c):
		_tip = c  # first tap marks where to dig from, a second one fills the channel in
		Sfx.drop(1.1)
		return
	if not net.has_channel(c) and (c.x == _tip.x or c.y == _tip.y) and not net.blocked.has(c) and not (_free() and net.basins.has(c)):
		var steps: int = _undo.size()
		_drag_from = _tip
		_dragging = true
		_drag_to(c)
		_dragging = false
		if _undo.size() > steps + 1:
			_undo.resize(steps + 1)
		return
	if c == net.source or not (net.has_channel(c) or _free()):
		return
	_remember()
	var changed: bool = net.remove_cell(c)
	if _free() and (net.basins.erase(c) or net.blocked.erase(c)):
		changed = true
	if changed:
		Sfx.drop(0.8)
		_tip = net.source
		_after_change()


func _state() -> Array:
	return [net.snapshot(), net.basins.duplicate(), net.blocked.duplicate()]


func _remember() -> void:
	_undo.append(_state())


func _push(links_before: Dictionary) -> void:
	_undo.append([links_before, net.basins.duplicate(), net.blocked.duplicate()])


func _restore(s: Array) -> void:
	net.basins = s[1]
	net.blocked = s[2]
	net.restore(s[0])
	_after_change()


func _after_change() -> void:
	_touched = true
	net.compute()
	if _free():
		_save_garden()
		return
	for c: Vector2i in net.basins:
		var ok: bool = net.basin_ok(c)
		if ok and not _was_ok.get(c, false):
			Sfx.note(4 + _was_ok.size(), -8.0)
		_was_ok[c] = ok
	if net.is_solved():
		_dragging = false
		solved()


func _first_missing() -> int:
	var sol: Array = level()["solution"]
	for i in sol.size():
		for j in sol[i].size() - 1:
			if not net.has_link(FlowNetwork.cell(sol[i][j]), FlowNetwork.cell(sol[i][j + 1])):
				return i
	return 0


# --- water garden --------------------------------------------------------

func _make_palette() -> void:
	if not _palette.is_empty():
		return
	for k in PIECES:
		var b: IconButton = IconButton.make(k, 32)
		b.on = k == _piece
		b.pressed.connect(func() -> void:
			_piece = k
			for q: String in _palette:
				_palette[q].on = q == k)
		add_child(b)
		_palette[k] = b
	var place := func() -> void:
		for i in PIECES.size():
			_palette[PIECES[i]].position = Vector2(size.x * 0.5 + (i - 2.5) * 84.0 + 10, size.y - 88)
	resized.connect(place)
	place.call()


func _put_piece(c: Vector2i) -> void:
	if c == net.source:
		return
	_remember()
	if net.basins.has(c) or net.blocked.has(c):
		net.basins.erase(c)
		net.blocked.erase(c)
	else:
		for b: Vector2i in net.outs(c).duplicate():
			net.unlink(c, b)
		if _piece == "rock":
			net.remove_cell(c)
			net.blocked[c] = true
		else:
			net.basins[c] = {"piece": _piece}
	Sfx.drop()
	_after_change()


func _save_garden() -> void:
	var links: Array = []
	for a: Vector2i in net.links:
		for b: Vector2i in net.links[a]:
			links.append([a.x, a.y, b.x, b.y])
	var pieces: Array = []
	for c: Vector2i in net.basins:
		pieces.append([c.x, c.y, net.basins[c]["piece"]])
	for c: Vector2i in net.blocked:
		pieces.append([c.x, c.y, "rock"])
	GameState.garden = {"links": links, "pieces": pieces}
	GameState.save()


func _load_garden() -> void:
	for p: Array in GameState.garden.get("pieces", [[4, 0, "flower"], [6, 2, "fountain"], [4, 4, "mill"]]):
		var c := Vector2i(int(p[0]), int(p[1]))
		if p[2] == "rock":
			net.blocked[c] = true
		else:
			net.basins[c] = {"piece": p[2]}
	for l: Array in GameState.garden.get("links", []):
		net.link(Vector2i(int(l[0]), int(l[1])), Vector2i(int(l[2]), int(l[3])))


# --- drawing -------------------------------------------------------------

func _animate(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta)
	_jolt = Vector2(sin(_shake * 60.0) * _shake * 14.0, 0)
	var wet: float = 0.0
	for c: Vector2i in net.basins:
		var goal: float = Frac.to_f(net.flow_at(c))
		_levels[c] = lerpf(_levels.get(c, 0.0), goal, 1.0 - exp(-delta * 4.0))
		wet = maxf(wet, goal)
	Sfx.water_level(0.25 + wet * 0.6)


func _paint_board() -> void:
	var m := MeshPaint.new()
	var labels: Array = []
	_paint_ground(m)
	_paint_channels(m)
	var texts: Array = []
	_paint_objects(m, labels, texts)
	if lens:
		_lens_labels(labels)
	if not busy:
		if not _free():
			_paint_tip(m)
		if show_hint > 0.0 and hint_step == 1 and _touched:
			_too_much_or_little(m)
		elif show_hint > 0.0:
			_ghost(m, level()["solution"][_hint_path])
		elif not _touched and not _free() and (site["id"] == "spring" and stage < 2):
			_ghost(m, level()["solution"][stage if int(_t / 5.0) % 2 == 1 and stage == 1 else 0])
	for l: Array in labels:
		var c: Vector2 = l[0]
		m.rounded(Rect2(c - Vector2(14, 16), Vector2(28, 32)), 7, Pal.PAPER, Pal.PAPER_LOW)
		if (l[1] as Vector2i).y > 1:
			m.line(c + Vector2(-7, 0), c + Vector2(7, 0), 1.6, Pal.INK)
	m.flush(_board)
	for a: Array in texts:
		Pal.centered(_board, Pal.BODY, a[0], a[1], a[2], Pal.INK)
	for l: Array in labels:
		var f: Vector2i = l[1]
		if f.y > 1:
			Pal.centered(_board, Pal.BODY, str(f.x), l[0] + Vector2(0, -7.5), 16, Pal.INK)
			Pal.centered(_board, Pal.BODY, str(f.y), l[0] + Vector2(0, 8.5), 16, Pal.INK)
		else:
			Pal.centered(_board, Pal.BODY, str(f.x), l[0], 20, Pal.INK)


func _corners(x0: float, y0: float, x1: float, y1: float, h: float = 0.0) -> PackedVector2Array:
	return [spot(Vector2(x0, y0), h), spot(Vector2(x1, y0), h), spot(Vector2(x1, y1), h), spot(Vector2(x0, y1), h)]


func _paint_ground(m: MeshPaint) -> void:
	var w: float = net.size.x - 0.5
	var h: float = net.size.y - 0.5
	m.glow(spot(Vector2(w * 0.5, h * 0.5)) + Vector2(20, 70), Vector2((w + h) * _half.x * 0.66, (w + h) * _half.y * 0.8), Color(0.05, 0.0, 0.1, 0.6), 36)
	var rim: PackedVector2Array = _corners(-0.72, -0.72, w + 0.22, h + 0.22)
	var deep := Vector2(0, 46)
	m.quad(rim[3], rim[2], rim[2] + deep, rim[3] + deep, Pal.STONE_MID, Pal.EARTH_DARK)
	m.quad(rim[2], rim[1], rim[1] + deep, rim[2] + deep, Pal.STONE_DARK, Pal.EARTH_DARK.darkened(0.35))
	m.poly_grad(rim, [Pal.STONE.lightened(0.25), Pal.STONE.lightened(0.1), Pal.STONE, Pal.STONE.lightened(0.12)])
	var lush: float = 0.0
	if _free():
		lush = 0.9
	else:
		for c: Vector2i in net.basins:
			lush += (1.0 if net.basin_ok(c) else 0.0) / net.basins.size()
	for y in net.size.y:
		for x in net.size.x:
			var v: float = float((x * 7 + y * 13) % 5) * 0.018
			var g: Color = Pal.DRY.lerp(Pal.LUSH, 0.25 + lush * 0.6).lightened(v)
			if (x + y) % 2 == 0:
				g = g.darkened(0.045)
			var p: PackedVector2Array = _corners(x - 0.5, y - 0.5, x + 0.5, y + 0.5)
			m.poly_grad(p, [g.lightened(0.1), g, g.darkened(0.06), g.lightened(0.03)], 0.0)
			var o: Vector2 = spot(Vector2(x - 0.28 + 0.1 * (y % 3), y + 0.3))
			m.line(o, o + Vector2(-2, -6), 1.6, g.darkened(0.2))
			m.line(o, o + Vector2(3, -5), 1.6, g.darkened(0.12))


func _paint_channels(m: MeshPaint) -> void:
	var k: float = _half.x / 56.0
	for pass_id in 3:
		for a: Vector2i in net.links:
			for b: Vector2i in net.outs(a):
				var p: PackedVector2Array = [spot(Vector2(a)), spot(Vector2(b))]
				match pass_id:
					0:
						var stone: Color = Pal.STONE_DARK.lightened(0.2) if net.locked.has(a) else Pal.EARTH_DARK
						m.stroke([p[0] + Vector2(0, 2), p[1] + Vector2(0, 2)], 34 * k, stone.lightened(0.12))
					1:
						m.stroke(p, 28 * k, Pal.EARTH_DARK.darkened(0.25))
					2:
						var f: float = Frac.to_f(net.link_flow(a))
						if f > 0.0:
							m.stroke(p, (5.0 + 20.0 * f) * k, Pal.WATER_DARK.lerp(Pal.WATER, 0.75))
	for a: Vector2i in net.links:
		var f: float = Frac.to_f(net.link_flow(a))
		if f <= 0.0:
			continue
		for b: Vector2i in net.outs(a):
			var p: PackedVector2Array = [spot(Vector2(a)), spot(Vector2(b))]
			var lanes: int = clampi(int(ceil(f * 4.0)), 1, 4)
			var side: Vector2 = (p[1] - p[0]).normalized().orthogonal()
			for i in lanes:
				var off: Vector2 = side * (i - (lanes - 1) * 0.5) * 5.0 * k
				m.dashes([p[0] + off, p[1] + off], _t * 62.0 + i * 11.0, 26, 9, 2.2, Color(Pal.WATER_LIGHT, 0.9))
	# water that reaches a dead end soaks away
	for c: Vector2i in net.flow:
		if c != net.source and net.outs(c).is_empty() and not net.basins.has(c):
			var r: float = 0.35 + 0.65 * Frac.to_f(net.flow_at(c))
			var o: Vector2 = spot(Vector2(c))
			m.ellipse(o, Vector2(40, 21) * r * k, Color(Pal.WATER, 0.75), Color(Pal.WATER_DARK, 0.75))
			for i in 3:
				var q: float = fmod(_t * 0.9 + i / 3.0, 1.0)
				m.ellipse(o + Vector2(cos(i * 2.1) * 22, sin(i * 2.1) * 10 - 20 * q * (1 - q)) * r, Vector2(2.4, 2.8), Color(Pal.WATER_LIGHT, 1.0 - q), Color(0, 0, 0, -1), 8)


func _paint_objects(m: MeshPaint, labels: Array, texts: Array) -> void:
	for sum in net.size.x + net.size.y - 1:
		for x in net.size.x:
			var c := Vector2i(x, sum - x)
			if not net.in_bounds(c):
				continue
			if c == net.source:
				_paint_source(m, spot(Vector2(c)))
				if not _free() and level().has("amount"):
					_plaque(m, texts, spot(Vector2(c)) + Vector2(0, -72), str(int(level()["amount"])), false)
			elif net.blocked.has(c):
				_paint_rock(m, spot(Vector2(c)), x * 3 + c.y)
			elif net.basins.has(c):
				if _free():
					_paint_piece(m, c)
				else:
					_paint_basin(m, texts, c)
				if lens and net.flow_at(c).x > 0:
					labels.append([spot(Vector2(c)) + Vector2(0, 34), net.flow_at(c)])


func _paint_source(m: MeshPaint, o: Vector2) -> void:
	Iso.shadow(m, o, 34)
	Iso.cylinder(m, o + Vector2(0, 6), 34, 20, Pal.STONE)
	m.ellipse(o + Vector2(0, -14), Vector2(28, 14), Pal.WATER_LIGHT, Pal.WATER)
	for i in 3:
		var q: float = fmod(_t * 0.7 + i / 3.0, 1.0)
		m.arc(o + Vector2(0, -14), 3 + 15 * q, 0, TAU, 1.4, Color(1, 1, 1, 0.7 * (1.0 - q)), 18)
	Icons.drop(m, o + Vector2(0, -36 + sin(_t * 2.0) * 3.0), 17, Pal.WATER_LIGHT, Pal.WATER)


func _paint_rock(m: MeshPaint, o: Vector2, v: int) -> void:
	Iso.shadow(m, o, 26)
	var c := Color("9d857b")
	var s: float = 1.45 + 0.12 * (v % 4)
	m.poly_grad([o + Vector2(-18, 1) * s, o + Vector2(-13, -12) * s, o + Vector2(-2, -21) * s, o + Vector2(3, -6) * s, o + Vector2(-2, 7) * s], [c.darkened(0.05), c.lightened(0.25), c.lightened(0.34), c, c.darkened(0.15)])
	m.poly_grad([o + Vector2(-2, -21) * s, o + Vector2(11, -14) * s, o + Vector2(18, 0) * s, o + Vector2(9, 6) * s, o + Vector2(-2, 7) * s, o + Vector2(3, -6) * s], [c.lightened(0.2), c.darkened(0.12), c.darkened(0.42), c.darkened(0.46), c.darkened(0.35), c.darkened(0.1)])
	m.ellipse(o + Vector2(-6, -15) * s, Vector2(7, 3) * s, Color("86ad4c"))


## A glass-fronted cistern. The brass band marks the water it needs.
func _paint_basin(m: MeshPaint, texts: Array, c: Vector2i) -> void:
	var data: Dictionary = net.basins[c]
	var o: Vector2 = spot(Vector2(c)) + Vector2(0, 4)
	var need: float = Frac.to_f(Frac.parse(data["need"]))
	var level_now: float = _levels.get(c, 0.0)
	var ok: bool = net.basin_ok(c)
	var homes: int = int(data.get("homes", 0))
	const H := 92.0
	const R := 27.0
	Iso.shadow(m, o, 36, 0.4)
	if ok:
		m.glow(o + Vector2(0, -H * 0.5), Vector2(78, 92), Color(1.0, 0.9, 0.5, 0.4 + 0.1 * sin(_t * 4.0)))
	Iso.cylinder(m, o, R + 5, 9, Pal.STONE_MID)
	var b: Vector2 = o + Vector2(0, -9)
	m.quad(b + Vector2(-R, -H), b + Vector2(R, -H), b + Vector2(R, 0), b + Vector2(-R, 0), Color(0.12, 0.1, 0.2, 0.42), Color(0.08, 0.06, 0.16, 0.62))
	m.ellipse(b, Vector2(R, R * 0.5), Color(0.08, 0.06, 0.16, 0.7))
	var y: float = H * clampf(level_now, 0.0, 1.0)
	if y > 0.5:
		m.pie(b, Vector2(R, R * 0.5), 0, PI, Pal.WATER_DARK)
		m.quad(b + Vector2(-R, -y), b + Vector2(R, -y), b + Vector2(R, 0), b + Vector2(-R, 0), Pal.WATER, Pal.WATER_DARK, 0.4)
		m.ellipse(b + Vector2(0, -y), Vector2(R, R * 0.5), Pal.WATER_LIGHT, Pal.WATER.lightened(0.2))
		if level_now > need + 0.01 and homes == 0:
			for i in 4:
				var q: float = fmod(_t * 1.3 + i * 0.25, 1.0)
				m.ellipse(b + Vector2((R + 4 + 10 * q) * (1 if i % 2 else -1), -y + 60 * q * q), Vector2(3, 4), Color(Pal.WATER_LIGHT, 1.0 - q), Color(0, 0, 0, -1), 8)
	if homes == 0 and not data.has("label"):
		var by: float = -H * need
		var band: Color = Color("ffe27a") if ok else Pal.BRASS
		m.quad(b + Vector2(-R - 3, by - 3.5), b + Vector2(R + 3, by - 3.5), b + Vector2(R + 3, by + 3.5), b + Vector2(-R - 3, by + 3.5), band.lightened(0.25), band.darkened(0.2))
		m.poly([b + Vector2(-R - 14, by - 8), b + Vector2(-R - 3, by), b + Vector2(-R - 14, by + 8)], band)
		m.poly([b + Vector2(R + 14, by - 8), b + Vector2(R + 3, by), b + Vector2(R + 14, by + 8)], band)
	m.quad(b + Vector2(-R * 0.72, -H + 6), b + Vector2(-R * 0.46, -H + 6), b + Vector2(-R * 0.46, -8), b + Vector2(-R * 0.72, -8), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.1))
	var lid: Vector2 = b + Vector2(0, -H)
	Iso.cylinder(m, lid + Vector2(0, 3), R + 4, 7, Pal.STONE)
	if homes > 0:
		# Every home needs the same amount, so light depends on water per home.
		var fair: float = clampf(1.0 - absf(level_now - need) * 7.0, 0.0, 1.0) if not ok else 1.0
		for i in homes:
			Tokens.home(m, lid + Vector2((i - (homes - 1) * 0.5) * 34.0, -24), 34, fair if ok else fair * 0.5)
	else:
		if data.has("label"):
			_plaque(m, texts, b + Vector2(0, -26), data["label"], ok)
		var open: float = clampf(1.0 - absf(level_now - need) / need, 0.0, 1.0) * (1.0 if ok else 0.55)
		for i in 3:
			Icons.flower(m, lid + Vector2((i - 1) * 14, -5 + absf(i - 1) * 2), 30 - absf(i - 1) * 7, open, [Color("f2b23d"), Color("e8568b"), Color("8c6ad6")][i])


func _paint_piece(m: MeshPaint, c: Vector2i) -> void:
	var o: Vector2 = spot(Vector2(c))
	var f: float = _levels.get(c, 0.0)
	var root: float = sqrt(f)
	Iso.shadow(m, o, 28)
	match net.basins[c]["piece"]:
		"fountain":
			Iso.cylinder(m, o + Vector2(0, 5), 30, 13, Pal.STONE)
			m.ellipse(o + Vector2(0, -8), Vector2(25, 12), Pal.WATER_LIGHT if f > 0 else Pal.EARTH, Pal.WATER if f > 0 else Pal.EARTH_DARK)
			Iso.cylinder(m, o + Vector2(0, -7), 5, 15, Pal.STONE)
			if f > 0.0:
				for i in 16:
					var a: float = TAU * i / 16.0
					var q: float = fmod(_t * 0.9 + i * 0.29, 1.0)
					m.ellipse(o + Vector2(cos(a) * 22 * q, -22 - root * 150 * q * (1.0 - q) * 1.6 + 14 * q + sin(a) * 9 * q), Vector2(2.6, 3.4), Color(Pal.WATER_LIGHT, 0.95), Color(0, 0, 0, -1), 8)
		"flower":
			m.ellipse(o, Vector2(32, 16), Pal.EARTH, Pal.EARTH_DARK)
			for i in 7:
				var a: float = TAU * i / 7.0 + 0.4
				Icons.flower(m, o + Vector2(cos(a) * 20, sin(a) * 9), 14 + 48 * root * (0.8 + 0.2 * (i % 2)), minf(1.0, 0.1 + root * 1.3), [Color("e8568b"), Color("f2b23d"), Color("8c6ad6"), Color("f4efe2")][i % 4])
		"mill":
			Iso.box(m, o + Vector2(0, 3), 0.34, 0.34, 40, Color("f0dcb6"))
			Iso.gable(m, o + Vector2(0, -37), 0.44, 0.44, 20, Pal.TERRACOTTA)
			Icons.gear(m, o + Vector2(-16, -12), 18, 8, _t * f * 0.9, Color("9b6440"))


func _lens_labels(labels: Array) -> void:
	for a: Vector2i in net.links:
		if net.link_flow(a).x == 0:
			continue
		var fork: bool = net.outs(a).size() > 1
		var meets: bool = net.incoming(a).size() > 1
		if not fork and not meets:
			continue
		for b: Vector2i in net.outs(a):
			labels.append([spot((Vector2(a) + Vector2(b)) * 0.5), net.link_flow(a)])


## What a cistern asks for, written: a percentage or an amount.
func _plaque(m: MeshPaint, texts: Array, at: Vector2, text: String, ok: bool) -> void:
	var w: float = 24.0 + text.length() * 10.5
	m.rounded(Rect2(at - Vector2(w * 0.5 + 3, 17), Vector2(w + 6, 34)), 11, Color("ffe27a") if ok else Pal.BRASS, Pal.BRASS_DARK)
	m.rounded(Rect2(at - Vector2(w * 0.5, 14), Vector2(w, 28)), 9, Pal.PAPER, Pal.PAPER_LOW)
	texts.append([text, at, 23])


func _paint_tip(m: MeshPaint) -> void:
	var o: Vector2 = spot(Vector2(_tip))
	var r: float = 15.0 + 3.0 * sin(_t * 4.0)
	var ring := PackedVector2Array()
	for i in 25:
		ring.append(o + Vector2(cos(TAU * i / 24.0) * r, sin(TAU * i / 24.0) * r * 0.55))
	m.stroke(ring, 3.0, Color(1, 0.97, 0.8, 0.85))


## The first hint only says which cisterns have too much and which too little.
func _too_much_or_little(m: MeshPaint) -> void:
	for c: Vector2i in net.basins:
		if net.basin_ok(c):
			continue
		var more: bool = Frac.to_f(net.flow_at(c)) < Frac.to_f(Frac.parse(net.basins[c]["need"]))
		var o: Vector2 = spot(Vector2(c)) + Vector2(0, -142 + sin(_t * 5.0) * 4.0)
		m.ellipse(o, Vector2(21, 21), Pal.BRASS)
		m.ellipse(o, Vector2(18, 18), Pal.PAPER, Pal.PAPER_LOW)
		Icons.draw(m, "plus" if more else "minus", o, 13)


func _ghost(m: MeshPaint, path: Array) -> void:
	var k: float = fmod(_t, 2.6) / 2.0 * (path.size() - 1)
	var line := PackedVector2Array()
	for i in path.size():
		if i <= k:
			line.append(spot(Vector2(FlowNetwork.cell(path[i]))))
	var i0: int = mini(int(k), path.size() - 1)
	var i1: int = mini(i0 + 1, path.size() - 1)
	var tip: Vector2 = spot(Vector2(FlowNetwork.cell(path[i0]))).lerp(spot(Vector2(FlowNetwork.cell(path[i1]))), minf(1.0, k - i0))
	line.append(tip)
	m.stroke(line, 9, Color(1, 0.97, 0.8, 0.5))
	ghost_hand(m, tip)

class_name ChannelPuzzle
extends PuzzleView
## Drag to dig channels, or tap along a row or column to dig straight there from the marked end. A fork shares water equally; streams that meet add up.

const PIECES: Array[String] = ["dig", "fountain", "flower", "mill", "rock"]

var net := FlowNetwork.new()
var lens := false

var bed: ChannelBed
var _asked := Vector2i(-1, -1)    # the cistern whose level is guessed before the water comes
var _play: IconButton
var _drag_from := Vector2i(-1, -1)
var _dragging := false
var _moved := false
var _undo: Array = []
var _touched := false
var _hint_path: int = 0
var _shake: float = 0.0
var _was_ok: Dictionary = {}
var _piece: String = "dig"
var _palette: Dictionary = {}
var _tip := Vector2i(-1, -1)      # where a tap digs from
var _rise: int = 0                # digging on without a pause climbs a scale
var _dug: float = 0.0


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
	bed = island.beds[site["id"]]
	net = FlowNetwork.new()
	_undo.clear()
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
	island.show_bed(site["id"], net)
	_tip = net.source
	_asked = Vector2i(-1, -1)
	for c: Vector2i in net.basins:
		if net.basins[c].has("ask"):
			_asked = c
	bed.gate = _asked.x < 0
	_play.visible = false
	for k: String in ["reset", "undo", "hint"]:
		if _buttons.has(k):
			_buttons[k].visible = _asked.x < 0
	var span: float = maxf(net.size.x * 0.62, net.size.y)
	var mid: Vector3 = bed.spot(Vector2(net.size - Vector2i.ONE) * 0.5)
	island.view(mid + Vector3(0, 0.35, 0.1), mid + Vector3(0, 1.85 * span + 0.6, 1.25 * span + 0.8))
	_work_at(net.source)


func _ready() -> void:
	_play = IconButton.make("play", 34)
	_play.pressed.connect(_open_gate)
	super()
	add_child(_play)


func _leave() -> void:
	bed.gate = true


## She works from the far side of the cell, so she never hides it.
func _work_at(c: Vector2i) -> void:
	island.errand_pose = "kneel" if _asked.x < 0 else ""
	island.errand = bed.spot(Vector2(c) + Vector2(0.15, -0.8))
	island.errand_look = bed.spot(Vector2(c))


func cell_under(at: Vector2) -> Vector2i:
	return Vector2i(bed.cell_at(on_plane(at, bed.global_position.y + ChannelBed.HIGH)).round())


## Screen point above a cell, `up` metres high.
func over(c: Vector2, up: float = 0.0) -> Vector2:
	return px(bed.spot(c, up))


# --- input ---------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if busy:
		return
	if _asked.x >= 0:
		_guess(e)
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


## The channel is dug already. She marks how high the water will come, then opens the gate to see.
func _guess(e: InputEvent) -> void:
	if bed.gate:
		return
	var press: bool = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed
	if e is InputEventMouseButton and not e.pressed:
		_dragging = false
	var foot: Vector2 = over(Vector2(_asked), 0.16)
	var head: Vector2 = over(Vector2(_asked), 0.16 + ChannelBed.GLASS)
	if press and absf(e.position.x - foot.x) < 90 and e.position.y < foot.y + 50 and e.position.y > head.y - 60:
		_dragging = true
	if _dragging and (press or e is InputEventMouseMotion):
		var k: float = clampf(roundf((foot.y - e.position.y) / (foot.y - head.y) * 8.0) / 8.0, 0.125, 1.0)
		if bed.guess.get(_asked, 0.0) != k:
			bed.guess[_asked] = k
			Sfx.note(int(k * 8.0), -12.0)
		_touched = true
		_play.visible = true


func _open_gate() -> void:
	_play.visible = false
	bed.gate = true
	Sfx.dig()
	while not bed.settled():
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	if is_inside_tree():
		solved()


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
				_tip = next
				_after_change()
		elif not net.has_link(_drag_from, next):
			var before: Dictionary = net.snapshot()
			if not net.link(_drag_from, next):
				_shake = 0.3
				_dragging = false
				Sfx.nope()
				return
			_push(before)
			_rise = _rise + 1 if _t - _dug < 0.6 else 0
			_dug = _t
			Sfx.dig()
			Sfx.note(mini(_rise, 8), -20.0)
			if not net.basins.has(next):
				_tip = next
			_after_change()
		_drag_from = next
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
	if _tip != net.source and not net.has_channel(_tip):
		_tip = net.source
	_after_change()


func _after_change() -> void:
	_touched = true
	net.compute()
	bed.refresh(_tip)
	_work_at(_tip)
	if _free():
		bed.refresh_things()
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
# Only what the island cannot show by itself: marks, numbers and hints.

func _animate(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta)
	island.camera.h_offset = sin(_shake * 60.0) * _shake * 0.2
	var wet: float = 0.0
	for c: Vector2i in net.basins:
		wet = maxf(wet, bed.levels.get(c, 0.0))
	Sfx.water_level(0.25 + wet * 0.6)
	_play.position = Vector2(size.x * 0.5 - 34, size.y - 118)


func _paint_board() -> void:
	var m := MeshPaint.new()
	var labels: Array = []
	var texts: Array = []
	if _reveal < 0.5:
		_paint_plaques(m, texts)
	if lens and _asked.x < 0:
		_lens_labels(labels)
	if _asked.x >= 0:
		_paint_guess(m)
	elif not busy:
		if not _free():
			_paint_tip(m)
		if show_hint > 0.0 and hint_step == 1 and _touched:
			_too_much_or_little(m)
		elif show_hint > 0.0:
			_ghost(m, level()["solution"][_hint_path])
		elif not _touched and not _free() and site["id"] == "spring" and GameState.run == "story":
			var sol: Array = level()["solution"]
			_ghost(m, sol[int(_t / 3.0) % sol.size()])
	if _free():
		_paint_spray(m)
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


func _paint_plaques(m: MeshPaint, texts: Array) -> void:
	if not _free() and level().has("amount"):
		_plaque(m, texts, over(Vector2(net.source), 1.1), str(int(level()["amount"])), false)
	for c: Vector2i in net.basins:
		if net.basins[c].has("label"):
			_plaque(m, texts, over(Vector2(c), 0.55), net.basins[c]["label"], net.basin_ok(c))
		var need: float = Frac.to_f(Frac.parse(net.basins[c].get("need", "1/1")))
		if not net.basins[c].has("homes") and not net.basins[c].has("ask") and bed.levels.get(c, 0.0) > need + 0.03:
			var top: Vector3 = bed.spot(Vector2(c), 0.16 + ChannelBed.GLASS * bed.levels[c])  # it spills over
			for i in 6:
				var q: float = fmod(_t * 1.2 + i / 6.0, 1.0)
				m.ellipse(px(top + Vector3((0.4 + 0.25 * q) * (1 if i % 2 else -1), -1.0 * q * q, 0.1)), Vector2(4, 5), Color(Pal.WATER_LIGHT, 1.0 - q), Color(0, 0, 0, -1), 8)


func _paint_guess(m: MeshPaint) -> void:
	var c := Vector2(_asked)
	if bed.gate:
		if bed.settled():  # how far the guess was from the water
			var up: float = 0.16 + ChannelBed.GLASS * float(bed.guess[_asked])
			var right: bool = absf(float(bed.guess[_asked]) - bed.levels[_asked]) < 0.03
			Icons.draw(m, "heart" if right else "drop", over(c, up) + Vector2(62, 0), 15 + 2 * sin(_t * 5.0), Pal.TERRACOTTA if right else Pal.WATER)
		return
	if not _touched:
		ghost_hand(m, over(c, 0.16 + ChannelBed.GLASS * (0.5 + 0.4 * sin(_t * 1.8))) + Vector2(20, 0))
	else:
		var o: Vector2 = over(c, 0.16 + ChannelBed.GLASS * float(bed.guess[_asked]))
		for s: float in [-1.0, 1.0]:
			m.poly([o + Vector2(64, s * 10), o + Vector2(82, s * 10), o + Vector2(73, s * 24)], Pal.PAPER)


func _paint_spray(m: MeshPaint) -> void:
	for c: Vector2i in net.basins:
		if net.basins[c]["piece"] != "fountain" or bed.levels.get(c, 0.0) < 0.02:
			continue
		var o: Vector3 = bed.spot(Vector2(c), 0.5)
		for i in 18:
			var a: float = TAU * i / 18.0
			var q: float = fmod(_t * 0.9 + i * 0.29, 1.0)
			m.ellipse(px(o + Vector3(cos(a) * 0.4 * q, sqrt(bed.levels[c]) * 7.0 * q * (1.0 - q) - 0.2 * q, sin(a) * 0.4 * q)), Vector2(3, 4), Color(Pal.WATER_LIGHT, 0.95), Color(0, 0, 0, -1), 8)


func _lens_labels(labels: Array) -> void:
	for c: Vector2i in net.basins:
		if net.flow_at(c).x > 0:
			labels.append([over(Vector2(c), 0.0) + Vector2(0, 26), net.flow_at(c)])
	for a: Vector2i in net.links:
		if net.link_flow(a).x == 0:
			continue
		if net.outs(a).size() < 2 and net.incoming(a).size() < 2:
			continue
		for b: Vector2i in net.outs(a):
			labels.append([over((Vector2(a) + Vector2(b)) * 0.5), net.link_flow(a)])


## What a cistern asks for, written: a percentage or an amount.
func _plaque(m: MeshPaint, texts: Array, at: Vector2, text: String, ok: bool) -> void:
	var w: float = 24.0 + text.length() * 10.5
	m.rounded(Rect2(at - Vector2(w * 0.5 + 3, 17), Vector2(w + 6, 34)), 11, Color("ffe27a") if ok else Pal.BRASS, Pal.BRASS_DARK)
	m.rounded(Rect2(at - Vector2(w * 0.5, 14), Vector2(w, 28)), 9, Pal.PAPER, Pal.PAPER_LOW)
	texts.append([text, at, 23])


func _paint_tip(m: MeshPaint) -> void:
	var r: float = 0.3 + 0.05 * sin(_t * 4.0)
	var ring := PackedVector2Array()
	for i in 25:
		ring.append(over(Vector2(_tip) + Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)) * r, 0.02))
	m.stroke(ring, 3.5, Color(1, 0.97, 0.8, 0.95))


## The first hint only says which cisterns have too much and which too little.
func _too_much_or_little(m: MeshPaint) -> void:
	for c: Vector2i in net.basins:
		if net.basin_ok(c):
			continue
		var more: bool = Frac.to_f(net.flow_at(c)) < Frac.to_f(Frac.parse(net.basins[c]["need"]))
		var o: Vector2 = over(Vector2(c), 2.3) + Vector2(0, sin(_t * 5.0) * 4.0)
		m.ellipse(o, Vector2(21, 21), Pal.BRASS)
		m.ellipse(o, Vector2(18, 18), Pal.PAPER, Pal.PAPER_LOW)
		Icons.draw(m, "plus" if more else "minus", o, 13)


func _ghost(m: MeshPaint, path: Array) -> void:
	var k: float = fmod(_t, 3.0) / 2.4 * (path.size() - 1)
	var line := PackedVector2Array()
	for i in path.size():
		if i <= k:
			line.append(over(Vector2(FlowNetwork.cell(path[i]))))
	var i0: int = mini(int(k), path.size() - 1)
	var i1: int = mini(i0 + 1, path.size() - 1)
	var tip: Vector2 = over(Vector2(FlowNetwork.cell(path[i0])).lerp(Vector2(FlowNetwork.cell(path[i1])), minf(1.0, k - i0)))
	line.append(tip)
	m.stroke(line, 11, Color(1, 0.97, 0.8, 0.55))
	ghost_hand(m, tip)

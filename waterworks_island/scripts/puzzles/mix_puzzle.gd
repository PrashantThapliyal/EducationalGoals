class_name MixPuzzle
extends PuzzleView
## Pour scoops of hot and cold (hold to keep pouring) until the bath is exactly as warm as the sample.

const TUB := Vector2(70, 60)

var mix := MixModel.new()
var _shown: float = 0.0
var _color := Pal.COLD
var _streams: Array = []  # falling scoops: [is_hot, age]
var _touched := false
var _late: Array = []              # pictures drawn over the rest: [tokens, place, size]
var _holding: int = -1             # urn held down: 0 hot, 1 cold
var _hold_wait: float = 0.0


func _tools() -> Array[String]:
	return ["reset", "undo", "hint"]


func _load_stage() -> void:
	mix = MixModel.new()
	mix.load_level(level())
	_streams.clear()
	_touched = false


func _tool_pressed(k: String) -> void:
	if busy:
		return
	match k:
		"reset":
			mix.reset()
			Sfx.drop(0.6)
		"undo":
			if mix.undo():
				Sfx.drop(0.7)
				_check()
		"hint":
			ask_hint(6.0)


func _urn(is_hot: bool) -> Vector2:
	return Vector2(-190 if is_hot else 330, 30)


func _drop_spot(is_hot: bool, i: int) -> Vector2:
	var per_row: int = 5
	var side: float = -1.0 if is_hot else 1.0
	return TUB + Vector2(side * (26 + (i % per_row) * 29), 176 + (i / per_row) * 33)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed:
		_holding = -1
	if busy or not (e is InputEventMouseButton) or e.button_index != MOUSE_BUTTON_LEFT or not e.pressed:
		return
	var p: Vector2 = e.position - size * 0.5
	for is_hot: bool in [true, false]:
		if Rect2(_urn(is_hot) + Vector2(-72, -150), Vector2(144, 220)).has_point(p):
			pour(is_hot)
			_holding = 0 if is_hot else 1
			_hold_wait = 0.32
			return
		var n: int = mix.hot if is_hot else mix.cold
		for i in n:
			if p.distance_to(_drop_spot(is_hot, i)) < 16:
				if mix.take(is_hot):
					Sfx.drop(0.7)
					_check()
				return


func pour(is_hot: bool) -> void:
	_touched = true
	if not mix.pour(is_hot):
		Sfx.nope()
		return
	_streams.append([is_hot, 0.0])
	Sfx.drop(0.95 if is_hot else 1.25)
	_check()


func _check() -> void:
	if mix.is_solved():
		solved()


func _animate(delta: float) -> void:
	if _holding >= 0 and not busy:
		_hold_wait -= delta
		if _hold_wait <= 0.0:
			_hold_wait = 0.13
			pour(_holding == 0)
			if mix.total() >= mix.capacity:
				_holding = -1
	_shown = lerpf(_shown, float(mix.total()) / mix.capacity, 1.0 - exp(-delta * 6.0))
	if mix.total() > 0:
		_color = _color.lerp(Pal.mix(mix.warmth()), 1.0 - exp(-delta * 7.0))
	for s: Array in _streams:
		s[1] += delta
	_streams = _streams.filter(func(s: Array) -> bool: return s[1] < 0.45)
	Sfx.water_level(0.2 + (0.7 if not _streams.is_empty() else 0.0))


func _paint_board() -> void:
	var m := MeshPaint.new()
	# tiled floor
	var c := Vector2(20, 120)
	m.poly_grad([c + Vector2(0, -250), c + Vector2(600, 40), c + Vector2(0, 330), c + Vector2(-600, 40)], [Color("d9b98c"), Color("c39a72"), Color("a87a5c"), Color("d2ad80")])
	for i in range(1, 8):
		var k: float = i / 8.0
		m.line(c + Vector2(0, -250).lerp(Vector2(600, 40), k), c + Vector2(-600, 40).lerp(Vector2(0, 330), k), 1.6, Color(0.35, 0.15, 0.15, 0.22))
		m.line(c + Vector2(0, -250).lerp(Vector2(-600, 40), k), c + Vector2(600, 40).lerp(Vector2(0, 330), k), 1.6, Color(0.35, 0.15, 0.15, 0.22))
	_paint_sample(m)
	_paint_urn(m, true)
	_paint_urn(m, false)
	_paint_tub(m)
	_paint_bather(m)
	for s: Array in _streams:
		var from: Vector2 = _urn(s[0]) + Vector2(74 if s[0] else -74, -86)
		var to: Vector2 = TUB + Vector2(-60 if s[0] else 60, -20)
		var col: Color = Pal.HOT if s[0] else Pal.COLD
		for i in 7:
			var k: float = clampf(s[1] / 0.45 * 1.5 - i * 0.08, 0.0, 1.0)
			if k > 0.0 and k < 1.0:
				var p: Vector2 = from.lerp(to, k) + Vector2(0, -90 * k * (1 - k))
				m.ellipse(p, Vector2(10 - i, 10 - i), col.lightened(0.25), col)
	_paint_tally(m)
	if not _touched and stage == 0 and not busy:
		ghost_hand(m, _urn(fmod(_t, 3.0) < 1.0) + Vector2(0, -20 + sin(_t * 6.0) * 6.0))
	if show_hint > 0.0 and level().get("percent", false) and mix.total() > 0:
		var c2: Vector2 = TUB + Vector2(0, -150)
		m.rounded(Rect2(c2 - Vector2(66, 50), Vector2(132, 100)), 16, Pal.PAPER, Pal.PAPER_LOW)
		_late.append([["c:" + _percent(mix.warmth())], c2 + Vector2(0, 1), 62])
	m.flush(_board)
	for a: Array in _late:
		Tokens.draw(_board, a[0], a[1], a[2])
	_late.clear()


## The bath next door, already right: its scoops are on show.
func _paint_sample(m: MeshPaint) -> void:
	var o := Vector2(-455, 40)
	Iso.shadow(m, o + Vector2(0, 26), 78, 0.4)
	Iso.cylinder(m, o + Vector2(0, 30), 74, 44, Color("57a3a0"))
	var col: Color = Pal.mix(mix.want_warmth())
	m.ellipse(o + Vector2(0, -14), Vector2(64, 32), col.lightened(0.2), col)
	for i in 3:
		var k: float = fmod(_t * 0.3 + i / 3.0, 1.0)
		m.glow(o + Vector2(-26 + i * 26, -26 - 60 * k), Vector2(18, 16), Color(1, 1, 1, 0.35 * (1 - k)))
	var card := Rect2(o + Vector2(-80, 84), Vector2(160, 92))
	m.rounded(card.grow(4), 16, Pal.BRASS, Pal.BRASS_DARK)
	m.rounded(card, 13, Pal.PAPER, Pal.PAPER_LOW)
	if level().get("percent", false):
		_late.append([["c:" + _percent(mix.want_warmth())], o + Vector2(0, 131), 56])
		return
	for row in 2:
		var n: int = mix.want.x if row == 0 else mix.want.y
		var gap: float = minf(34.0, 136.0 / n)
		for i in n:
			Icons.draw(m, "hot" if row == 0 else "cold", o + Vector2((i - (n - 1) * 0.5) * gap, 110 + 40 * row), minf(14.0, gap * 0.48))


static func _percent(share: float) -> String:
	var p: float = share * 100.0
	return str(int(round(p))) if absf(p - round(p)) < 0.05 else "%.1f" % p


func _paint_urn(m: MeshPaint, is_hot: bool) -> void:
	var o: Vector2 = _urn(is_hot)
	var c: Color = Pal.HOT.darkened(0.08) if is_hot else Pal.COLD.darkened(0.05)
	if mix.blended():
		var part: Vector2i = mix.pours[0 if is_hot else 1]
		c = Pal.mix(float(part.x) / (part.x + part.y)).darkened(0.08)
	var s: float = 1.0 if is_hot else -1.0
	Iso.shadow(m, o + Vector2(0, 30), 50, 0.42)
	Iso.cylinder(m, o + Vector2(0, 34), 34, 12, Pal.STONE_MID)
	Iso.cylinder(m, o + Vector2(0, 22), 28, 46, c, 48, false)
	Iso.cylinder(m, o + Vector2(0, -24), 48, 46, c, 26, false)
	Iso.cylinder(m, o + Vector2(0, -70), 26, 16, c.lightened(0.1), 30, false)
	m.ellipse(o + Vector2(0, -86), Vector2(30, 15), c.lightened(0.35), c.lightened(0.1))
	m.ellipse(o + Vector2(0, -85), Vector2(23, 11), Pal.HOT.lightened(0.45) if is_hot else Pal.COLD.lightened(0.5), Pal.HOT if is_hot else Pal.COLD)
	m.stroke([o + Vector2(s * 38, -46), o + Vector2(s * 60, -62), o + Vector2(s * 74, -86)], 13, c.darkened(0.18))
	for y: float in [-20.0, -28.0]:
		m.stroke([o + Vector2(-47, y), o + Vector2(-24, y + 17), o + Vector2(0, y + 23), o + Vector2(24, y + 17), o + Vector2(47, y)], 3, Color(1, 0.95, 0.8, 0.55))
	if mix.blended():
		var mixed: Vector2i = mix.pours[0 if is_hot else 1]
		var n: int = mixed.x + mixed.y
		m.rounded(Rect2(o + Vector2(-n * 9 - 6, 8), Vector2(n * 18 + 12, 32)), 10, Pal.PAPER, Pal.PAPER_LOW)
		for i in n:
			Icons.draw(m, "hot" if i < mixed.x else "cold", o + Vector2((i - (n - 1) * 0.5) * 18, 24), 9)
	else:
		Icons.draw(m, "hot" if is_hot else "cold", o + Vector2(0, 24), 15)


func _paint_tub(m: MeshPaint) -> void:
	const R := 118.0
	const H := 118.0
	Iso.shadow(m, TUB + Vector2(0, 50), R, 0.42)
	var b: Vector2 = TUB + Vector2(0, 62)
	Iso.cylinder(m, b + Vector2(0, 14), R + 12, 16, Pal.STONE_MID)
	m.quad(b + Vector2(-R, -H), b + Vector2(R, -H), b + Vector2(R, 0), b + Vector2(-R, 0), Color(0.12, 0.08, 0.2, 0.3), Color(0.1, 0.06, 0.18, 0.5))
	m.ellipse(b + Vector2(0, -H), Vector2(R, R * 0.42), Color(0.1, 0.06, 0.18, 0.35))
	m.ellipse(b, Vector2(R, R * 0.42), Color(0.1, 0.06, 0.18, 0.5))
	var y: float = _shown * (H - 14)
	if y > 1.0:
		m.pie(b, Vector2(R, R * 0.42), 0, PI, _color.darkened(0.3))
		m.quad(b + Vector2(-R, -y), b + Vector2(R, -y), b + Vector2(R, 0), b + Vector2(-R, 0), _color, _color.darkened(0.3), 0.4)
		m.ellipse(b + Vector2(0, -y), Vector2(R, R * 0.42), _color.lightened(0.28), _color.lightened(0.05), 32)
		# a patch of the sample's colour floats in the tub, so a mismatch shows
		if not busy:
			var want: Color = Pal.mix(mix.want_warmth())
			m.ellipse(b + Vector2(-34, -y + 12), Vector2(34, 13), want.lightened(0.28), want.lightened(0.05))
	if mix.must_fill:
		var fy: float = -(H - 14)
		for s: float in [-1.0, 1.0]:
			m.poly([b + Vector2(s * (R + 18), fy - 9), b + Vector2(s * (R + 3), fy), b + Vector2(s * (R + 18), fy + 9)], Pal.BRASS)
	var rim := PackedVector2Array()
	for i in 41:
		var a: float = TAU * i / 40.0
		rim.append(b + Vector2(cos(a) * R, -H + sin(a) * R * 0.42))
	m.stroke(rim, 8, Pal.STONE)
	m.quad(b + Vector2(-R * 0.86, -H + 26), b + Vector2(-R * 0.72, -H + 32), b + Vector2(-R * 0.72, 12), b + Vector2(-R * 0.86, 4), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.08))


## Too cold: blue and shivering. Too hot: red. Just right: smiling.
func _paint_bather(m: MeshPaint) -> void:
	var o := Vector2(505, 120)
	var off: float = mix.warmth() - mix.want_warmth() if mix.total() > 0 else 0.0
	var ok: bool = mix.same_ratio()
	var shiver: float = sin(_t * 42.0) * 2.6 if off < -0.01 and not ok else 0.0
	Iso.shadow(m, o, 34, 0.4)
	Figure.paint(m, o + Vector2(shiver, 0), "bath", _t * 2.0, false, -1.0, 1.0 if ok else 0.0, busy, 2.5)
	var h: Vector2 = o + Vector2(0, -196)
	if mix.total() > 0 and not ok:
		var icon: String = "hot" if off > 0 else "cold"
		m.poly([h + Vector2(-8, 18), h + Vector2(8, 18), h + Vector2(-4, 36)], Pal.PAPER_LOW)
		m.ellipse(h, Vector2(27, 25), Pal.PAPER, Pal.PAPER_LOW)
		Icons.draw(m, icon, h, 13 + 3 * sin(_t * 5.0))
	elif ok:
		Icons.draw(m, "heart", h, 17 + 2 * sin(_t * 5.0), Pal.TERRACOTTA)


func _paint_tally(m: MeshPaint) -> void:
	var rows: int = maxi(1, int(ceil(maxi(mix.hot, mix.cold) / 5.0)))
	var tray := Rect2(TUB + Vector2(-172, 154), Vector2(344, 16 + 34 * rows))
	m.rounded(tray.grow(4), 15, Pal.BRASS, Pal.BRASS_DARK)
	m.rounded(tray, 12, Pal.PAPER, Pal.PAPER_LOW)
	m.line(TUB + Vector2(0, 162), TUB + Vector2(0, 154 + 34 * rows + 8), 2, Pal.STONE_MID)
	for i in mix.hot:
		Icons.draw(m, "hot", _drop_spot(true, i), 13)
	for i in mix.cold:
		Icons.draw(m, "cold", _drop_spot(false, i), 13)
	if show_hint > 0.0 and not level().get("percent", false):
		# ring the scoops in batches the size of the sample
		for i in int(ceil(maxf(float(mix.hot) / mix.want.x, float(mix.cold) / mix.want.y))):
			var c: Color = [Color("8c6ad6"), Color("2f9a6d"), Color("d94f7c"), Color("b8862a"), Color("3a6fc4"), Color("55304e")][i % 6]
			for j in range(i * mix.want.x, mini((i + 1) * mix.want.x, mix.hot)):
				m.arc(_drop_spot(true, j), 15, 0, TAU, 3, c)
			for j in range(i * mix.want.y, mini((i + 1) * mix.want.y, mix.cold)):
				m.arc(_drop_spot(false, j), 15, 0, TAU, 3, c)

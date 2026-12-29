class_name Tokens
extends RefCounted
## Turns a line such as ["f:1/2", "+", "f:1/4", "=", "f:3/4"] into picture plus notation.
## f fraction, c per cent (a hundred square), q an amount out of a total, r hot:cold ratio, p turns>steps, h homes ratio.


static func width(t: String, s: float) -> float:
	if t.length() < 3:
		return s * 0.75
	if t.begins_with("f:"):
		return s * 1.35
	if t.begins_with("c:") or t.begins_with("q:"):
		return s * 1.45
	if t.begins_with("h:"):
		return s * (0.55 * _homes(t) + 0.6)
	return s * 2.3


static func _homes(t: String) -> int:
	var n: int = 0
	for p in t.substr(2).split(":"):
		n += int(p)
	return n


static func total_width(line: Array, s: float) -> float:
	var w: float = 0.0
	for t: String in line:
		w += width(t, s)
	return w


static func draw(ci: CanvasItem, line: Array, center: Vector2, s: float) -> void:
	var m := MeshPaint.new()
	var x: float = center.x - total_width(line, s) * 0.5
	var texts: Array = []
	for t: String in line:
		var w: float = width(t, s)
		var c := Vector2(x + w * 0.5, center.y)
		x += w
		var body: String = t.substr(2)
		if t.length() < 3:
			texts.append([t, c, int(s * 0.62), Pal.BRASS_DARK])
		elif t.begins_with("f:"):
			_fraction(m, texts, raw_fraction(body), c, s)
		elif t.begins_with("c:"):
			_hundred(m, c + Vector2(0, -s * 0.27), s * 0.98, float(body))
			texts.append([body + "%", c + Vector2(0, s * 0.5), int(s * 0.46), Pal.INK])
		elif t.begins_with("q:"):
			var p: PackedStringArray = body.split("/")
			var o: Vector2 = c + Vector2(0, -s * 0.38)
			var full: float = s * 0.92
			var part: float = full * float(p[0]) / float(p[1])
			m.rounded(Rect2(o - Vector2(s * 0.36, s * 0.5), Vector2(s * 0.72, full + s * 0.08)), s * 0.12, Pal.STONE_DARK)
			m.quad(o + Vector2(-s * 0.3, s * 0.46 - part), o + Vector2(s * 0.3, s * 0.46 - part), o + Vector2(s * 0.3, s * 0.46), o + Vector2(-s * 0.3, s * 0.46), Pal.WATER_LIGHT, Pal.WATER)
			texts.append(["%s / %s" % [p[0], p[1]], c + Vector2(0, s * 0.42), int(s * 0.42), Pal.INK])
		elif t.begins_with("r:"):
			var p: PackedStringArray = body.split(":")
			_row(m, "hot", int(p[0]), c + Vector2(0, -s * 0.52), s)
			_row(m, "cold", int(p[1]), c + Vector2(0, -s * 0.08), s)
			texts.append([p[0] + " : " + p[1], c + Vector2(0, s * 0.52), int(s * 0.5), Pal.INK])
		elif t.begins_with("p:"):
			var p: PackedStringArray = body.split(">")
			var l: Vector2 = c + Vector2(-s * 0.58, 0)
			var r: Vector2 = c + Vector2(s * 0.58, 0)
			Icons.gear(m, l + Vector2(0, -s * 0.36), s * 0.26, 8, 0.05, Pal.BRASS)
			for i in 4:
				m.line(r + Vector2(-0.26, -0.12 - i * 0.16) * s, r + Vector2(0.26, -0.12 - i * 0.16) * s, s * 0.07, Pal.PLUM)
			m.line(c + Vector2(-0.2, 0.42) * s, c + Vector2(0.1, 0.42) * s, s * 0.07, Pal.INK)
			m.poly([c + Vector2(0.06, 0.28) * s, c + Vector2(0.26, 0.42) * s, c + Vector2(0.06, 0.56) * s], Pal.INK)
			texts.append([p[0], l + Vector2(0, s * 0.42), int(s * 0.5), Pal.INK])
			texts.append([p[1], r + Vector2(0, s * 0.42), int(s * 0.5), Pal.INK])
		elif t.begins_with("h:"):
			var hx: float = c.x - w * 0.5 + s * 0.3
			for part in body.split(":"):
				var start: float = hx
				if start > c.x - w * 0.5 + s * 0.31:
					texts.append([":", Vector2(hx - s * 0.07, c.y + s * 0.42), int(s * 0.46), Pal.INK])
				for i in int(part):
					home(m, Vector2(hx + s * 0.25, c.y - s * 0.02), s * 0.46, 1.0)
					hx += s * 0.5
				texts.append([part, Vector2((start + hx) * 0.5, c.y + s * 0.42), int(s * 0.46), Pal.INK])
				hx += s * 0.14
	m.flush(ci)
	for a: Array in texts:
		Pal.centered(ci, Pal.BODY, a[0], a[1], a[2], a[3])


## Not reduced: a reveal may show 2/4 on purpose.
static func raw_fraction(s: String) -> Vector2i:
	var p: PackedStringArray = s.split("/")
	return Vector2i(int(p[0]), int(p[1]))


static func _fraction(m: MeshPaint, texts: Array, f: Vector2i, c: Vector2, s: float) -> void:
	var o: Vector2 = c + Vector2(0, -s * 0.42)
	var r: float = s * 0.42
	m.ellipse(o, Vector2(r, r), Pal.PAPER_LOW.darkened(0.12))
	for i in f.x:
		m.pie(o, Vector2(r, r) * 0.93, -PI * 0.5 + TAU * i / f.y, -PI * 0.5 + TAU * (i + 1) / f.y, Pal.WATER if i % 2 == 0 else Pal.WATER.lightened(0.14))
	if f.y > 1:
		for i in f.y:
			var a: float = -PI * 0.5 + TAU * i / f.y
			m.line(o, o + Vector2(cos(a), sin(a)) * r, 2.0, Pal.PAPER)
		m.line(c + Vector2(-0.24, 0.5) * s, c + Vector2(0.24, 0.5) * s, maxf(2.0, s * 0.05), Pal.INK)
		texts.append([str(f.x), c + Vector2(0, s * 0.27), int(s * 0.44), Pal.INK])
		texts.append([str(f.y), c + Vector2(0, s * 0.74), int(s * 0.44), Pal.INK])
	else:
		texts.append([str(f.x), c + Vector2(0, s * 0.45), int(s * 0.56), Pal.INK])


static func _row(m: MeshPaint, kind: String, n: int, c: Vector2, s: float) -> void:
	var gap: float = minf(s * 0.3, s * 2.0 / n)
	for i in n:
		Icons.draw(m, kind, c + Vector2((i - (n - 1) * 0.5) * gap, 0), s * 0.19)


static func home(m: MeshPaint, c: Vector2, s: float, lit: float) -> void:
	var wall: Color = Pal.STONE.lerp(Pal.PAPER, lit * 0.6)
	m.quad(c + Vector2(-0.36, -0.12) * s, c + Vector2(0.36, -0.12) * s, c + Vector2(0.36, 0.5) * s, c + Vector2(-0.36, 0.5) * s, wall, wall.darkened(0.16))
	m.poly([c + Vector2(-0.52, -0.08) * s, c + Vector2(0, -0.62) * s, c + Vector2(0.52, -0.08) * s], Pal.TERRACOTTA)
	m.quad(c + Vector2(-0.13, 0.04) * s, c + Vector2(0.13, 0.04) * s, c + Vector2(0.13, 0.32) * s, c + Vector2(-0.13, 0.32) * s, Pal.PLUM.lerp(Color("ffd75e"), lit), Pal.PLUM.lerp(Pal.BRASS, lit))


## A hundred small squares, filled row by row from the bottom: per cent means out of a hundred.
static func _hundred(m: MeshPaint, o: Vector2, w: float, share: float) -> void:
	var q: float = w / 10.0
	var a: Vector2 = o - Vector2(w, w) * 0.5
	m.rounded(Rect2(a, Vector2(w, w)).grow(q * 0.35), q * 0.6, Pal.STONE_MID)
	for i in 100:
		var at: Vector2 = a + Vector2((i % 10) * q, w - (i / 10 + 1) * q) + Vector2(q, q) * 0.07
		var z: float = q * 0.86
		var k: float = clampf(share - i, 0.0, 1.0)
		m.quad(at, at + Vector2(z, 0), at + Vector2(z, z), at + Vector2(0, z), Pal.PAPER, Pal.PAPER, 0.0)
		if k > 0.0:
			m.quad(at, at + Vector2(z * k, 0), at + Vector2(z * k, z), at + Vector2(0, z), Pal.WATER, Pal.WATER_DARK.lerp(Pal.WATER, 0.7), 0.0)

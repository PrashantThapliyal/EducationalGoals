class_name Tokens
extends RefCounted
## Turns a line such as ["f:1/2", "+", "f:1/4", "=", "f:3/4"] into picture plus notation.
## f fraction, r hot:cold ratio, p turns>steps, h homes ratio.


static func width(t: String, s: float) -> float:
	if t.length() < 3:
		return s * 0.75
	if t.begins_with("f:"):
		return s * 1.35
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

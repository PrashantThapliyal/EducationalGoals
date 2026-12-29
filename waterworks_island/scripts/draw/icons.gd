class_name Icons
extends RefCounted
## Picture language for buttons and thought bubbles, so the game needs few words.


static func draw(m: MeshPaint, kind: String, c: Vector2, s: float, col: Color = Pal.INK) -> void:
	match kind:
		"close":
			m.stroke([c + Vector2(-s, -s) * 0.55, c + Vector2(s, s) * 0.55], s * 0.28, col)
			m.stroke([c + Vector2(s, -s) * 0.55, c + Vector2(-s, s) * 0.55], s * 0.28, col)
		"undo", "reset":
			var full: bool = kind == "reset"
			m.arc(c, s * 0.62, -PI * 0.95 if not full else -PI * 0.4, PI * 0.55 if not full else PI * 1.3, s * 0.24, col)
			var tip: Vector2 = c + (Vector2(-0.62, -0.1) if not full else Vector2(0.2, -0.6)) * s
			if full:
				m.poly([tip + Vector2(-0.32, 0.02) * s, tip + Vector2(0.22, -0.38) * s, tip + Vector2(0.26, 0.38) * s], col)
			else:
				m.poly([tip + Vector2(-0.4, -0.12) * s, tip + Vector2(0.4, -0.12) * s, tip + Vector2(0, 0.42) * s], col)
		"lens":
			m.line(c + Vector2(0.2, 0.2) * s, c + Vector2(0.75, 0.75) * s, s * 0.3, col)
			m.ellipse(c + Vector2(-0.15, -0.15) * s, Vector2(s, s) * 0.62, col)
			m.ellipse(c + Vector2(-0.15, -0.15) * s, Vector2(s, s) * 0.42, Pal.WATER_LIGHT, Pal.WATER)
		"hint":
			m.ellipse(c + Vector2(0, -0.18) * s, Vector2(s, s) * 0.52, col)
			m.quad(c + Vector2(-0.24, 0.2) * s, c + Vector2(0.24, 0.2) * s, c + Vector2(0.2, 0.72) * s, c + Vector2(-0.2, 0.72) * s, col, col)
			m.ellipse(c + Vector2(0, -0.18) * s, Vector2(s, s) * 0.34, Color("fff0a8"), Pal.BRASS)
		"book":
			m.quad(c + Vector2(-0.85, -0.55) * s, c + Vector2(0, -0.35) * s, c + Vector2(0, 0.65) * s, c + Vector2(-0.85, 0.45) * s, col, col)
			m.quad(c + Vector2(0, -0.35) * s, c + Vector2(0.85, -0.55) * s, c + Vector2(0.85, 0.45) * s, c + Vector2(0, 0.65) * s, col, col)
			for i in 3:
				var y: float = -0.22 + i * 0.22
				m.line(c + Vector2(-0.7, y - 0.04) * s, c + Vector2(-0.14, y + 0.08) * s, s * 0.08, Pal.PAPER)
				m.line(c + Vector2(0.14, y + 0.08) * s, c + Vector2(0.7, y - 0.04) * s, s * 0.08, Pal.PAPER)
		"map":
			for i in 3:
				var x: float = -0.85 + i * 0.57
				var a: float = 0.18 if i % 2 else 0.0
				var b: float = 0.0 if i % 2 else 0.18
				m.quad(c + Vector2(x, -0.62 + a) * s, c + Vector2(x + 0.52, -0.62 + b) * s, c + Vector2(x + 0.52, 0.5 + b) * s, c + Vector2(x, 0.5 + a) * s, col, col)
			m.line(c + Vector2(-0.6, 0.3) * s, c + Vector2(0.1, 0.05) * s, s * 0.12, Pal.PAPER)
			m.ellipse(c + Vector2(0.45, -0.2) * s, Vector2(0.2, 0.2) * s, Color("ff8a5c"))
		"lock":
			m.arc(c + Vector2(0, -0.25) * s, s * 0.36, PI, TAU, s * 0.2, col, 12)
			m.rounded(Rect2(c + Vector2(-0.58, -0.22) * s, Vector2(1.16, 0.95) * s), s * 0.18, col)
			m.ellipse(c + Vector2(0, 0.2) * s, Vector2(0.14, 0.18) * s, Pal.PAPER)
		"sail":
			m.poly([c + Vector2(-0.05, -0.95) * s, c + Vector2(0.72, 0.2) * s, c + Vector2(-0.05, 0.2) * s], col)
			m.poly([c + Vector2(-0.18, -0.65) * s, c + Vector2(-0.18, 0.2) * s, c + Vector2(-0.62, 0.2) * s], col)
			m.poly([c + Vector2(-0.9, 0.34) * s, c + Vector2(0.95, 0.34) * s, c + Vector2(0.55, 0.8) * s, c + Vector2(-0.55, 0.8) * s], col)
		"jump":
			m.poly([c + Vector2(0, -0.85) * s, c + Vector2(0.62, -0.1) * s, c + Vector2(-0.62, -0.1) * s], col)
			m.stroke([c + Vector2(0, -0.2) * s, c + Vector2(0, 0.35) * s], s * 0.36, col)
			m.stroke([c + Vector2(-0.55, 0.75) * s, c + Vector2(0.55, 0.75) * s], s * 0.2, col)
		"stone":
			m.poly([c + Vector2(-0.5, 0.8) * s, c + Vector2(-0.42, -0.6) * s, c + Vector2(0, -0.9) * s, c + Vector2(0.42, -0.6) * s, c + Vector2(0.5, 0.8) * s], Pal.STONE_DARK)
			for i in 4:
				m.quad(c + Vector2(-0.24 + 0.26 * (i % 2), -0.35 + 0.3 * (i / 2)) * s, c + Vector2(-0.02 + 0.26 * (i % 2), -0.35 + 0.3 * (i / 2)) * s, c + Vector2(-0.02 + 0.26 * (i % 2), -0.1 + 0.3 * (i / 2)) * s, c + Vector2(-0.24 + 0.26 * (i % 2), -0.1 + 0.3 * (i / 2)) * s, Pal.BRASS if i < 3 else Pal.STONE, Pal.BRASS if i < 3 else Pal.STONE, 0.0)
		"play", "next":
			m.poly([c + Vector2(-0.4, -0.65) * s, c + Vector2(0.7, 0) * s, c + Vector2(-0.4, 0.65) * s], col)
		"plus", "minus":
			m.stroke([c + Vector2(-0.6, 0) * s, c + Vector2(0.6, 0) * s], s * 0.3, col)
			if kind == "plus":
				m.stroke([c + Vector2(0, -0.6) * s, c + Vector2(0, 0.6) * s], s * 0.3, col)
		"sound", "mute":
			m.poly([c + Vector2(-0.75, -0.25) * s, c + Vector2(-0.4, -0.25) * s, c + Vector2(0.05, -0.65) * s, c + Vector2(0.05, 0.65) * s, c + Vector2(-0.4, 0.25) * s, c + Vector2(-0.75, 0.25) * s], col)
			if kind == "sound":
				m.arc(c, s * 0.42, -0.8, 0.8, s * 0.16, col, 8)
				m.arc(c, s * 0.76, -0.8, 0.8, s * 0.16, col, 10)
			else:
				m.line(c + Vector2(0.3, -0.3) * s, c + Vector2(0.8, 0.3) * s, s * 0.18, col)
				m.line(c + Vector2(0.8, -0.3) * s, c + Vector2(0.3, 0.3) * s, s * 0.18, col)
		"drop":
			drop(m, c, s, Pal.WATER_LIGHT, Pal.WATER)
		"hot":
			drop(m, c, s, Pal.HOT.lightened(0.45), Pal.HOT)
		"cold":
			drop(m, c, s, Pal.COLD.lightened(0.5), Pal.COLD)
		"trowel":
			m.line(c + Vector2(0.75, -0.75) * s, c + Vector2(0.2, -0.2) * s, s * 0.3, Pal.TERRACOTTA.darkened(0.2))
			m.poly_grad([c + Vector2(0.38, 0.12) * s, c + Vector2(-0.12, -0.38) * s, c + Vector2(-0.6, -0.1) * s, c + Vector2(-0.8, 0.8) * s, c + Vector2(0.1, 0.6) * s],
				[Color("8d9aa6"), Color("dfe8ec"), Color("f6fbfc"), Color("a9b7c0"), Color("7c8995")])
		"ladle":
			m.line(c + Vector2(0.65, -0.95) * s, c + Vector2(0.3, 0.2) * s, s * 0.18, Pal.BRASS_DARK)
			m.pie(c + Vector2(-0.12, 0.15) * s, Vector2(0.62, 0.66) * s, 0.0, PI, Pal.BRASS)
			m.ellipse(c + Vector2(-0.12, 0.15) * s, Vector2(0.62, 0.2) * s, Pal.BRASS_DARK)
		"gear":
			gear(m, c, s * 0.72, 8, 0.2, Pal.BRASS)
		"check":
			m.stroke([c + Vector2(-0.6, 0.02) * s, c + Vector2(-0.15, 0.5) * s, c + Vector2(0.65, -0.5) * s], s * 0.28, col)
		"heart":
			m.ellipse(c + Vector2(-0.3, -0.2) * s, Vector2(0.38, 0.38) * s, col)
			m.ellipse(c + Vector2(0.3, -0.2) * s, Vector2(0.38, 0.38) * s, col)
			m.poly([c + Vector2(-0.64, -0.02) * s, c + Vector2(0.64, -0.02) * s, c + Vector2(0, 0.75) * s], col)
		"fountain":
			m.pie(c + Vector2(0, 0.2) * s, Vector2(0.8, 0.5) * s, 0.0, PI, Pal.STONE_MID)
			for x: float in [-0.5, 0.0, 0.5]:
				m.line(c + Vector2(x * 0.3, -0.6 if x == 0.0 else -0.35) * s, c + Vector2(x, 0.15) * s, s * 0.14, Pal.WATER)
		"flower":
			flower(m, c + Vector2(0, 0.8) * s, s * 1.5, 1.0, Color("e8568b"))
		"mill":
			gear(m, c, s * 0.75, 8, 0.0, Color("a9713f"))
		"rock":
			m.poly([c + Vector2(-0.8, 0.5) * s, c + Vector2(-0.5, -0.35) * s, c + Vector2(0.1, -0.6) * s, c + Vector2(0.7, -0.1) * s, c + Vector2(0.8, 0.5) * s], Pal.STONE_DARK)
		"dig":
			m.stroke([c + Vector2(-0.75, 0.35) * s, c + Vector2(0.0, 0.0) * s, c + Vector2(0.75, 0.35) * s], s * 0.5, Pal.EARTH_DARK)
			m.stroke([c + Vector2(-0.75, 0.35) * s, c + Vector2(0.0, 0.0) * s, c + Vector2(0.75, 0.35) * s], s * 0.26, Pal.WATER)
		"hand":
			m.stroke([c, c + Vector2(0.15, 0.7) * s], s * 0.36, Pal.PAPER)
			m.rounded(Rect2(c + Vector2(-0.2, 0.55) * s, Vector2(0.95, 0.75) * s), s * 0.28, Pal.PAPER, Pal.PAPER_LOW)


static func drop(m: MeshPaint, c: Vector2, s: float, light: Color, dark: Color) -> void:
	var p := PackedVector2Array([c + Vector2(0, -s)])
	var cols := PackedColorArray([light])
	for i in 15:
		var a: float = lerpf(-0.45, PI + 0.45, i / 14.0)
		p.append(c + Vector2(cos(a) * 0.62, 0.28 + sin(a) * 0.62) * s)
		cols.append(light.lerp(dark, 0.35 + 0.65 * (sin(a) * 0.5 + 0.5)))
	m.poly_grad(p, cols)
	m.ellipse(c + Vector2(-0.22, 0.2) * s, Vector2(0.12, 0.2) * s, Color(1, 1, 1, 0.65))


static func gear(m: MeshPaint, c: Vector2, r: float, teeth: int, turn: float, col: Color) -> void:
	for i in teeth:
		var a: float = turn * TAU + TAU * i / teeth
		var d := Vector2(cos(a), sin(a))
		m.line(c + d * r * 0.7, c + d * r * 1.28, r * 0.34, col.darkened(0.12))
	m.ellipse(c, Vector2(r, r), col.lightened(0.2), col.darkened(0.2))
	m.ellipse(c, Vector2(r, r) * 0.62, col.darkened(0.3), col.darkened(0.1))
	for i in 4:
		var a: float = turn * TAU + TAU * i / 4.0
		m.line(c, c + Vector2(cos(a), sin(a)) * r * 0.7, r * 0.18, col)
	m.ellipse(c, Vector2(r, r) * 0.24, col.lightened(0.35), col)


## open: 0 is a closed, drooping bud, 1 is full bloom.
static func flower(m: MeshPaint, base: Vector2, h: float, open: float, col: Color) -> void:
	var top: Vector2 = base + Vector2((1.0 - open) * h * 0.35, -h * lerpf(0.5, 1.0, open))
	var stem: Color = Pal.LEAF_DRY.lerp(Pal.LEAF, open)
	m.stroke([base, base.lerp(top, 0.6) + Vector2(-h * 0.06, -h * 0.04), top], maxf(1.6, h * 0.07), stem)
	m.ellipse(base + Vector2(h * 0.14, -h * 0.28), Vector2(h * 0.15, h * 0.06), stem.lightened(0.1))
	var r: float = h * lerpf(0.09, 0.2, open)
	for i in 6:
		var a: float = TAU * i / 6.0
		m.ellipse(top + Vector2(cos(a), sin(a) * 0.8) * r * 0.85, Vector2(r, r) * 0.62, col.lerp(Pal.LEAF_DRY, (1.0 - open) * 0.6).lightened(0.15), col.darkened(0.12), 10)
	m.ellipse(top, Vector2(r, r) * 0.5, Color("ffe28a"), Pal.BRASS, 10)

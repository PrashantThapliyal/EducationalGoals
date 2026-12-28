class_name Prop
extends Node2D
## Scenery and site buildings. `wet` runs from parched (0) to flourishing (1).

var kind: String = "tree"
var v: int = 0
var wet: float = 0.0: set = _set_wet
var spin: float = 0.0
var animated := false
var glow: float = 0.0


func _set_wet(x: float) -> void:
	if absf(x - wet) > 0.004:
		wet = x
		queue_redraw()


func _process(delta: float) -> void:
	if animated and wet > 0.5:
		spin += delta
		queue_redraw()


func _draw() -> void:
	var m := MeshPaint.new()
	paint(m)
	m.flush(self)


func paint(m: MeshPaint) -> void:
	var leaf: Color = Pal.LEAF_DRY.lerp(Pal.LEAF, wet)
	match kind:
		"tree":
			_tree(m, Vector2.ZERO, leaf.lerp(Color("76a83c"), 0.35 * wet * (v % 3)), 1.0 + (v % 5) * 0.06, false)
		"fruit":
			_tree(m, Vector2.ZERO, leaf, 0.86, true)
		"cypress":
			Iso.shadow(m, Vector2.ZERO, 14)
			m.line(Vector2(0, 0), Vector2(0, -14), 5, Color("5b3b34"))
			var c: Color = Color("8f8350").lerp(Color("2f6e54"), wet)
			var h: float = 58.0 + v % 17
			m.poly_grad([Vector2(0, -h - 8), Vector2(9, -h * 0.55), Vector2(12, -h * 0.25), Vector2(7, -9), Vector2(-7, -9), Vector2(-12, -h * 0.25), Vector2(-9, -h * 0.55)],
				[c.lightened(0.25), c.darkened(0.1), c.darkened(0.3), c.darkened(0.45), c.darkened(0.1), c.lightened(0.1), c.lightened(0.2)])
			m.poly_grad([Vector2(-1, -h), Vector2(1, -h * 0.5), Vector2(-2, -13), Vector2(-9, -h * 0.28), Vector2(-7, -h * 0.55)],
				[c.lightened(0.35), c.lightened(0.06), c, c.lightened(0.2), c.lightened(0.32)])
		"palm":
			Iso.shadow(m, Vector2.ZERO, 15)
			var top := Vector2(9 if v % 2 else -9, -54 - v % 9)
			m.stroke([Vector2.ZERO, Vector2(top.x * 0.2, -20), Vector2(top.x * 0.6, -40), top], 5.5, Color("9a6d47"))
			m.stroke([Vector2(-1.4, -4), Vector2(top.x * 0.2 - 1.4, -20), Vector2(top.x * 0.6 - 1.4, -40)], 1.6, Color("c99a68"))
			var c: Color = Color("b09a4e").lerp(Color("4f9f52"), wet)
			for i in 8:
				var a: float = TAU * i / 8.0 + v
				var tip: Vector2 = top + Vector2(cos(a) * 30, sin(a) * 13 + lerpf(17, 7, wet))
				var mid: Vector2 = top + Vector2(cos(a) * 17, sin(a) * 7 - 6)
				m.poly_grad([top, mid + Vector2(0, -4), tip, mid + Vector2(0, 4)], [c.lightened(0.05), c.lightened(0.25), c, c.darkened(0.25)])
		"bush":
			Iso.shadow(m, Vector2.ZERO, 14)
			for b: Array in [[-7, -6, 9], [7, -5, 9], [0, -11, 11]]:
				m.ellipse(Vector2(b[0], b[1]), Vector2(b[2], b[2] * 0.85), leaf.lightened(0.24), leaf.darkened(0.26))
			for i in int(wet * 5.9):
				m.ellipse(Vector2(-10 + i * 5, -7 - (i * 7) % 9), Vector2(2.2, 2.2), [Color("f3a5c1"), Color("fff1c4"), Color("f08a5d")][v % 3], Color(0, 0, 0, -1), 8)
		"rock":
			Iso.shadow(m, Vector2.ZERO, 14)
			var s: float = 0.7 + (v % 5) * 0.12
			var c := Color("a58d80")
			m.poly_grad([Vector2(-16, 0) * s, Vector2(-11, -13) * s, Vector2(-1, -20) * s, Vector2(3, -6) * s, Vector2(-2, 6) * s], [c.darkened(0.05), c.lightened(0.25), c.lightened(0.3), c, c.darkened(0.15)])
			m.poly_grad([Vector2(-1, -20) * s, Vector2(10, -14) * s, Vector2(16, -1) * s, Vector2(8, 5) * s, Vector2(-2, 6) * s, Vector2(3, -6) * s], [c.lightened(0.2), c.darkened(0.12), c.darkened(0.4), c.darkened(0.45), c.darkened(0.35), c.darkened(0.1)])
			if wet > 0.2:
				m.ellipse(Vector2(-4, -15) * s, Vector2(7, 3) * s * wet, Color("7da84a"))
		"pillar":
			Iso.shadow(m, Vector2.ZERO, 12)
			Iso.box(m, Vector2.ZERO, 0.24, 0.24, 6, Pal.STONE)
			Iso.cylinder(m, Vector2(0, -6), 6.5, 22 + v % 24, Pal.STONE)
			if wet > 0.3:
				m.stroke([Vector2(-6, -4), Vector2(-3, -14), Vector2(2, -20)], 2.4 * wet, Pal.LEAF)
		"house":
			_house(m, Vector2.ZERO)
		"site_spring":
			_spring(m)
		"site_terraces":
			_terraces(m)
		"site_orchard":
			_orchard(m)
		"site_bath":
			_bath(m)
		"site_lift":
			_lift(m)
		"site_lighthouse":
			_lighthouse(m)
		"site_garden":
			_garden(m)
		"boat":
			boat(m, Vector2(0, sin(spin * 1.4) * 1.5), 1.0, Pal.TERRACOTTA if v == 0 else Color("3f8aa0"))


func _tree(m: MeshPaint, o: Vector2, leaf: Color, s: float, fruit: bool) -> void:
	Iso.shadow(m, o, 20 * s)
	m.stroke([o, o + Vector2(1, -14) * s, o + Vector2(-2, -30) * s], 6.0 * s, Color("6b4336"))
	m.stroke([o + Vector2(0, -16) * s, o + Vector2(9, -28) * s], 3.4 * s, Color("5b3830"))
	for b: Array in [[-12, -32, 13], [12, -31, 13], [0, -29, 14], [-6, -45, 14], [8, -43, 13], [1, -53, 10]]:
		m.ellipse(o + Vector2(b[0], b[1]) * s, Vector2(b[2], b[2] * 0.88) * s, leaf.lightened(0.2), leaf.darkened(0.3))
	m.ellipse(o + Vector2(-7, -49) * s, Vector2(8, 6) * s, leaf.lightened(0.34), leaf.lightened(0.1))
	if fruit:
		for i in int(wet * 7.9):
			m.ellipse(o + Vector2(-15 + i * 5, -28 - (i * 13) % 22) * s, Vector2(3.2, 3.4) * s, Color("ffc25c"), Color("dc5a35"), 10)


func _house(m: MeshPaint, o: Vector2) -> void:
	Iso.shadow(m, o, 36, 0.36)
	var wall: Color = [Color("f0dcb6"), Color("e7c7a0"), Color("d9dcc9")][v % 3]
	Iso.box(m, o, 0.62, 0.5, 30, wall.lerp(Color("cbb08a"), (1.0 - wet) * 0.6))
	var lit: Color = Pal.PLUM.lerp(Color("ffd768"), wet)
	var f: Vector2 = o + Iso.at(-0.1, 0.5)
	m.quad(f + Vector2(-5, -17), f + Vector2(4, -12.5), f + Vector2(4, 4.5), f + Vector2(-5, 0), Color("7a4636"), Color("55302e"))
	var w: Vector2 = o + Iso.at(0.62, 0.0)
	m.quad(w + Vector2(-5, -18), w + Vector2(5, -23), w + Vector2(5, -12), w + Vector2(-5, -7), lit, lit.darkened(0.1))
	Iso.gable(m, o + Vector2(0, -30), 0.74, 0.62, 23, Pal.TERRACOTTA if v % 2 == 0 else Color("b9533f"))


func _spring(m: MeshPaint) -> void:
	Iso.shadow(m, Vector2.ZERO, 46, 0.35)
	for r: Array in [[-30, -8, 24, 54], [28, -14, 24, 60], [0, -24, 30, 84]]:
		var c := Color("9c8276").lerp(Color("8b8f78"), wet)
		var o := Vector2(r[0], r[1])
		var a: float = r[2]
		var h: float = r[3]
		m.poly_grad([o + Vector2(-a, 6), o + Vector2(-a * 0.8, -h * 0.5), o + Vector2(-a * 0.2, -h), o + Vector2(a * 0.15, -h * 0.4), o + Vector2(0, 12)], [c, c.lightened(0.2), c.lightened(0.35), c.lightened(0.05), c.darkened(0.1)])
		m.poly_grad([o + Vector2(-a * 0.2, -h), o + Vector2(a * 0.65, -h * 0.62), o + Vector2(a, 4), o + Vector2(0, 12), o + Vector2(a * 0.15, -h * 0.4)], [c.lightened(0.2), c.darkened(0.1), c.darkened(0.42), c.darkened(0.42), c.darkened(0.15)])
	m.pie(Vector2(0, 0), Vector2(19, 40), PI, TAU, Color("2a1d2e"))
	m.arc(Vector2(0, -1), 21, PI, TAU, 6, Pal.STONE)
	m.line(Vector2(-21, 0), Vector2(-21, 14), 7, Pal.STONE)
	m.line(Vector2(21, 0), Vector2(21, 14), 7, Pal.STONE_MID)
	if wet > 0.05:
		m.quad(Vector2(-11, -8), Vector2(11, -8), Vector2(14, 18), Vector2(-14, 18), Color(Pal.WATER_LIGHT, wet), Color(Pal.WATER, wet))
		for i in 4:
			var y: float = fmod(spin * 34.0 + i * 7.0, 26.0) - 8.0
			m.line(Vector2(-8 + i * 5, y), Vector2(-8 + i * 5, y + 5), 2, Color(1, 1, 1, 0.6 * wet))
	m.ellipse(Vector2(0, 21), Vector2(34, 14), Pal.STONE.lightened(0.05), Pal.STONE_MID)
	m.ellipse(Vector2(0, 21), Vector2(27, 10), Pal.EARTH_DARK.lerp(Pal.WATER_LIGHT, wet), Pal.EARTH.lerp(Pal.WATER, wet))


func _terraces(m: MeshPaint) -> void:
	for i in 3:
		var o: Vector2 = Iso.at(0, (i - 1) * 0.86) + Vector2(0, -10 * (2 - i))
		Iso.box(m, o, 1.15, 0.42, 9, Pal.STONE_MID.lightened(0.1))
		var soil: Color = Pal.EARTH.lightened(0.12).lerp(Color("5a4a34"), wet)
		m.poly([o + Iso.at(-1.05, -0.33) - Vector2(0, 9.5), o + Iso.at(1.05, -0.33) - Vector2(0, 9.5), o + Iso.at(1.05, 0.33) - Vector2(0, 9.5), o + Iso.at(-1.05, 0.33) - Vector2(0, 9.5)], soil)
		for x in 7:
			for y in 2:
				var b: Vector2 = o + Iso.at(-0.9 + x * 0.3, -0.16 + y * 0.32) - Vector2(0, 9)
				var c: Color = Pal.LEAF_DRY.lerp([Color("67b04a"), Color("f0c04a"), Color("4d9d63")][i], wet)
				var h: float = lerpf(4, 13, wet)
				m.line(b, b + Vector2(-3, -h * 0.8), 2, c.darkened(0.1))
				m.line(b, b + Vector2(3, -h * 0.7), 2, c.darkened(0.2))
				m.line(b, b + Vector2(0, -h), 2.4, c.lightened(0.15))


func _orchard(m: MeshPaint) -> void:
	for p: Vector2 in [Vector2(-0.75, -0.75), Vector2(0.75, -0.75), Vector2(-0.75, 0.75)]:
		_tree(m, Iso.at(p.x, p.y), Pal.LEAF_DRY.lerp(Pal.LEAF, wet), 0.9, true)
	Iso.shadow(m, Vector2.ZERO, 18)
	Iso.cylinder(m, Vector2.ZERO, 19, 11, Pal.STONE)
	m.ellipse(Vector2(0, -11), Vector2(14, 7), Pal.EARTH_DARK.lerp(Pal.WATER_LIGHT, wet), Pal.EARTH_DARK.lerp(Pal.WATER, wet))


func _bath(m: MeshPaint) -> void:
	Iso.shadow(m, Vector2.ZERO, 56, 0.38)
	Iso.box(m, Vector2(0, 2), 1.1, 1.0, 6, Pal.STONE_MID)
	Iso.box(m, Vector2(0, -4), 0.95, 0.85, 34, Color("f1dfc0"))
	var f: Vector2 = Iso.at(0, 0.85) + Vector2(0, -4)
	for i: int in [-1, 0, 1]:
		var c: Vector2 = f + Iso.HALF * i * 0.56
		m.pie(c + Vector2(0, -14), Vector2(6, 9), PI, TAU, Pal.PLUM.lerp(Pal.WATER, wet * 0.8))
		m.quad(c + Vector2(-6, -14.5), c + Vector2(6, -13.5), c + Vector2(6, 2), c + Vector2(-6, -3), Pal.PLUM.lerp(Pal.WATER, wet * 0.8), Pal.PLUM.lerp(Pal.WATER_DARK, wet * 0.8))
	Iso.dome(m, Vector2(0, -38), 26, 27, Color("3f9c9a"))
	m.line(Vector2(0, -64), Vector2(0, -73), 2.5, Pal.BRASS)
	m.ellipse(Vector2(0, -74), Vector2(3.4, 3.4), Pal.BRASS.lightened(0.3), Pal.BRASS)
	for s: float in [-1.0, 1.0]:
		var o: Vector2 = Vector2(s * 42, -4 - (6 if s > 0 else 0))
		Iso.cylinder(m, o, 8, 24, Pal.HOT.darkened(0.05) if s < 0 else Pal.COLD)
		Iso.dome(m, o + Vector2(0, -24), 8, 7, Pal.BRASS)
	if wet > 0.3:
		for i in 5:
			var k: float = fmod(spin * 0.35 + i * 0.2, 1.0)
			m.glow(Vector2(sin(i * 2.0 + spin) * 9 - 8 + i * 4, -66 - k * 44), Vector2(13, 11) * (0.5 + k), Color(1, 1, 1, 0.42 * (1.0 - k) * wet))


func _lift(m: MeshPaint) -> void:
	Iso.shadow(m, Vector2.ZERO, 44, 0.35)
	Iso.box(m, Vector2.ZERO, 0.95, 0.8, 9, Pal.STONE_MID)
	var up: float = (sin(spin * 0.7) * 0.5 + 0.5) * wet * 36.0
	var wood := Color("9b6440")
	for x: float in [-0.55, 0.55]:
		var b: Vector2 = Iso.at(x, -0.55) - Vector2(0, 8)
		m.line(b, b - Vector2(0, 82), 5, wood.darkened(0.25))
	var plate := Vector2(0, -12 - up)
	Iso.box(m, plate, 0.6, 0.5, 5, wood)
	boat(m, plate + Vector2(0, -8), 0.62, Pal.TERRACOTTA)
	for x: float in [-0.55, 0.55]:
		var b: Vector2 = Iso.at(x, 0.55) - Vector2(0, 8)
		m.line(b, b - Vector2(0, 84), 5, wood)
	Iso.box(m, Vector2(0, -88), 0.72, 0.66, 5, wood.lightened(0.1))
	Icons.gear(m, Iso.at(0.9, 0.3) + Vector2(0, -30), 17, 8, spin * 0.12, Pal.BRASS)


func _lighthouse(m: MeshPaint) -> void:
	Iso.shadow(m, Vector2.ZERO, 44, 0.4)
	Iso.cylinder(m, Vector2(0, 4), 34, 9, Pal.STONE_MID)
	var y: float = -5.0
	for i in 5:
		Iso.cylinder(m, Vector2(0, y), 23 - i * 2.2, 25, Color("f6e7cd") if i % 2 == 0 else Pal.TERRACOTTA, 23 - (i + 1) * 2.2, false)
		y -= 25
	m.quad(Vector2(-6, -24), Vector2(6, -24), Vector2(6, 5), Vector2(-6, 5), Color("6b3d33"), Color("4a2a2c"))
	Iso.cylinder(m, Vector2(0, y), 17, 4, Pal.STONE_DARK)
	if glow > 0.0:
		m.glow(Vector2(0, y - 13), Vector2(70, 60), Color(1.0, 0.86, 0.45, 0.7 * glow))
	Iso.cylinder(m, Vector2(0, y - 4), 10, 18, Color("7b6a78").lerp(Color("ffe48a"), wet), 10, false)
	Iso.dome(m, Vector2(0, y - 22), 13, 13, Color("3f7d8c"))
	m.ellipse(Vector2(0, y - 36), Vector2(3, 3), Pal.BRASS)


func _garden(m: MeshPaint) -> void:
	Iso.box(m, Vector2.ZERO, 1.25, 1.25, 7, Pal.STONE)
	var q := func(x: float, y: float) -> Vector2: return Iso.at(x, y) - Vector2(0, 7.5)
	var c: Color = Pal.DRY.lerp(Pal.LUSH, wet)
	m.poly([q.call(-1.1, -1.1), q.call(1.1, -1.1), q.call(1.1, 1.1), q.call(-1.1, 1.1)], c)
	for i in 8:
		var a: float = TAU * i / 8.0
		Icons.flower(m, q.call(cos(a) * 0.86, sin(a) * 0.86), 17, wet, [Color("e8568b"), Color("f2b23d"), Color("8c6ad6")][i % 3])
	Iso.cylinder(m, Vector2(0, -7), 21, 8, Pal.STONE)
	m.ellipse(Vector2(0, -15), Vector2(17, 8), Pal.EARTH_DARK.lerp(Pal.WATER_LIGHT, wet), Pal.EARTH_DARK.lerp(Pal.WATER, wet))
	Iso.cylinder(m, Vector2(0, -14), 4, 17, Pal.STONE)
	if wet > 0.3:
		for i in 9:
			var a: float = TAU * i / 9.0
			var k: float = fmod(spin * 0.9 + i * 0.37, 1.0)
			m.ellipse(Vector2(cos(a) * 15 * k, -33 - 34 * k * (1 - k) * 2.0 + 18 * k + sin(a) * 7 * k), Vector2(2.2, 2.6), Color(Pal.WATER_LIGHT, 0.9), Color(0, 0, 0, -1), 8)


static func boat(m: MeshPaint, o: Vector2, s: float, c: Color) -> void:
	m.line(o + Vector2(0, -6) * s, o + Vector2(0, -48) * s, 2.6 * s, Color("6b4336"))
	m.poly_grad([o + Vector2(2, -46) * s, o + Vector2(24, -16) * s, o + Vector2(2, -13) * s], [Color("fffaf0"), Color("f1dcb8"), Color("fff3da")])
	m.poly_grad([o + Vector2(-2, -40) * s, o + Vector2(-15, -16) * s, o + Vector2(-2, -13) * s], [Color("f1dcb8"), Color("d8b98c"), Color("e6cda2")])
	m.poly_grad([o + Vector2(-26, -11) * s, o + Vector2(28, -11) * s, o + Vector2(18, 4) * s, o + Vector2(-16, 4) * s], [c.lightened(0.18), c, c.darkened(0.35), c.darkened(0.2)])
	m.line(o + Vector2(-26, -11) * s, o + Vector2(28, -11) * s, 2.6 * s, c.lightened(0.4))

class_name Iso
extends RefCounted
## Three-quarter view: grid to screen, and shaded solids drawn in that view.

const HALF := Vector2(32, 16)
const STEP := 17.0


static func at(x: float, y: float, h: float = 0.0) -> Vector2:
	return Vector2((x - y) * HALF.x, (x + y) * HALF.y - h * STEP)


static func box(m: MeshPaint, o: Vector2, sx: float, sy: float, h: float, c: Color) -> void:
	var up := Vector2(0, -h)
	var a: Vector2 = o + at(-sx, -sy)
	var b: Vector2 = o + at(sx, -sy)
	var f: Vector2 = o + at(sx, sy)
	var l: Vector2 = o + at(-sx, sy)
	m.quad(l + up, f + up, f, l, c.darkened(0.14), c.darkened(0.3))
	m.quad(f + up, b + up, b, f, c.darkened(0.34), c.darkened(0.48))
	m.poly_grad(PackedVector2Array([a + up, b + up, f + up, l + up]), PackedColorArray([c.lightened(0.16), c.lightened(0.05), c, c.lightened(0.1)]))


static func gable(m: MeshPaint, o: Vector2, sx: float, sy: float, h: float, c: Color) -> void:
	var b: Vector2 = o + at(sx, -sy)
	var f: Vector2 = o + at(sx, sy)
	var l: Vector2 = o + at(-sx, sy)
	var a: Vector2 = o + at(-sx, -sy)
	var r1: Vector2 = o + at(-sx, 0) - Vector2(0, h)
	var r2: Vector2 = o + at(sx, 0) - Vector2(0, h)
	m.quad(r1, r2, b, a, c.lightened(0.1), c)
	m.poly(PackedVector2Array([b, f, r2]), Pal.STONE.darkened(0.32))
	m.quad(r1, r2, f, l, c.lightened(0.18), c.darkened(0.1))
	for i in range(1, 6):
		var k: float = i / 6.0
		m.line(r1.lerp(l, k), r2.lerp(f, k), 1.0, Color(c.darkened(0.35), 0.45))


static func cylinder(m: MeshPaint, o: Vector2, r: float, h: float, c: Color, r_top: float = -1.0, lid: bool = true) -> void:
	if r_top < 0.0:
		r_top = r
	var seg := 14
	for i in seg:
		var a: float = PI * i / seg
		var b: float = PI * (i + 1) / seg
		var ca: Color = _round_shade(c, a)
		var cb: Color = _round_shade(c, b)
		var up := Vector2(0, -h)
		m.poly_grad(PackedVector2Array([o + up + Vector2(cos(a) * r_top, sin(a) * r_top * 0.5), o + up + Vector2(cos(b) * r_top, sin(b) * r_top * 0.5),
			o + Vector2(cos(b) * r, sin(b) * r * 0.5), o + Vector2(cos(a) * r, sin(a) * r * 0.5)]),
			PackedColorArray([ca, cb, cb.darkened(0.12), ca.darkened(0.12)]), 0.5)
	if lid and r_top > 0.5:
		m.ellipse(o + Vector2(0, -h), Vector2(r_top, r_top * 0.5), c.lightened(0.12), c.lightened(0.02))


## Angle 0 is the right edge (shade), PI the left edge (light).
static func _round_shade(c: Color, a: float) -> Color:
	var k: float = a / PI
	return c.darkened(0.45 * (1.0 - k)) if k < 0.75 else c.darkened(0.11).lightened((k - 0.75) * 0.5)


static func dome(m: MeshPaint, o: Vector2, r: float, h: float, c: Color) -> void:
	var last_r: float = r
	var last_y: float = 0.0
	for i in range(1, 9):
		var a: float = PI * 0.5 * i / 8.0
		var nr: float = r * cos(a)
		var ny: float = h * sin(a)
		cylinder(m, o - Vector2(0, last_y), last_r, ny - last_y, c.lightened(0.02 * i), nr, false)
		last_r = nr
		last_y = ny


static func shadow(m: MeshPaint, o: Vector2, r: float, strength: float = 0.3) -> void:
	m.glow(o + Vector2(r * 0.35, r * 0.12), Vector2(r * 1.35, r * 0.62), Color(0.16, 0.06, 0.2, strength))

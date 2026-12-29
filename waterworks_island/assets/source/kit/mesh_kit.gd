class_name MeshKit
extends RefCounted
## Builds shaded solids from code into one mesh, so a whole building is a single draw call.
## Shapes are placed with `at` (a Transform3D), which can be changed between calls.

var at := Transform3D.IDENTITY

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


func move(x: float, y: float, z: float, turn: float = 0.0) -> MeshKit:
	at = Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z))
	return self


func vertex(p: Vector3, n: Vector3, c: Color) -> int:
	_v.append(at * p)
	_n.append((at.basis * n).normalized())
	_c.append(c)
	return _v.size() - 1


## Flat four-sided face; corners run around the edge.
func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, low: Color = Color(0, 0, 0, -1)) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.length_squared() < 0.0000001:
		n = (d - a).cross(c - a)
	n = n.normalized()
	var lo: Color = col if low.a < 0.0 else low
	var i: int = vertex(a, n, col)
	vertex(b, n, col)
	vertex(c, n, lo)
	vertex(d, n, lo)
	_i.append_array([i, i + 1, i + 2, i, i + 2, i + 3])


func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, toward: Vector3 = Vector3.ZERO) -> void:
	var n: Vector3 = (c - a).cross(b - a).normalized()
	if n.dot(toward) < 0.0:
		n = -n
	var i: int = vertex(a, n, col)
	vertex(b, n, col)
	vertex(c, n, col)
	_i.append_array([i, i + 1, i + 2])


## Box standing on `o` with chamfered, lighter edges; `top` narrows the upper face.
func box(o: Vector3, s: Vector3, c: Color, top: float = 1.0) -> void:
	var thin: float = minf(s.x, minf(s.y, s.z))
	var b: float = minf(0.08, thin * 0.24) if thin >= 0.1 else 0.0  # thin strips stay plain
	var low: Color = c.darkened(0.16)
	var trim: Color = c.lightened(0.16) if thin >= 0.1 else c
	# the corner with signs `u`, as it lies on the face that looks along `axis`
	var pt := func(u: Vector3, axis: int) -> Vector3:
		for i in 3:
			if i != axis:
				u[i] *= 1.0 - 2.0 * b / s[i]
		var up: float = (u.y + 1.0) * 0.5
		var k: float = lerpf(1.0, top, up)
		return o + Vector3(u.x * s.x * 0.5 * k, up * s.y, u.z * s.z * 0.5 * k)
	for axis in 3:
		var e: int = (axis + 1) % 3
		var f: int = (axis + 2) % 3
		for g: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = g
			var q: Array[Vector3] = []
			for w: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
				var u := Vector3.ZERO
				u[axis] = g
				u[e] = w.x
				u[f] = w.y
				q.append(pt.call(u, axis))
			_panel(q, out, o.y, s.y, low if axis == 1 and g < 0.0 else (c.lightened(0.07) if axis == 1 else c), low)
			if b == 0.0:
				continue
			for h: float in [-1.0, 1.0]:  # the four edges that run along this axis
				var u := Vector3.ZERO
				u[axis] = -1.0
				u[e] = g
				u[f] = h
				var v: Vector3 = u
				v[axis] = 1.0
				var side := Vector3.ZERO
				side[e] = g
				side[f] = h
				_flat([pt.call(u, e), pt.call(u, f), pt.call(v, f), pt.call(v, e)], side, trim)
	if b > 0.0:
		for i in 8:
			var u := Vector3(i & 1, (i >> 1) & 1, i >> 2) * 2.0 - Vector3.ONE
			_flat([pt.call(u, 0), pt.call(u, 1), pt.call(u, 2)], u, trim)


## A box face, divided when large so that baked shade has somewhere to sit.
func _panel(q: Array[Vector3], out: Vector3, y0: float, h: float, c: Color, low: Color) -> void:
	var nu: int = clampi(ceili(q[0].distance_to(q[1]) / 1.2), 1, 4)
	var nv: int = clampi(ceili(q[0].distance_to(q[3]) / 1.2), 1, 4)
	for i in nu:
		for j in nv:
			var p: Array[Vector3] = []
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u: float = float(i + d.x) / nu
				p.append(q[0].lerp(q[1], u).lerp(q[3].lerp(q[2], u), float(j + d.y) / nv))
			var at_: int = _v.size()
			_flat(p, out, c)
			if out.y == 0.0:
				for k in 4:
					_c[at_ + k] = low.lerp(c, clampf((p[k].y - y0) / h, 0.0, 1.0))


## Three or four corners with one normal, facing `out`.
func _flat(p: Array, out: Vector3, c: Color) -> void:
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
	if n.dot(out) < 0.0:
		n = -n
	var i: int = _v.size()
	for q: Vector3 in p:
		vertex(q, n, c)
	_i.append_array([i, i + 1, i + 2])
	if p.size() == 4:
		_i.append_array([i, i + 2, i + 3])


## A floor or lid of separate weathered boards, laid across x (or along it).
func planks(o: Vector3, s: Vector3, n: int, c: Color, along: bool = false) -> void:
	for i in n:
		var t: float = (i + 0.5) / n - 0.5
		var tone: Color = c.lightened(0.09 * sin(i * 2.3)) if sin(i * 2.3) > 0.0 else c.darkened(-0.13 * sin(i * 2.3))
		var drop: float = 0.014 * sin(i * 4.1)
		if along:
			box(o + Vector3(0, drop, t * s.z), Vector3(s.x * (1.0 - 0.02 * (i % 3)), s.y, s.z / n * 0.94), tone)
		else:
			box(o + Vector3(t * s.x, drop, 0), Vector3(s.x / n * 0.94, s.y, s.z * (1.0 - 0.02 * (i % 3))), tone)


## A chunky faceted boulder: a ball cut by planes, so it has broad flat faces with worn edges.
func boulder(o: Vector3, r: Vector3, c: Color, seed_: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 7919 + 17
	var cuts: Array[Plane] = [Plane(Vector3(0.12, 1, 0.08).normalized(), 0.6)]
	for i in 9:
		var a: float = TAU * (i + rng.randf_range(-0.25, 0.25)) / 5.0
		cuts.append(Plane(Vector3(cos(a), rng.randf_range(-0.1, 0.2) + 0.55 * (i / 5), sin(a)).normalized(), rng.randf_range(0.56, 0.70)))
	var soft := MeshKit.new()
	soft.blob(Vector3.ZERO, Vector3.ONE, c, c, 0.0, 0, 11, 7)
	for i in soft._v.size():
		for pass_ in 2:
			for cut in cuts:
				soft._v[i] -= cut.normal * maxf(0.0, cut.distance_to(soft._v[i]))
	for t in range(0, soft._i.size(), 3):
		var p: Array[Vector3] = []
		for j in 3:
			p.append(o + soft._v[soft._i[t + j]] * r)
		if (p[2] - p[0]).cross(p[1] - p[0]).length() > 0.00001:
			var mid: Vector3 = (p[0] + p[1] + p[2]) / 3.0 - o
			_flat(p, mid / (r * r), c.lerp(c.darkened(0.3), clampf(0.4 - mid.y / r.y * 0.7, 0.0, 1.0)))


## Leaves in one soft mass: balls (x, y, z, radius[, height]) shaded as a single crown, with leaf tufts to break the outline.
func canopy(balls: Array, hi: Color, lo: Color, seed_: int = 0, leaf: float = 0.42) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 5
	var mid := Vector3.ZERO
	var y0: float = INF
	var y1: float = -INF
	for b: Array in balls:
		var high: float = b[4] if b.size() > 4 else b[3] * 0.85
		mid += Vector3(b[0], b[1], b[2]) / balls.size()
		y0 = minf(y0, b[1] - high)
		y1 = maxf(y1, b[1] + high)
	var tone := func(p: Vector3) -> Color: return lo.lerp(hi, smoothstep(0.1, 0.85, (p.y - y0) / (y1 - y0)))
	var lit := func(p: Vector3, d: Vector3) -> Vector3: return (d * 0.5 + (p - mid).normalized() * 0.6 + Vector3(0, 0.12, 0)).normalized()
	for b: Array in balls:
		var o := Vector3(b[0], b[1], b[2])
		var r := Vector3(b[3], b[4] if b.size() > 4 else b[3] * 0.85, b[3])
		var base: int = _v.size()
		blob(o, r, hi, lo, 0.08, seed_, 9, 6)
		for i in range(base, _v.size()):
			_n[i] = lit.call(_v[i], _n[i])
			_c[i] = tone.call(_v[i])
		var n: int = int(10 + 26 * b[3] * maxf(r.y, b[3]))
		for i in n:
			var y: float = 1.0 - 2.0 * (i + 0.5) / n
			var a: float = i * 2.39996
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var p: Vector3 = o + d * r * 0.97
			var hidden := d.y < -0.6
			for other: Array in balls:
				if other != b and ((p - Vector3(other[0], other[1], other[2])) / Vector3(other[3], other[4] if other.size() > 4 else other[3] * 0.85, other[3])).length() < 0.96:
					hidden = true
			if hidden:
				continue
			var turn: float = rng.randf() * TAU
			var x: Vector3 = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
			for q in 2:
				var way: Vector3 = (x.rotated(d, turn + q * 2.3) * 0.85 + d * 0.5).normalized()
				var side: Vector3 = d.cross(way).normalized()
				var s: float = leaf * rng.randf_range(0.75, 1.25)
				var at_: int = _v.size()
				for w: Vector2 in [Vector2(0, -0.2), Vector2(0.34, 0.4), Vector2(0, 1), Vector2(-0.34, 0.4)]:
					var v: Vector3 = p + way * w.y * s + side * w.x * s
					vertex(v, lit.call(v, d), (tone.call(v) as Color).lightened(0.07 * maxf(0.0, w.y)))
				_i.append_array([at_, at_ + 1, at_ + 2, at_, at_ + 2, at_ + 3])


## Paints the finished shape: cool shade in the crevices, light on top, and a slow drift of tone across broad surfaces.
func paint(strength: float = 0.48) -> void:
	if _i.is_empty():
		return
	var solid: TriangleMesh = mesh().generate_triangle_mesh()
	var box_ := AABB(_v[0], Vector3.ZERO)
	for p in _v:
		box_ = box_.expand(p)
	var reach: float = clampf(box_.size.length() * 0.3, 0.05, 1.3)
	for i in _v.size():
		var c: Color = _c[i]
		if c.a < 1.0 and maxf(c.r, maxf(c.g, c.b)) > 0.9:  # lamps, windows and runes shine; nothing shades them
			continue
		var n: Vector3 = _n[i]
		var x: Vector3 = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var shut: float = 0.0
		for j in 20:
			var h: float = sqrt((j + 0.5) / 20.0)
			var d: Vector3 = (x.rotated(n, j * 2.39996) * h + n * sqrt(1.0 - h * h)).normalized()
			var hit: Dictionary = solid.intersect_ray(_v[i] + n * reach * 0.03, d)
			if not hit.is_empty():
				shut += maxf(0.0, 1.0 - _v[i].distance_to(hit["position"]) / reach) / 20.0
		var open: float = 1.0 - minf(1.0, shut * 1.5) * strength
		var p: Vector3 = _v[i]
		var drift: float = sin(p.x * 1.9 + p.y * 0.7) * sin(p.z * 1.6 - p.y * 1.1 + 1.0)
		var k: float = (1.0 + 0.09 * n.y + 0.035 * drift) * open
		_c[i] = Color(minf(1.0, c.r * k * lerpf(0.94, 1.0, open)), minf(1.0, c.g * k * lerpf(0.88, 1.0, open)), minf(1.0, c.b * k * lerpf(1.02, 1.0, open)), c.a)


## Turned shape: `profile` lists (radius, height) from bottom to top.
func lathe(o: Vector3, profile: PackedVector2Array, c: Color, seg: int = 14, tip: Color = Color(0, 0, 0, -1), smooth: bool = true) -> void:
	var rows: int = profile.size()
	for r in rows - 1:
		var a: Vector2 = profile[r]
		var b: Vector2 = profile[r + 1]
		var na: Vector2 = _profile_normal(profile, r) if smooth else (b - a).orthogonal()
		var nb: Vector2 = _profile_normal(profile, r + 1) if smooth else na
		var ca: Color = c if tip.a < 0.0 else c.lerp(tip, float(r) / (rows - 1))
		var cb: Color = c if tip.a < 0.0 else c.lerp(tip, float(r + 1) / (rows - 1))
		var base: int = _v.size()
		for s in seg + 1:
			var t: float = TAU * s / seg
			var d := Vector3(cos(t), 0, sin(t))
			vertex(o + d * a.x + Vector3(0, a.y, 0), d * na.x + Vector3(0, na.y, 0), ca)
			vertex(o + d * b.x + Vector3(0, b.y, 0), d * nb.x + Vector3(0, nb.y, 0), cb)
		for s in seg:
			var i: int = base + s * 2
			_i.append_array([i, i + 1, i + 3, i, i + 3, i + 2])


static func _profile_normal(p: PackedVector2Array, i: int) -> Vector2:
	var a: Vector2 = p[maxi(i - 1, 0)]
	var b: Vector2 = p[mini(i + 1, p.size() - 1)]
	var d: Vector2 = (b - a).normalized()
	return Vector2(d.y, -d.x)


func cylinder(o: Vector3, r: float, h: float, c: Color, top: float = -1.0, seg: int = 12) -> void:
	var t: float = r if top < 0.0 else top
	lathe(o, [Vector2(r, 0), Vector2(t, h)], c, seg)
	if t > 0.01:
		disc(o + Vector3(0, h, 0), t, c.lightened(0.05) if c.a == 1.0 else c, seg)


func disc(o: Vector3, r: float, c: Color, seg: int = 14) -> void:
	var base: int = vertex(o, Vector3.UP, c)
	for s in seg + 1:
		vertex(o + Vector3(cos(TAU * s / seg), 0, sin(TAU * s / seg)) * r, Vector3.UP, c)
	for s in seg:
		_i.append_array([base, base + 1 + s, base + 2 + s])


## Rounded blob; `lump` roughens it for rocks and leaves.
func blob(o: Vector3, r: Vector3, c: Color, low: Color = Color(0, 0, 0, -1), lump: float = 0.0, seed_: int = 0, seg: int = 10, rows: int = 7) -> void:
	var lo: Color = c if low.a < 0.0 else low
	var base: int = _v.size()
	for y in rows + 1:
		var a: float = PI * y / rows - PI * 0.5
		for s in seg + 1:
			var t: float = TAU * (s % seg) / seg
			var d := Vector3(cos(t) * cos(a), sin(a), sin(t) * cos(a))
			var k: float = 1.0 + lump * (sin(d.x * 5.1 + seed_) + sin(d.y * 4.3 + seed_ * 1.7) + sin(d.z * 5.7 + seed_ * 2.3)) * 0.45
			var n: Vector3 = (d / r).normalized()
			vertex(o + d * r * k, n, lo.lerp(c, clampf(d.y * 0.6 + 0.5, 0.0, 1.0)))
	for y in rows:
		for s in seg:
			var i: int = base + y * (seg + 1) + s
			_i.append_array([i, i + seg + 1, i + seg + 2, i, i + seg + 2, i + 1])


## Round tube through points, each with its own radius.
func tube(p: PackedVector3Array, radii: PackedFloat32Array, c: Color, tip: Color = Color(0, 0, 0, -1), seg: int = 8) -> void:
	var base: int = _v.size()
	var side := Vector3.RIGHT
	for i in p.size():
		var dir: Vector3 = (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		side = (side - dir * side.dot(dir))
		if side.length() < 0.05:
			side = dir.cross(Vector3.FORWARD)
		side = side.normalized()
		var other: Vector3 = dir.cross(side)
		var col: Color = c if tip.a < 0.0 else c.lerp(tip, float(i) / (p.size() - 1))
		for s in seg + 1:
			var t: float = TAU * s / seg
			var d: Vector3 = side * cos(t) + other * sin(t)
			vertex(p[i] + d * radii[i], d, col)
	for i in p.size() - 1:
		for s in seg:
			var k: int = base + i * (seg + 1) + s
			_i.append_array([k, k + 1, k + seg + 2, k, k + seg + 2, k + seg + 1])


## Pitched roof with its ridge along x, covered in thick overlapping tiles.
func gable(o: Vector3, s: Vector3, c: Color, wall: Color) -> void:
	var x: float = s.x * 0.5
	var z: float = s.z * 0.5
	var slope: float = Vector2(z, s.y).length()
	var courses: int = maxi(3, roundi(slope / 0.55))
	var across: int = maxi(4, roundi(s.x / 0.5))
	for k: float in [-1.0, 1.0]:
		var down: Vector3 = Vector3(0, -s.y, z * k).normalized()
		var out: Vector3 = Vector3(0, z, s.y * k).normalized()
		var ridge: Vector3 = o + Vector3(0, s.y, 0)
		_flat([ridge + Vector3(-x, 0, 0), ridge + Vector3(x, 0, 0), ridge + Vector3(x, 0, 0) + down * slope, ridge + Vector3(-x, 0, 0) + down * slope], out, c.darkened(0.35))
		_flat([ridge + Vector3(-x, -0.12, 0), ridge + Vector3(x, -0.12, 0), ridge + Vector3(x, -0.12, 0) + down * slope, ridge + Vector3(-x, -0.12, 0) + down * slope], -out, wall.darkened(0.35))
		for i in courses:
			for j in across:
				var w: float = s.x / across
				var shift: float = 0.5 * w * (i % 2)
				var l: float = -x + w * j + shift * (1.0 if j < across - 1 else 0.0)
				var r: float = -x + w * (j + 1) + shift * (1.0 if j < across - 1 else 0.0)
				if j == 0:
					l = -x
				if j == across - 1:
					r = x
				var tone: float = sin(i * 3.7 + j * 2.1 + k)
				var t: Color = c.lightened(0.10 * tone) if tone > 0.0 else c.darkened(-0.14 * tone)
				var a: Vector3 = ridge + down * slope * i / courses + out * 0.02
				var b: Vector3 = ridge + down * (slope * (i + 1) / courses + 0.07) + out * (0.13 + 0.012 * tone)
				var gap: float = 0.018
				var al: Vector3 = a + Vector3(l + gap, 0, 0)
				var ar: Vector3 = a + Vector3(r - gap, 0, 0)
				var bl: Vector3 = b + Vector3(l + gap, 0, 0)
				var br: Vector3 = b + Vector3(r - gap, 0, 0)
				var bm: Vector3 = (bl + br) * 0.5 + down * 0.05
				_flat([al, ar, br, bl], out, t)
				_flat([bl, br, bm], out, t.lightened(0.08))
				_flat([bl, bm, bm - out * 0.12, bl - out * 0.12], down, t.darkened(0.25))
				_flat([bm, br, br - out * 0.12, bm - out * 0.12], down, t.darkened(0.25))
				_flat([al, bl, bl - out * 0.12, al - out * 0.02], Vector3.LEFT, t.darkened(0.18))
				_flat([ar, br, br - out * 0.12, ar - out * 0.02], Vector3.RIGHT, t.darkened(0.18))
	for side: float in [-1.0, 1.0]:
		_flat([o + Vector3(side * x * 0.92, 0, -z * 0.9), o + Vector3(side * x * 0.92, s.y * 0.92, 0), o + Vector3(side * x * 0.92, 0, z * 0.9)], Vector3(side, 0, 0), wall)
	var caps: int = maxi(3, roundi(s.x / 0.7))
	for i in caps:
		box(o + Vector3(-x + s.x * (i + 0.5) / caps, s.y - 0.06, 0), Vector3(s.x / caps * 1.02, 0.2, 0.34), c.darkened(0.12 + 0.06 * (i % 2)), 0.9)


func mesh() -> ArrayMesh:
	for t in range(0, _i.size(), 3):  # turn every triangle to face the way its corners' normals point
		var a: int = _i[t]
		var b: int = _i[t + 1]
		var c: int = _i[t + 2]
		if (_v[c] - _v[a]).cross(_v[b] - _v[a]).dot(_n[a] + _n[b] + _n[c]) < 0.0:
			_i[t + 1] = c
			_i[t + 2] = b
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _v
	data[Mesh.ARRAY_NORMAL] = _n
	data[Mesh.ARRAY_COLOR] = _c
	data[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return m


func is_empty() -> bool:
	return _i.is_empty()


func node(material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh()
	m.material_override = material
	return m

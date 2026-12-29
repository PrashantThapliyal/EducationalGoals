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


## Box standing on `o`; `top` narrows the upper face.
func box(o: Vector3, s: Vector3, c: Color, top: float = 1.0) -> void:
	var x: float = s.x * 0.5
	var z: float = s.z * 0.5
	var p: Array[Vector3] = [Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z)]
	var q: Array[Vector3] = []
	for v in p:
		q.append(o + Vector3(v.x * top, s.y, v.z * top))
	for i in 4:
		p[i] += o
	var low: Color = c.darkened(0.12)
	low.a = c.a
	for i in 4:
		var j: int = (i + 1) % 4
		face(q[j], q[i], p[i], p[j], c, low)
	face(q[0], q[1], q[2], q[3], c.lightened(0.06) if c.a == 1.0 else c)
	face(p[3], p[2], p[1], p[0], low)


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


## Pitched roof with its ridge along x.
func gable(o: Vector3, s: Vector3, c: Color, wall: Color) -> void:
	var x: float = s.x * 0.5
	var z: float = s.z * 0.5
	var r1: Vector3 = o + Vector3(-x, s.y, 0)
	var r2: Vector3 = o + Vector3(x, s.y, 0)
	for k: float in [-1.0, 1.0]:
		var e1: Vector3 = o + Vector3(-x * 1.0, 0, z * k)
		var e2: Vector3 = o + Vector3(x * 1.0, 0, z * k)
		if k > 0:
			face(r1, r2, e2, e1, c.lightened(0.08), c.darkened(0.08))
		else:
			face(r2, r1, e1, e2, c.lightened(0.08), c.darkened(0.08))
		for i in range(1, 5):  # courses of tiles
			var t: float = i / 5.0
			box(r1.lerp(e1, t).lerp(r2.lerp(e2, t), 0.5) - Vector3(0, 0.01, 0), Vector3(s.x + 0.04, 0.08, 0.09), c.darkened(0.14))
		tri(Vector3(o.x + x * 0.94, o.y, o.z + z * k * 0.9), Vector3(o.x + x * 0.94, o.y + s.y * 0.92, o.z), Vector3(o.x + x * 0.94, o.y, o.z), wall, Vector3.RIGHT)
		tri(Vector3(o.x - x * 0.94, o.y, o.z + z * k * 0.9), Vector3(o.x - x * 0.94, o.y + s.y * 0.92, o.z), Vector3(o.x - x * 0.94, o.y, o.z), wall, Vector3.LEFT)
	box(o + Vector3(0, s.y - 0.06, 0), Vector3(s.x + 0.1, 0.16, 0.2), c.darkened(0.2))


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

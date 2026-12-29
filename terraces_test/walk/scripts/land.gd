class_name Land
extends RefCounted
## The hillside: height and wear worked out once on a grid, then read back for walking and for the camera.

const HALF := 66.0
const CELL := 0.75
const PATH := [Vector2(-1, 33), Vector2(-3, 25), Vector2(2, 16), Vector2(5, 8), Vector2(1, 0), Vector2(-2, -7), Vector2(0, -14), Vector2(0, -20)]
const STREAM := [Vector2(15, -60), Vector2(14, -40), Vector2(12, -29), Vector2(20, -20), Vector2(22, -9), Vector2(17, 4), Vector2(19, 16), Vector2(23, 42)]
const FEED := [Vector2(12.5, -27.5), Vector2(6, -25.4), Vector2(0, -23.4)]
const LEFT := [Vector2(-0.8, -22.6), Vector2(-4, -19.2), Vector2(-19.6, -18.6)]
const RIGHT := [Vector2(0.8, -22.6), Vector2(4, -19.2), Vector2(18, -18.6)]
const FIELDS := [Rect2(-19.4, -17.8, 4.6, 6.6), Rect2(-13.6, -17.8, 4.6, 6.6), Rect2(-8.4, -17.8, 4.6, 6.6), Rect2(2.8, -17.8, 4.6, 6.6), Rect2(8.0, -17.8, 4.6, 6.6), Rect2(13.2, -17.8, 4.6, 6.6)]
const FLAT := [Vector3(-13, 3, 5.5), Vector3(-9.5, 14, 5.0), Vector3(11.5, -1, 5.0)]  # house places: x, z, radius

var n := int(HALF * 2.0 / CELL) + 1
var h := PackedFloat32Array()
var _noise := FastNoiseLite.new()
var stream: PackedVector2Array
var path: PackedVector2Array


func _init() -> void:
	_noise.seed = 7
	_noise.frequency = 0.045
	path = smooth(PATH)
	stream = smooth(STREAM)
	h.resize(n * n)
	for j in n:
		for i in n:
			h[j * n + i] = _shape(Vector2(i * CELL - HALF, j * CELL - HALF))


static func smooth(points: Array) -> PackedVector2Array:
	var c := Curve2D.new()
	for i in points.size():
		var t: Vector2 = ((points[mini(i + 1, points.size() - 1)] as Vector2) - (points[maxi(i - 1, 0)] as Vector2)) / 6.0
		c.add_point(points[i], -t, t)
	return c.tessellate_even_length(4, 1.0)


static func away(p: Vector2, line: PackedVector2Array) -> float:
	var best := 1e9
	for i in line.size() - 1:
		best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return sqrt(best)


## How far along a line the nearest point is, from 0 to 1.
func _along(p: Vector2, line: PackedVector2Array) -> float:
	var best := 1e9
	var at_ := 0.0
	var total := 0.0
	for i in line.size() - 1:
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
		if p.distance_squared_to(q) < best:
			best = p.distance_squared_to(q)
			at_ = total + line[i].distance_to(q)
		total += line[i].distance_to(line[i + 1])
	return at_ / total


func _slope(z: float) -> float:
	var knots := [[-70.0, 26.0], [-44.0, 15.0], [-32.0, 9.4], [-24.0, 7.3], [-10.0, 6.4], [-3.0, 5.4], [10.0, 3.3], [24.0, 1.7], [31.0, 0.7], [38.0, -1.0], [66.0, -6.5]]
	for k in knots.size() - 1:
		if z <= knots[k + 1][0]:
			return lerpf(knots[k][1], knots[k + 1][1], smoothstep(knots[k][0], knots[k + 1][0], z) * 0.5 + 0.5 * inverse_lerp(knots[k][0], knots[k + 1][0], z))
	return -6.5


func _shape(p: Vector2) -> float:
	var y: float = _slope(p.y)
	var shore: float = smoothstep(36.0, 18.0, p.y)
	y += pow(maxf(absf(p.x) - 27.0, 0.0), 1.35) * 0.22 * shore
	var near_path: float = away(p, path)
	y += _noise.get_noise_2dv(p) * 1.3 * smoothstep(1.5, 7.0, near_path) * shore
	for f: Vector3 in FLAT:
		y = lerpf(_slope(f.y), y, smoothstep(f.z * 0.75, f.z * 1.25, p.distance_to(Vector2(f.x, f.y))))
	for r: Rect2 in FIELDS:
		var out: Vector2 = (p - r.get_center()).abs() - r.size * 0.5
		y = lerpf(6.35, y, smoothstep(0.1, 1.6, maxf(out.x, out.y)))
	y -= 0.75 * smoothstep(2.6, 0.9, away(p, stream))
	# channels are laid to an even fall, with the ground levelled beside them
	for c: Array in [[FEED, 8.1, 7.35], [LEFT, 7.2, 6.75], [RIGHT, 7.2, 6.75]]:
		var line := PackedVector2Array(c[0])
		var d: float = away(p, line)
		if d < 3.0:
			var bed: float = lerpf(c[1], c[2], _along(p, line))
			y = lerpf(bed, y, smoothstep(1.0, 3.0, d)) - 0.32 * smoothstep(1.1, 0.4, d)
	return y


func at(p: Vector2) -> float:
	var g: Vector2 = ((p + Vector2(HALF, HALF)) / CELL).clamp(Vector2.ZERO, Vector2(n - 1.001, n - 1.001))
	var i := int(g.x)
	var j := int(g.y)
	var f := Vector2(g.x - i, g.y - j)
	return lerpf(lerpf(h[j * n + i], h[j * n + i + 1], f.x), lerpf(h[(j + 1) * n + i], h[(j + 1) * n + i + 1], f.x), f.y)


func tilt(p: Vector2) -> Vector3:
	return Vector3(at(p - Vector2(0.6, 0)) - at(p + Vector2(0.6, 0)), 1.2, at(p - Vector2(0, 0.6)) - at(p + Vector2(0, 0.6))).normalized()


func in_field(p: Vector2, grow := 0.0) -> bool:
	for r: Rect2 in FIELDS:
		if r.grow(grow).has_point(p):
			return true
	return false


func surface(p: Vector2) -> String:
	if at(p) < 1.25:
		return "sand"
	return "stone" if away(p, path) < 1.1 else "grass"


func mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for j in n:
		for i in n:
			var p := Vector2(i * CELL - HALF, j * CELL - HALF)
			v.append(Vector3(p.x, h[j * n + i], p.y))
			nn.append(tilt(p))
			c.append(Color(smoothstep(1.7, 0.8, away(p, path)), 0.0, smoothstep(3.2, 1.6, away(p, stream)), 1.0))
			if i < n - 1 and j < n - 1:
				var k: int = j * n + i
				ix.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func picture() -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, h.to_byte_array()))


## A strip of water along a line. UV.x is metres from the start.
func ribbon(line: PackedVector2Array, wide: float, lift: float) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := 0.0
	var ys: Array[float] = []
	for i in line.size():
		var y: float = at(line[i]) + lift
		ys.append(y if i == 0 else minf(y, ys[i - 1]))  # water never runs uphill
	for i in line.size():
		var d: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
		if i > 0:
			far += line[i].distance_to(line[i - 1])
		for s: float in [-1.0, 1.0]:
			t.set_uv(Vector2(far, s * 0.5 + 0.5))
			t.set_normal(Vector3.UP)
			t.add_vertex(Vector3(line[i].x + d.x * s * wide, ys[i], line[i].y + d.y * s * wide))
		if i > 0:
			var k: int = i * 2
			for q in [k - 2, k - 1, k, k - 1, k + 1, k]:
				t.add_index(q)
	return t.commit()

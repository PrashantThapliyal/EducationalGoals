class_name Terrain
extends RefCounted
## The shape of the land: heights, slopes, decks to walk on, and routes between points.
## No drawing here except the ground mesh, so tests can use it on its own.

const STEEP := 1.25      # rise per metre that can still be walked
const DEEPEST := -0.55   # how far she wades
const CELL := 1.0

var n: int
var half: float
var heights := PackedFloat32Array()
var wear := PackedByteArray()
var decks: Array[Dictionary] = []    # {from, to, h, w}: jetty and bridge
var paving: Array[Vector4] = []      # round stone floors around places: x, z, radius, height
var beds: Dictionary = {}       # raised beds to walk on: id -> {"at", "half", "h", "things"}
var solids: Array[Vector3] = []      # x, z, radius
var _grid := AStarGrid2D.new()
var _buckets: Dictionary = {}


static func load_from(data: Dictionary) -> Terrain:
	var t := Terrain.new()
	t.n = int(data["samples"])
	t.half = data["half"]
	var raw: PackedByteArray = FileAccess.get_file_as_bytes("res://data/ground.bin")
	var count: int = t.n * t.n
	t.heights.resize(count)
	for i in count:
		t.heights[i] = raw.decode_u16(i * 2) * 0.001 - 10.0
	t.wear = raw.slice(count * 2)
	for k: String in ["jetty", "bridge"]:
		var d: Dictionary = data[k]
		t.decks.append({"from": Vector2(d["from"][0], d["from"][1]), "to": Vector2(d["to"][0], d["to"][1]), "h": float(d["h"]), "w": float(d["w"])})
	return t


func ground(x: float, z: float) -> float:
	var fx: float = clampf(x + half, 0.0, n - 1.001)
	var fz: float = clampf(z + half, 0.0, n - 1.001)
	var i: int = int(fz) * n + int(fx)
	var u: float = fx - int(fx)
	var v: float = fz - int(fz)
	return lerpf(lerpf(heights[i], heights[i + 1], u), lerpf(heights[i + n], heights[i + n + 1], u), v)


## Height underfoot, counting decks. `feet` keeps someone under a bridge under it.
func floor_at(p: Vector2, feet: float = 99.0) -> float:
	var h: float = ground(p.x, p.y)
	for s in paving:  # solid right down, so it is a wall to someone standing lower
		if Vector2(p.x - s.x, p.y - s.y).length_squared() < s.z * s.z:
			h = maxf(h, s.w)
	for b: Dictionary in beds.values():
		var off: Vector2 = (p - (b["at"] as Vector2)).abs() - (b["half"] as Vector2)
		if off.x < 0.0 and off.y < 0.0 and feet > b["h"] - 0.7:
			h = maxf(h, b["h"])
	for d in decks:
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, d["from"], d["to"])
		if p.distance_to(q) < d["w"] and d["h"] > h and feet > d["h"] - 0.7:
			h = d["h"]
	return h


func on_deck(p: Vector2) -> bool:
	return floor_at(p) > ground(p.x, p.y) + 0.02


func normal(x: float, z: float) -> Vector3:
	return Vector3(ground(x - 0.5, z) - ground(x + 0.5, z), 1.0, ground(x, z - 0.5) - ground(x, z + 0.5)).normalized()


func steepness(x: float, z: float) -> float:
	return Vector2(ground(x + 0.5, z) - ground(x - 0.5, z), ground(x, z + 0.5) - ground(x, z - 0.5)).length()


func add_solid(x: float, z: float, r: float) -> void:
	solids.append(Vector3(x, z, r))
	var lo := Vector2i(((Vector2(x, z) - Vector2(r, r)) / 6.0).floor())
	var hi := Vector2i(((Vector2(x, z) + Vector2(r, r)) / 6.0).floor())
	for a in range(lo.x, hi.x + 1):
		for b in range(lo.y, hi.y + 1):
			_buckets.get_or_add(Vector2i(a, b), []).append(solids.size() - 1)


## Slides a point out of anything solid.
func push_out(p: Vector2, r: float) -> Vector2:
	for b: Dictionary in beds.values():  # cisterns and rocks on a bed
		if p.distance_squared_to(b["at"]) < 36.0:
			for q: Vector2 in b["things"]:
				if p.distance_to(q) < 0.45 + r:
					p = q + (q.direction_to(p) if p != q else Vector2.RIGHT) * (0.45 + r)
	for i: int in _buckets.get(Vector2i((p / 6.0).floor()), []):
		var s: Vector3 = solids[i]
		var d: Vector2 = p - Vector2(s.x, s.y)
		var gap: float = s.z + r
		if d.length_squared() < gap * gap:
			p = Vector2(s.x, s.y) + (d.normalized() if d.length() > 0.001 else Vector2.RIGHT) * gap
	return p


func can_stand(p: Vector2) -> bool:
	if on_deck(p):
		return true
	return ground(p.x, p.y) > DEEPEST and steepness(p.x, p.y) < STEEP


# --- finding the way ---------------------------------------------------------

func build_routes() -> void:
	_grid.region = Rect2i(0, 0, n, n)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for z in n:
		for x in n:
			var i: int = z * n + x
			var h: float = heights[i]
			var shut: bool = h < DEEPEST + 0.25 or x == 0 or z == 0 or x == n - 1 or z == n - 1
			if not shut:
				var sx: float = (heights[i + 1] - heights[i - 1]) * 0.5
				var sz: float = (heights[i + n] - heights[i - n]) * 0.5
				shut = sx * sx + sz * sz > STEEP * STEEP * 0.72
			if shut:
				_grid.set_point_solid(Vector2i(x, z))
			else:
				_grid.set_point_weight_scale(Vector2i(x, z), 1.6 - 0.6 * wear[i] / 255.0)
	for d in decks:
		var a: Vector2 = d["from"]
		var b: Vector2 = d["to"]
		var steps: int = int(a.distance_to(b) * 2.0)
		for k in steps + 1:
			var c := Vector2i((a.lerp(b, float(k) / steps) + Vector2(half, half)).round())
			for o: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
				if on_deck(Vector2(c + o) - Vector2(half, half)):
					_grid.set_point_solid(c + o, false)
	for s in paving:  # the floor itself is open; where the land lies well below its rim there is no way up
		for z in range(int(floor(s.y - s.z - 2.0 + half)), int(ceil(s.y + s.z + 2.0 + half)) + 1):
			for x in range(int(floor(s.x - s.z - 2.0 + half)), int(ceil(s.x + s.z + 2.0 + half)) + 1):
				if not _grid.is_in_boundsv(Vector2i(x, z)):
					continue
				var far: float = Vector2(x - half - s.x, z - half - s.y).length()
				if far < s.z:
					_grid.set_point_solid(Vector2i(x, z), false)
				elif far < s.z + 1.5 and heights[z * n + x] < s.w - 0.5:
					_grid.set_point_solid(Vector2i(x, z))
	for s in solids:
		var r: float = s.z + 0.35
		for z in range(int(floor(s.y - r + half)), int(ceil(s.y + r + half)) + 1):
			for x in range(int(floor(s.x - r + half)), int(ceil(s.x + r + half)) + 1):
				if _grid.is_in_boundsv(Vector2i(x, z)) and Vector2(x - half - s.x, z - half - s.y).length() < r:
					_grid.set_point_solid(Vector2i(x, z))


func _open_cell(p: Vector2, reach: int) -> Vector2i:
	var c := Vector2i((p + Vector2(half, half)).round())
	for r in reach + 1:
		var best := Vector2i(-1, -1)
		var best_d: float = INF
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var q: Vector2i = c + Vector2i(x, z)
				if maxi(absi(x), absi(z)) == r and _grid.is_in_boundsv(q) and not _grid.is_point_solid(q):
					var d: float = (Vector2(q) - Vector2(half, half)).distance_to(p)
					if d < best_d:
						best_d = d
						best = q
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a: Vector2i = _open_cell(from, 3)
	var b: Vector2i = _open_cell(to, 4)
	var out := PackedVector2Array()
	if a.x < 0 or b.x < 0:
		return out
	var cells: Array[Vector2i] = _grid.get_id_path(a, b)
	if cells.is_empty():
		return out
	# keep only the corners that matter
	var i: int = 0
	while i < cells.size() - 1:
		var j: int = mini(i + 14, cells.size() - 1)
		while j > i + 1 and not _clear(cells[i], cells[j]):
			j -= 1
		out.append(Vector2(cells[j]) - Vector2(half, half))
		i = j
	return out


func _clear(a: Vector2i, b: Vector2i) -> bool:
	var steps: int = int(Vector2(a).distance_to(Vector2(b)) * 2.0)
	for k in steps:
		var p: Vector2 = Vector2(a).lerp(Vector2(b), float(k) / steps)
		var c := Vector2i(p.round())
		if _grid.is_point_solid(c) or _grid.is_point_solid(Vector2i(p.floor())) or _grid.is_point_solid(Vector2i(p.ceil())):
			return false
	return true


# --- drawing -----------------------------------------------------------------

func mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var norm := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	v.resize(n * n)
	norm.resize(n * n)
	col.resize(n * n)
	for z in n:
		for x in n:
			var i: int = z * n + x
			v[i] = Vector3(x - half, heights[i], z - half)
			var l: float = heights[i - 1] if x > 0 else heights[i]
			var r: float = heights[i + 1] if x < n - 1 else heights[i]
			var u: float = heights[i - n] if z > 0 else heights[i]
			var d: float = heights[i + n] if z < n - 1 else heights[i]
			norm[i] = Vector3(l - r, 2.0, u - d).normalized()
			col[i] = Color(wear[i] / 255.0, 0, 0)
			if x < n - 1 and z < n - 1 and maxf(maxf(heights[i], heights[i + 1]), maxf(heights[i + n], heights[i + n + 1])) > -3.0:
				# split each square along its flatter diagonal, so cliffs stay smooth
				if absf(heights[i] - heights[i + n + 1]) < absf(heights[i + 1] - heights[i + n]):
					idx.append_array([i, i + 1, i + n + 1, i, i + n + 1, i + n])
				else:
					idx.append_array([i, i + 1, i + n, i + 1, i + n + 1, i + n])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = norm
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func texture() -> ImageTexture:
	var img: Image = Image.create_from_data(n, n, false, Image.FORMAT_RF, heights.to_byte_array())
	img.convert(Image.FORMAT_RH)  # half floats can be blended on every device
	return ImageTexture.create_from_image(img)

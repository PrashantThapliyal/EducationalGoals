class_name ChannelBed
extends Node3D
## A raised bed on the island with channels cut into it. It draws a FlowNetwork: trenches in the earth, water that
## runs along them, and glass cisterns that fill. It stays on the island, so what was dug can be seen afterwards.

const CELL := 1.15
const HIGH := 0.45
const DEEP := 0.36
const FINE := 6                  # ground samples along one cell
const GLASS := 1.4               # height of the inside of a cistern

var net: FlowNetwork
var gate := true                 # open: water runs
var levels: Dictionary = {}      # cell -> height shown now, 0 to 1
var guess: Dictionary = {}       # cell -> height the player expects

var _solid: ShaderMaterial
var _earth := ShaderMaterial.new()
var _stream := ShaderMaterial.new()
var _pool := ShaderMaterial.new()
var _lit: ShaderMaterial
var _glass := StandardMaterial3D.new()
var _mark := StandardMaterial3D.new()
var _ground := MeshInstance3D.new()
var _water := MeshInstance3D.new()
var _things := Node3D.new()
var _basins: Dictionary = {}     # cell -> its nodes
var _far: Dictionary = {}        # cell -> cells the water travels to get there
var _front: float = 0.0
var _lush: float = 0.0
var _t: float = 0.0


static func make(solid: ShaderMaterial, lands: PackedVector4Array) -> ChannelBed:
	var b := ChannelBed.new()
	b._solid = solid
	b._lit = solid.duplicate()
	b._lit.set_shader_parameter("glow", 0.6)
	b._earth.shader = preload("res://shaders/bed.gdshader")
	b._earth.set_shader_parameter("lands", lands)
	b._stream.shader = preload("res://shaders/stream.gdshader")
	b._stream.set_shader_parameter("bank", 0.35)
	b._stream.set_shader_parameter("speed", 1.6)
	b._pool.shader = preload("res://shaders/pool.gdshader")
	b._pool.set_shader_parameter("fill", 1.0)
	b._glass.albedo_color = Color(0.75, 0.9, 0.95, 0.22)
	b._glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b._glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b._mark.albedo_color = Color("f4efe2")
	b._mark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b._ground.material_override = b._earth
	b._water.material_override = b._stream
	b._water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n: Node3D in [b._ground, b._water, b._things]:
		b.add_child(n)
	return b


## Half the width and depth of the bed with its rim, for walking on it.
func half() -> Vector2:
	return Vector2(net.size) * CELL * 0.5 + Vector2(0.36, 0.36)


## The middle of a cell, in the world.
func spot(c: Vector2, up: float = 0.0) -> Vector3:
	return global_position + _local(c, up)


func _local(c: Vector2, up: float = 0.0) -> Vector3:
	return Vector3((c.x - (net.size.x - 1) * 0.5) * CELL, HIGH + up, (c.y - (net.size.y - 1) * 0.5) * CELL)


func cell_at(p: Vector3) -> Vector2:
	var q: Vector3 = p - global_position
	return Vector2(q.x, q.z) / CELL + Vector2(net.size - Vector2i.ONE) * 0.5


func show_net(n: FlowNetwork) -> void:
	net = n
	levels.clear()
	guess.clear()
	gate = true
	_front = 0.0
	refresh_things()
	refresh()


## Redraws earth and water after digging. Water sets out again from the cell that changed.
func refresh(from := Vector2i(-1, -1)) -> void:
	_far.clear()
	_walk(net.source, 0.0)
	_front = minf(_front, _far.get(from, 0.0) if from.x >= 0 else 0.0)
	_ground.mesh = _earth_mesh()
	_water.mesh = _water_mesh()


## Fills everything at once, for a bed that was mended before.
func settle() -> void:
	_front = 99.0
	for c: Vector2i in net.basins:
		levels[c] = Frac.to_f(net.flow_at(c))


func _walk(c: Vector2i, d: float) -> void:
	if _far.get(c, -1.0) >= d:
		return
	_far[c] = d
	for n: Vector2i in net.outs(c):
		_walk(n, d + 1.0)


func arrived(c: Vector2i) -> bool:
	return gate and _front >= float(_far.get(c, 99.0)) - 0.4


func settled() -> bool:
	return _basins.keys().all(func(c: Vector2i) -> bool: return arrived(c) and absf(levels.get(c, 0.0) - Frac.to_f(net.flow_at(c))) < 0.02)


func _process(delta: float) -> void:
	if net == null or not is_visible_in_tree():
		return
	_t += delta
	_front = _front + delta * 9.0 if gate else 0.0
	_stream.set_shader_parameter("filled", _front * CELL + 0.3 if gate else -1.0)
	var green: float = 0.0
	for c: Vector2i in net.basins:
		var goal: float = Frac.to_f(net.flow_at(c)) if arrived(c) else 0.0
		levels[c] = lerpf(levels.get(c, 0.0), goal, 1.0 - exp(-delta * 4.0))
		var good: bool = net.basins[c].has("need") and net.basin_ok(c) and arrived(c)
		green += (1.0 if good or net.basins[c].has("piece") else 0.0) / net.basins.size()
		_show_basin(c, levels[c], good, delta)
	_lush = lerpf(_lush, green, 1.0 - exp(-delta * 2.5))
	_earth.set_shader_parameter("lush", _lush * 0.9)


# --- things that stand on the bed -------------------------------------------------

func refresh_things() -> void:
	for n in _things.get_children():
		n.queue_free()
	_basins.clear()
	var spout: Node3D = Assets.scene("spout", _solid)
	Assets.dress(spout.find_child("pool", true, false), _pool)
	spout.position = _local(Vector2(net.source))
	_things.add_child(spout)
	for c: Vector2i in net.blocked:
		var v: int = c.x * 3 + c.y
		var rock: Node3D = Assets.scene("rock_%d" % (v % 3), _solid)
		rock.scale = Vector3.ONE * (0.4 + 0.03 * (v % 4))
		rock.rotation.y = v * 1.7
		rock.position = _local(Vector2(c), -0.03)
		_things.add_child(rock)
	for c: Vector2i in net.basins:
		_add_basin(c)


func _tube(r: float, h: float, mat: Material) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 20
	m.rings = 0
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _add_basin(c: Vector2i) -> void:
	var data: Dictionary = net.basins[c]
	var o := Node3D.new()
	o.position = _local(Vector2(c))
	_things.add_child(o)
	var b: Dictionary = {"node": o, "tops": [], "good": 0.0}
	_basins[c] = b
	if data.has("piece"):
		_add_piece(b, data["piece"])
		return
	o.add_child(Assets.scene("cistern", _solid))
	b["water"] = _tube(0.35, 1.0, _pool)
	o.add_child(b["water"])
	var glass: MeshInstance3D = _tube(0.38, GLASS, _glass)
	glass.position.y = 0.16 + GLASS * 0.5
	o.add_child(glass)
	var homes: int = int(data.get("homes", 0))
	if homes == 0 and not data.has("label") and not data.has("ask") and not data.has("plain"):
		var ring: Node3D = Assets.scene("level_ring", _solid)
		ring.position.y = 0.16 + GLASS * Frac.to_f(Frac.parse(data["need"]))
		o.add_child(ring)
	if data.has("ask"):
		b["mark"] = Assets.scene("level_ring", _mark)
		o.add_child(b["mark"])
	var tops: int = homes if homes > 0 else 3
	for i in tops:
		var n: Node3D
		if homes > 0:
			n = Assets.scene("house_%d" % (i % 6), _solid)
			n.scale = Vector3.ONE * 0.1
			var row: int = 3 if homes > 3 else homes
			n.position = Vector3((i % row - (mini(row, homes) - 1) * 0.5) * 0.46, 1.66, (i / row) * -0.42 + (0.2 if homes > 3 else 0.0))
			n.set_meta("base", 0.1)
		else:
			n = Assets.scene("wildflower", _solid)
			n.position = Vector3((i - 1) * 0.24, 1.66, 0.06 * (i % 2))
			n.set_meta("base", [1.15, 1.6, 1.0][i])
		o.add_child(n)
		b["tops"].append(n)


func _show_basin(c: Vector2i, level: float, good: bool, delta: float) -> void:
	var b: Dictionary = _basins.get(c, {})
	if b.is_empty():
		return
	if b.has("piece"):
		_show_piece(b, level, delta)
		return
	var water: MeshInstance3D = b["water"]
	var h: float = GLASS * clampf(level, 0.0, 1.0)
	water.visible = h > 0.01
	water.scale.y = maxf(h, 0.01)
	water.position.y = 0.16 + h * 0.5
	if b.has("mark"):
		(b["mark"] as Node3D).position.y = 0.16 + GLASS * float(guess.get(c, 0.0))
	if good and b["good"] == 0.0:
		b["good"] = 0.001
		for n: Node3D in b["tops"]:
			if net.basins[c].has("homes"):
				Assets.dress(n, _lit)
	elif not good and b["good"] > 0.0:
		b["good"] = 0.0
		for n: Node3D in b["tops"]:
			Assets.dress(n, _solid)
	if good:
		b["good"] = minf(1.0, b["good"] + delta * 1.6)
	var k: float = b["good"]
	for i in b["tops"].size():
		var n: Node3D = b["tops"][i]
		var base: float = n.get_meta("base")
		var pop: float = 1.0 + 0.35 * sin(k * PI)
		n.scale = Vector3.ONE * base * (pop if net.basins[c].has("homes") else lerpf(0.3, 1.0, k) * pop)


func _add_piece(b: Dictionary, piece: String) -> void:
	b["piece"] = piece
	var o: Node3D = b["node"]
	match piece:
		"fountain":
			var n: Node3D = Assets.scene("spout", _solid)
			Assets.dress(n.find_child("pool", true, false), _pool)
			o.add_child(n)
		"flower":
			for i in 7:
				var n: Node3D = Assets.scene("wildflower", _solid)
				n.position = Vector3(cos(i * 2.4) * 0.1 * sqrt(i * 2.0), 0, sin(i * 2.4) * 0.1 * sqrt(i * 2.0))
				o.add_child(n)
				b["tops"].append(n)
		"mill":
			var n: Node3D = Assets.scene("house_2", _solid)
			n.scale = Vector3.ONE * 0.17
			o.add_child(n)
			var w: Node3D = Assets.scene("gear", _solid)
			w.position = Vector3(0, 0.42, 0.42)
			w.scale = Vector3.ONE * 0.8
			o.add_child(w)
			b["tops"].append(w)


func _show_piece(b: Dictionary, f: float, delta: float) -> void:
	for n: Node3D in b["tops"]:
		if b["piece"] == "mill":
			n.rotate_object_local(Vector3.BACK, delta * 5.0 * f)
		else:
			n.scale = Vector3.ONE * (0.5 + 1.9 * sqrt(f))


# --- earth and water --------------------------------------------------------------

func _earth_mesh() -> ArrayMesh:
	var nx: int = net.size.x * FINE + 1
	var nz: int = net.size.y * FINE + 1
	var cut := PackedFloat32Array()  # how close to a channel, in cells
	cut.resize(nx * nz)
	cut.fill(9.0)
	for a: Vector2i in net.links:
		for b: Vector2i in net.outs(a):
			var p := Vector2(a)
			var q := Vector2(b)
			var x0: int = maxi(0, int((minf(p.x, q.x) + 0.5 - 0.55) * FINE))
			var x1: int = mini(nx - 1, int((maxf(p.x, q.x) + 0.5 + 0.55) * FINE) + 1)
			var z0: int = maxi(0, int((minf(p.y, q.y) + 0.5 - 0.55) * FINE))
			var z1: int = mini(nz - 1, int((maxf(p.y, q.y) + 0.5 + 0.55) * FINE) + 1)
			for z in range(z0, z1 + 1):
				for x in range(x0, x1 + 1):
					var c := Vector2(float(x) / FINE - 0.5, float(z) / FINE - 0.5)
					var d: float = c.distance_to(Geometry2D.get_closest_point_to_segment(c, p, q))
					var i: int = z * nx + x
					if d < cut[i]:
						cut[i] = d
	var v := PackedVector3Array()
	var norm := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for z in nz:
		for x in nx:
			var d: float = cut[z * nx + x]
			var c := Vector2(float(x) / FINE - 0.5, float(z) / FINE - 0.5)
			var y: float = -DEEP * smoothstep(0.36, 0.2, d) + 0.05 * smoothstep(0.55, 0.42, d) + 0.012 * sin(c.x * 5.1 + c.y * 3.7)
			v.append(_local(c, y))
			uv.append(c + Vector2(0.5, 0.5))
			col.append(Color(smoothstep(0.46, 0.3, d), 0, 0))
	for z in nz:
		for x in nx:
			var i: int = z * nx + x
			var l: Vector3 = v[i - 1] if x > 0 else v[i]
			var r: Vector3 = v[i + 1] if x < nx - 1 else v[i]
			var u: Vector3 = v[i - nx] if z > 0 else v[i]
			var d: Vector3 = v[i + nx] if z < nz - 1 else v[i]
			norm.append((d - u).cross(r - l).normalized())
			if x < nx - 1 and z < nz - 1:
				idx.append_array([i, i + 1, i + nx + 1, i, i + nx + 1, i + nx])
	# a dry-stone rim
	var w: float = net.size.x * CELL * 0.5
	var h: float = net.size.y * CELL * 0.5
	var turns: Array[Vector2] = [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)]
	const RIM := 0.34
	for i in 4:
		var a: Vector2 = turns[i]
		var b: Vector2 = turns[(i + 1) % 4]
		var a2: Vector2 = a + a.sign() * RIM
		var b2: Vector2 = b + b.sign() * RIM
		var out: Vector2 = ((a + b) * 0.5).normalized()
		var top: float = HIGH + 0.09
		for f: Array in [[Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(b2.x, top, b2.y), Vector3(a2.x, top, a2.y), Vector3.UP],
				[Vector3(a2.x, top, a2.y), Vector3(b2.x, top, b2.y), Vector3(b2.x, -0.5, b2.y), Vector3(a2.x, -0.5, a2.y), Vector3(out.x, 0, out.y)],
				[Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(b.x, HIGH - 0.4, b.y), Vector3(a.x, HIGH - 0.4, a.y), Vector3(-out.x, 0, -out.y)]]:
			var o: int = v.size()
			for j in 4:
				v.append(f[j])
				norm.append(f[4])
				uv.append(Vector2(f[j].x + f[j].y, f[j].z + f[j].y))
				col.append(Color(0, 1, 0))
			var out_way: bool = (Vector3(f[1]) - Vector3(f[0])).cross(Vector3(f[2]) - Vector3(f[0])).dot(f[4]) < 0.0
			idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3] if out_way else [o, o + 2, o + 1, o, o + 3, o + 2])
	return _build(v, norm, uv, col, idx)


func _water_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var norm := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for a: Vector2i in net.links:
		var f: float = Frac.to_f(net.link_flow(a))
		if f <= 0.0:
			continue
		var w: float = 0.07 + 0.17 * f
		for b: Vector2i in net.outs(a):
			var d: Vector2 = Vector2(b - a)
			var side: Vector2 = d.orthogonal() * w
			var o: int = v.size()
			var far: float = _far.get(a, 0.0)
			for e: Array in [[Vector2(a) - d * w * 0.8, -w], [Vector2(b) + d * w * 0.8, 1.0 + w]]:
				for s: float in [-1.0, 1.0]:
					v.append(_local(e[0] + side * s, -DEEP * 0.62 + 0.004 * float((a.x + a.y) % 2)))
					norm.append(Vector3.UP)
					uv.append(Vector2((far + float(e[1])) * CELL, s * 0.5 + 0.5))
			idx.append_array([o, o + 1, o + 3, o, o + 3, o + 2])
	for c: Vector2i in net.flow:  # water that reaches a dead end soaks away
		if c == net.source or not net.outs(c).is_empty() or net.basins.has(c):
			continue
		var o: int = v.size()
		var far: float = float(_far.get(c, 0.0)) * CELL
		v.append(_local(Vector2(c), -DEEP * 0.6))
		uv.append(Vector2(far, 0.5))
		norm.append(Vector3.UP)
		for i in 15:
			var a: float = TAU * i / 14.0
			v.append(_local(Vector2(c) + Vector2(cos(a), sin(a)) * (0.2 + 0.14 * Frac.to_f(net.flow_at(c))), -DEEP * 0.6))
			uv.append(Vector2(far, 1.0))
			norm.append(Vector3.UP)
			if i > 0:
				idx.append_array([o, o + i, o + i + 1])
	if v.is_empty():
		return null
	return _build(v, norm, uv, PackedColorArray(), idx)


static func _build(v: PackedVector3Array, norm: PackedVector3Array, uv: PackedVector2Array, col: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = norm
	a[Mesh.ARRAY_TEX_UV] = uv
	if not col.is_empty():
		a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

class_name Person
extends Node3D
## The player and every islander: a jointed figure moved entirely by code. Steps follow the
## distance walked and the feet find the ground, so nobody slides or floats. Faces +Z.

const HIP := 0.93
const THIGH := 0.43
const SHIN := 0.42
const ANKLE := 0.075
const BROW := 0.17
const CAPE := 0.86      # length of a cape
const CAPE_LINKS := 8

var speed: float = 0.0          # metres per second over the ground
var grounded := true
var fall: float = 0.0           # vertical speed while in the air
var brake: float = 0.0          # 0 to 1 while skidding to a stop
var lean: float = 0.0           # turning lean
var pose: String = ""           # "", kneel, cheer, wave, sit, row
var mood: float = 1.0
var look_at_point := Vector3.INF
var floor_fn := Callable()      # world Vector2 -> height
var ground_y: float = 0.0

var _hips: Node3D
var _chest: Node3D
var _head: Node3D
var _brows: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _thigh: Array[Node3D] = []
var _shin: Array[Node3D] = []
var _foot: Array[Node3D] = []
var _arm: Array[Node3D] = []
var _fore: Array[Node3D] = []
var _skirt: Array[Node3D] = []
var _phase: float = 0.0
var _t: float = 0.0
var _run: float = 0.0
var _air: float = 0.0
var _land: float = 0.0
var _hold: Dictionary = {}      # pose name -> 0..1
var _drop: float = 0.0
var _foot_y: Array[float] = [0.0, 0.0]
var _chains: Array[Dictionary] = []
var _was_grounded := true
var _cape: MeshInstance3D
var _cape_shape: Array = []     # the cape as it was modelled

signal stepped


static func make(who: String, material: Material) -> Person:
	var p := Person.new()
	p.add_child(Assets.scene("person_" + who, material))
	p._find_parts()
	p._t = hash(who) % 100
	return p


func _find_parts() -> void:
	_hips = find_child("hips", true, false)
	_chest = find_child("chest", true, false)
	_head = find_child("head", true, false)
	_skirt = [find_child("skirt_front", true, false), find_child("skirt_back", true, false)]
	for s: String in ["l", "r"]:
		_thigh.append(find_child("thigh_" + s, true, false))
		_shin.append(find_child("shin_" + s, true, false))
		_foot.append(find_child("foot_" + s, true, false))
		_arm.append(find_child("arm_" + s, true, false))
		_fore.append(find_child("fore_" + s, true, false))
		_eyes.append(find_child("eye_" + s, true, false))
		_brows.append(find_child("brow_" + s, true, false))
	_chain("braid", 0.066 * 1.2)
	_cape = find_child("cape", true, false)
	if _cape:
		_chains.append({"parent": _cape.get_parent(), "at": _cape.position, "gap": CAPE / CAPE_LINKS, "nodes": [] as Array[Node3D], "links": CAPE_LINKS, "off": 0.135, "wind": 2.4, "p": PackedVector3Array(), "q": PackedVector3Array()})
		_cape_shape = _cape.mesh.surface_get_arrays(0)
		_cape.mesh = ArrayMesh.new()
		_cape.top_level = true
		_cape.global_transform = Transform3D.IDENTITY


## Hanging things (braid, cape) are chains of points that lag behind the body.
func _chain(called: String, gap: float) -> void:
	var nodes: Array[Node3D] = []
	while true:
		var n: Node3D = find_child("%s_%d" % [called, nodes.size()], true, false)
		if n == null:
			break
		nodes.append(n)
	if nodes.is_empty():
		return
	_chains.append({"parent": nodes[0].get_parent(), "at": nodes[0].position, "gap": gap, "nodes": nodes, "links": nodes.size(), "off": 0.19 if find_child("cape", true, false) else 0.125, "wind": 1.0, "p": PackedVector3Array(), "q": PackedVector3Array()})
	for n in nodes:
		n.top_level = true


func _swing_chains(delta: float) -> void:
	var back: Vector3 = -global_basis.z.normalized()
	var center: Vector3 = _chest.global_position + Vector3(0, 0.2, 0)
	for c: Dictionary in _chains:
		var root: Vector3 = (c["parent"] as Node3D).global_transform * (c["at"] as Vector3)
		var gap: float = c["gap"]
		var nodes: Array[Node3D] = c["nodes"]
		var p: PackedVector3Array = c["p"]
		var q: PackedVector3Array = c["q"]
		if p.is_empty() or p[0].distance_to(root) > 2.0:
			p.resize(int(c["links"]) + 1)
			for i in p.size():
				p[i] = root + Vector3(0, -gap * i, 0) + back * 0.02 * i
			q = p.duplicate()
		var dt: float = minf(delta, 0.033)
		var wind: Vector3 = Vector3(sin(_t * 1.3) + 0.6, 0.1 * sin(_t * 3.1), cos(_t * 0.9) * 0.5) * 1.2 * float(c["wind"])
		p[0] = root
		for i in range(1, p.size()):
			var v: Vector3 = (p[i] - q[i]) * 0.9
			q[i] = p[i]
			p[i] += v.limit_length(0.25) + (Vector3(0, -9.0, 0) + wind) * dt * dt
		for pass_id in 3:
			for i in range(1, p.size()):
				p[i] = p[i - 1] + (p[i] - p[i - 1]).normalized() * gap
				var flat: Vector3 = p[i] - center  # stay behind the back
				var depth: float = flat.dot(back)
				var rest: float = float(c["off"]) + maxf(0.0, -0.25 - flat.y) * (0.16 + maxf(0.0, sin(_skirt[1].rotation.x)))
				if depth < rest:
					p[i] += back * (rest - depth)
				p[i].y = maxf(p[i].y, global_position.y + 0.04)
		c["p"] = p
		c["q"] = q
		var side: Vector3 = global_basis.x.normalized()
		if nodes.is_empty():
			_drape(p, side, gap)
		for i in nodes.size():
			var y: Vector3 = (p[i] - p[i + 1]).normalized()
			var z: Vector3 = side.cross(y).normalized()
			nodes[i].global_transform = Transform3D(Basis(y.cross(z).normalized(), y, z), p[i])


## Bends the cape's cloth along its chain, with a ripple that runs down it in the wind.
func _drape(p: PackedVector3Array, side: Vector3, gap: float) -> void:
	var v: PackedVector3Array = _cape_shape[Mesh.ARRAY_VERTEX].duplicate()
	var n: PackedVector3Array = _cape_shape[Mesh.ARRAY_NORMAL].duplicate()
	var size: float = global_basis.x.length()
	var ways: Array[Vector3] = []  # out from the back, at each point of the chain
	for i in p.size():
		ways.append(side.cross((p[maxi(i - 1, 0)] - p[mini(i + 1, p.size() - 1)]).normalized()).normalized())
	for i in v.size():
		var down: float = clampf(-v[i].y * size / gap, 0.0, p.size() - 1.001)
		var k: int = int(down)
		var out: Vector3 = ways[k].lerp(ways[k + 1], down - k)
		var ripple: float = 0.022 * sin(_t * 4.2 + down * 1.1 + v[i].x * 9.0) * down / p.size() * (1.0 + 1.5 * _run)
		v[i] = p[k].lerp(p[k + 1], down - k) + side * v[i].x * size + out * (v[i].z + ripple) * size
		n[i] = (side * n[i].x + out * n[i].z).normalized()
	var a: Array = _cape_shape.duplicate()
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	var m: ArrayMesh = _cape.mesh
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


func _ease_pose(k: String, delta: float) -> float:
	_hold[k] = move_toward(_hold.get(k, 0.0), 1.0 if pose == k else 0.0, delta * 4.0)
	return smoothstep(0.0, 1.0, _hold[k])


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	var moving: float = clampf(speed / 1.2, 0.0, 1.0)
	_run = lerpf(_run, clampf((speed - 2.6) / 3.0, 0.0, 1.0), 1.0 - exp(-delta * 8.0))
	_air = move_toward(_air, 0.0 if grounded else 1.0, delta * 8.0)
	if grounded and not _was_grounded:
		_land = 1.0
	_was_grounded = grounded
	_land = move_toward(_land, 0.0, delta * 4.5)
	var before: float = _phase
	_phase += delta * speed / lerpf(1.25, 2.9, _run) if grounded else delta * 0.4
	if grounded and speed > 0.4 and int(before * 2.0) != int(_phase * 2.0):
		stepped.emit()
	var kneel: float = _ease_pose("kneel", delta)
	var cheer: float = _ease_pose("cheer", delta)
	var wave: float = _ease_pose("wave", delta)
	var sit: float = maxf(_ease_pose("sit", delta), _ease_pose("row", delta))
	var row: float = _ease_pose("row", delta)
	var shade: float = _ease_pose("shade", delta)
	var point: float = _ease_pose("point", delta)
	var shiver: float = _ease_pose("shiver", delta)
	var hop: float = absf(sin(_t * 8.0)) * cheer
	var squash: float = sin(_land * PI) * 0.16

	# where each foot wants to be, in the figure's own space
	var reach: float = lerpf(0.33, 0.52, _run) * moving
	var stance: float = lerpf(0.6, 0.38, _run)
	var feet: Array[Vector3] = []
	var pitch: Array[float] = []
	for i in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var c: float = fposmod(_phase + 0.5 * i, 1.0)
		var f := Vector3(0.085 * s, 0, 0)
		var tilt: float = 0.0
		if c < stance:
			var u: float = c / stance
			f.z = lerpf(reach, -reach, u)
			tilt = lerpf(-0.35, 0.0, minf(1.0, u * 4.0)) + maxf(0.0, u - 0.7) * 2.0
		else:
			var u: float = (c - stance) / (1.0 - stance)
			f.z = lerpf(-reach, reach, smoothstep(0.0, 1.0, u))
			f.y = sin(u * PI) * lerpf(0.11, 0.2, _run) + pow(sin(minf(1.0, u * 1.5) * PI), 2.0) * 0.26 * _run
			tilt = lerpf(0.75, -0.35, u) * (1.0 + _run * 0.5)
		f.y *= moving
		tilt *= moving
		f.z += (0.05 * s) * (1.0 - moving)
		# jumping: one knee up, one leg trailing
		var up: float = clampf(fall * 0.12, -0.6, 1.0)
		f = f.lerp(Vector3(0.09 * s, 0.34 + 0.12 * up if i == 0 else 0.16 + 0.05 * up, 0.2 if i == 0 else -0.26), _air)
		tilt = lerpf(tilt, 0.5, _air)
		f = f.lerp(Vector3(0.1 * s, 0.0, 0.24 if i == 0 else -0.3), kneel)
		tilt = lerpf(tilt, 0.0 if i == 0 else 0.9, kneel)
		f = f.lerp(Vector3(0.11 * s, 0.0, 0.42), sit)
		f.y += hop * 0.12
		var want: float = 0.0
		if floor_fn.is_valid() and grounded and sit < 0.5:
			var w: Vector3 = global_transform * f
			want = clampf(float(floor_fn.call(Vector2(w.x, w.z), global_position.y)) - global_position.y, -0.34, 0.34)
		_foot_y[i] = lerpf(_foot_y[i], want, 1.0 - exp(-delta * 18.0))
		f.y += _foot_y[i]
		feet.append(f)
		pitch.append(tilt)
	_drop = lerpf(_drop, minf(0.0, minf(_foot_y[0], _foot_y[1])), 1.0 - exp(-delta * 12.0))

	var beat: float = cos(_phase * TAU * 2.0)
	var bob: float = lerpf(0.018, 0.045, _run) * beat * moving
	var hip_y: float = HIP - 0.02 - 0.035 * _run + _drop + bob - squash + sin(_t * 1.9) * 0.004
	hip_y = lerpf(hip_y, 0.47, kneel)
	hip_y = lerpf(hip_y, 0.34, sit) + hop * 0.14
	var swing: float = -cos(_phase * TAU)
	_hips.position = Vector3(cos(_phase * TAU) * 0.018 * moving + sin(_t * 0.7) * 0.012 * (1.0 - moving), hip_y, lerpf(0.0, -0.05, kneel))
	var stroke: float = sin(_t * 2.4)
	var forward: float = (0.05 * moving + 0.24 * _run) * (1.0 - _air * 0.6) + 0.3 * kneel + squash * 1.2 + row * 0.28 * stroke - brake * 0.42 + shiver * 0.18
	_hips.rotation = Vector3(forward * 0.45, -swing * 0.13 * moving, -lean * 0.45)
	_chest.rotation = Vector3(forward * 0.55 + sin(_t * 1.9) * 0.012, swing * (0.2 + 0.12 * _run) * moving, lean * 0.12)

	for i in 2:
		_leg(i, feet[i], pitch[i])
	var a0: float = _thigh[0].rotation.x
	var a1: float = _thigh[1].rotation.x
	_skirt[0].rotation.x = minf(minf(a0, a1) * 0.8, 0.0) - 0.02
	_skirt[1].rotation.x = maxf(maxf(a0, a1) * 0.7, 0.0) + 0.02

	for i in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var arm_swing: float = swing * (1.0 if i == 0 else -1.0)
		var up := Vector3(-arm_swing * lerpf(0.5, 0.95, _run) * moving + 0.06, 0, s * (0.13 + 0.05 * _run + sin(_t * 1.9) * 0.01))
		var bend: float = lerpf(0.22, lerpf(0.35, 1.55, _run) + arm_swing * 0.25, moving)
		up = up.lerp(Vector3(-0.5 + 0.35 * s, 0, s * (0.62 + 0.1 * sin(_t * 9.0))), _air)
		bend = lerpf(bend, 0.8, _air)
		up = up.lerp(Vector3(-0.95 + 0.25 * sin(_t * 7.0 + i), 0, s * 0.08), kneel)
		bend = lerpf(bend, 0.55 + 0.3 * sin(_t * 7.0 + i), kneel)
		up = up.lerp(Vector3(-0.2, 0, s * (2.65 + 0.2 * sin(_t * 10.0))), cheer)
		bend = lerpf(bend, 0.35, cheer)
		up = up.lerp(Vector3(-0.75, 0, s * 0.12), sit * (1.0 - row))
		bend = lerpf(bend, 0.5, sit * (1.0 - row))
		up = up.lerp(Vector3(-1.05 - 0.35 * stroke, 0, s * 0.18), row)
		bend = lerpf(bend, 0.75 - 0.6 * stroke, row)
		if i == 1:
			up = up.lerp(Vector3(-0.1, 0, 2.55 + 0.28 * sin(_t * 8.0)), wave)
			bend = lerpf(bend, 0.5, wave)
		up = up.lerp(Vector3(-0.95 + 0.05 * sin(_t * 40.0), 0, s * -0.12), shiver)
		bend = lerpf(bend, 1.5, shiver)
		if i == 1:
			up = up.lerp(Vector3(-2.0, 0, -0.12), shade)
			bend = lerpf(bend, 1.95, shade)
			up = up.lerp(Vector3(-1.45 + 0.05 * sin(_t * 5.0), 0, 0.05), point)
			bend = lerpf(bend, 0.05, point)
		_arm[i].rotation = up
		_fore[i].rotation = Vector3(-bend, 0, 0)

	# the head keeps level, looks where it is asked to, and blinks
	var turn: float = sin(_t * 0.43) * 0.22 * (1.0 - moving)
	var nod: float = -forward * 0.85 + sin(_t * 0.9) * 0.025
	if look_at_point.is_finite():
		var d: Vector3 = global_transform.affine_inverse() * look_at_point - Vector3(0, 1.45, 0)
		if d.z > -0.3:
			turn = clampf(atan2(d.x, maxf(d.z, 0.05)), -1.0, 1.0)
			nod -= clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.5)
	_head.rotation.y = lerp_angle(_head.rotation.y, turn, 1.0 - exp(-delta * 6.0))
	_head.rotation.x = lerpf(_head.rotation.x, nod + 0.12 * (1.0 - mood) + 0.25 * kneel, 1.0 - exp(-delta * 8.0))
	_head.rotation.z = -_chest.rotation.z * 0.5
	var shut: bool = fposmod(_t, 3.7) < 0.12
	for i in 2:
		var s: float = -1.0 if i == 0 else 1.0
		_eyes[i].scale.y = 0.1 if shut else 1.0
		_brows[i].rotation.z = s * -0.35 * (1.0 - mood) + s * -0.06
		_brows[i].position.y = BROW + 0.008 * cheer - 0.003 * (1.0 - mood)
	_swing_chains(delta)


## Bends a leg so that the ankle lands on `foot` (figure space).
func _leg(i: int, foot: Vector3, tilt: float) -> void:
	var hip: Node3D = _thigh[i]
	var local: Vector3 = _hips.transform.affine_inverse() * (foot + Vector3(0, ANKLE, 0)) - hip.position
	var d: float = clampf(local.length(), 0.2, THIGH + SHIN - 0.004)
	var knee: float = acos(clampf((THIGH * THIGH + SHIN * SHIN - d * d) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	var at_hip: float = acos(clampf((THIGH * THIGH + d * d - SHIN * SHIN) / (2.0 * THIGH * d), -1.0, 1.0))
	var aim: float = atan2(-local.z, -local.y)
	hip.rotation = Vector3(aim - at_hip, 0, atan2(local.x, -local.y))
	_shin[i].rotation = Vector3(PI - knee, 0, 0)
	_foot[i].rotation = Vector3(tilt - (_hips.rotation.x + hip.rotation.x + _shin[i].rotation.x), 0, 0)

class_name Field
extends Node3D
## One stepped field: soil, a stone edge, crops, and standing water when it gets too much.
## `share` is the water it gets, where 1 is its fair part. Used on the island and in the close-up.

var share := 1.0
var lush := 1.0
var _soil: ShaderMaterial
var _crop: ShaderMaterial
var _plants := Node3D.new()
var _pool: MeshInstance3D
var _size: Vector2
static var _count := 0


static func make(size: Vector2, seed_: int) -> Field:
	var f := Field.new()
	f._size = size
	_count += 1
	var id := {"dry": 0.0, "part": 0.8, "field": _count, "tint": Color(0.5, 0.78, 0.42)}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var plane := PlaneMesh.new()
	plane.size = size
	f._soil = ShaderMaterial.new()
	f._soil.shader = load("res://shaders/soil.gdshader")
	Kit.show(f, plane, f._soil).position.y = 0.05
	var wet := PlaneMesh.new()
	wet.size = size - Vector2(0.1, 0.1)
	var pool := ShaderMaterial.new()
	pool.shader = load("res://shaders/standing.gdshader")
	f._pool = Kit.show(f, wet, pool)
	f.add_child(f._plants)
	var rows: Array[Transform3D] = []
	var nx := int(size.x / 0.92)
	var nz := int(size.y / 0.95)
	for i in nx:
		for j in nz:
			var p := Vector3((i - (nx - 1) * 0.5) * size.x / nx + rng.randf_range(-0.08, 0.08), 0.03, (j - (nz - 1) * 0.5) * size.y / nz + rng.randf_range(-0.08, 0.08))
			rows.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.52, 0.68)), p))
	Kit.swarm(f._plants, "nature/Plant_1", rows, true, id)
	f._crop = Kit.leaves[-1]
	var edge: Array[Transform3D] = []
	var half: Vector2 = size * 0.5 + Vector2(0.12, 0.12)
	for side in 4:
		var long: float = (half.y if side < 2 else half.x) * 2.0
		var n := int(long / 0.85)
		for k in n:
			var along: float = (k + 0.5) / n * long - long * 0.5
			var at := Vector3(half.x * (1.0 if side == 0 else -1.0), -0.04, along) if side < 2 else Vector3(along, -0.04, half.y * (1.0 if side == 2 else -1.0))
			edge.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.27, 0.17, 0.27) * rng.randf_range(0.85, 1.15)), at))
	Kit.swarm(f, "nature/Rock_Medium_2", edge, true)
	f.show_state()
	return f


## How well crops do on a given share: best at 1, poor when flooded or dry.
static func health(s: float) -> float:
	if absf(s - 1.0) < 0.01:
		return 1.0
	return maxf(0.12, 1.0 - (s - 1.0) * 2.2) if s > 1.0 else maxf(0.12, 1.0 - (1.0 - s) * 2.6)


func set_now(s: float, l: float) -> void:
	share = s
	lush = l
	show_state()


func grow_to(s: float, l: float, long: float, after := 0.0) -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "share", s, long).set_delay(after)
	t.tween_property(self, "lush", l, long).set_delay(after)
	t.tween_method(func(_v: float) -> void: show_state(), 0.0, 1.0, long + 0.05).set_delay(after)


func show_state() -> void:
	var flood: float = clampf((share - 1.0) * 2.0, 0.0, 1.0)
	_soil.set_shader_parameter("wet", clampf((share - 0.45) * 2.2, 0.0, 1.0))
	_pool.visible = flood > 0.02
	_pool.position.y = 0.04 + 0.2 * flood
	_plants.scale = Vector3(lerpf(0.72, 1.2, lush), lerpf(0.42, 1.35, lush), lerpf(0.72, 1.2, lush))
	_crop.set_shader_parameter("dry", clampf((1.0 - lush) * 1.1, 0.0, 0.92))


func _exit_tree() -> void:
	Kit.drop(_crop)

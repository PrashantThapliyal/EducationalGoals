class_name Trail
extends Node3D
## Shows the way: arrows that run along the ground toward the next thing to do, and a beam of light over it.

const GAP := 1.5
const MANY := 14
const BLUE := Color(0.16, 0.78, 0.98)

var way: PackedVector2Array = []: set = _set_way
var beam := MeshInstance3D.new()

var _mm := MultiMesh.new()
var _long: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = _arrow()
	_mm.instance_count = MANY
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm
	n.material_override = _light()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-90, -10, -90), Vector3(180, 60, 180))
	add_child(n)
	beam.mesh = _column()
	beam.material_override = _light()
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)


func _light() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	return m


## A flat chevron pointing along -z, pale with a deep blue edge so that it shows on sand and on grass.
func _arrow() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Array in [[1.0, 0.0, Color(0.03, 0.3, 0.55)], [0.68, 0.012, Color(0.62, 0.97, 1.0)]]:
		var k: float = ring[0]
		st.set_color(ring[2])
		for side: float in [-1.0, 1.0]:
			var tip := Vector3(0, ring[1], -0.48 * k)
			var wing := Vector3(0.48 * side * k, ring[1], 0.2 * k + 0.02)
			var tail := Vector3(0.48 * side * k, ring[1], 0.52 * k)
			var notch := Vector3(0, ring[1], -0.06 * k)
			for p: Vector3 in [tip, wing, tail, tip, tail, notch]:
				st.add_vertex(p)
	return st.commit()


func _column() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a := Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * 0.4
		var b := Vector3(cos(TAU * (i + 1) / 12.0), 0, sin(TAU * (i + 1) / 12.0)) * 0.4
		var up := Vector3(0, 30, 0)
		for p: Vector3 in [a, b, b + up, a, b + up, a + up]:
			st.set_color(Color(BLUE, 0.3 if p.y < 1.0 else 0.0))
			st.add_vertex(p)
	return st.commit()


func _set_way(p: PackedVector2Array) -> void:
	way = p
	_long = 0.0
	for i in range(1, p.size()):
		_long += p[i - 1].distance_to(p[i])


## Places the arrows for this moment. They are counted from the far end, so they do not jump when the way is found anew.
func run(delta: float, terrain: Terrain, her: Vector2) -> void:
	_t += delta
	var along: float = fposmod(_long + _t * 1.6, GAP)
	var i: int = 1
	var passed: float = 0.0
	for k in MANY:
		var at: float = along + k * GAP
		while i < way.size() and passed + way[i - 1].distance_to(way[i]) < at:
			passed += way[i - 1].distance_to(way[i])
			i += 1
		if i >= way.size():
			_mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -9, 0)))
			continue
		var dir: Vector2 = way[i - 1].direction_to(way[i])
		var p: Vector2 = way[i - 1] + dir * (at - passed)
		var y: float = terrain.floor_at(p)
		var ahead := Vector3(dir.x, terrain.floor_at(p + dir * 0.3) - terrain.floor_at(p - dir * 0.3), dir.y)
		ahead.y = clampf(ahead.y / 0.6, -1.2, 1.2)
		var far: float = p.distance_to(her)
		var shown: float = smoothstep(1.0, 2.4, far) * (1.0 - smoothstep(0.6, 1.0, float(k) / MANY))
		_mm.set_instance_transform(k, Transform3D(Basis.looking_at(ahead), Vector3(p.x, y + 0.14, p.y)))
		_mm.set_instance_color(k, Color(1, 1, 1, shown * 0.92))

class_name Footfall
extends Node3D
## What her feet leave behind: prints in the sand, puffs of dust, rings in the shallows, and flowers on watered ground.

const EACH := 28

var _sets: Dictionary = {}       # kind -> {"mm", "age", "place", "next", "life"}
var _side: float = 1.0


func _ready() -> void:
	var print_ := CylinderMesh.new()
	print_.top_radius = 0.09
	print_.bottom_radius = 0.09
	print_.height = 0.004
	print_.radial_segments = 10
	_add("print", print_, 9.0)
	var puff := SphereMesh.new()
	puff.radius = 0.14
	puff.height = 0.28
	puff.radial_segments = 8
	puff.rings = 4
	_add("dust", puff, 0.6)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.2
	ring.outer_radius = 0.25
	ring.rings = 16
	ring.ring_segments = 4
	_add("ring", ring, 1.0)


func bloom_with(material: Material) -> void:
	_add("flower", Assets.mesh("wildflower"), 14.0, material)


func _add(kind: String, mesh: Mesh, life: float, material: Material = null) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = material == null
	mm.mesh = mesh
	mm.instance_count = EACH
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.custom_aabb = AABB(Vector3(-90, -10, -90), Vector3(180, 60, 180))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if material == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		material = m
	n.material_override = material
	add_child(n)
	var age := PackedFloat32Array()
	age.resize(EACH)
	age.fill(99.0)
	var place: Array[Transform3D] = []
	place.resize(EACH)
	for i in EACH:
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3.ZERO))
	_sets[kind] = {"mm": mm, "age": age, "place": place, "next": 0, "life": life}


func leave(kind: String, at: Vector3, turn: float = 0.0) -> void:
	var s: Dictionary = _sets[kind]
	var i: int = s["next"]
	s["next"] = (i + 1) % EACH
	s["age"][i] = 0.0
	s["place"][i] = Transform3D(Basis(Vector3.UP, turn), at)


## One footstep. `surface` is sand, earth, grass, wood, stone or water.
func step(at: Vector3, heading: float, surface: String, speed: float) -> void:
	_side = -_side
	var ahead := Vector3(sin(heading), 0, cos(heading))
	var foot: Vector3 = at + ahead.cross(Vector3.UP) * 0.1 * _side
	match surface:
		"sand":
			leave("print", foot + Vector3(0, 0.012, 0), heading)
		"water":
			leave("ring", Vector3(foot.x, 0.06, foot.z))
		"grass":
			if randf() < 0.6:
				leave("flower", at + Vector3(randf_range(-0.8, 0.8), -0.02, randf_range(-0.8, 0.8)) - ahead * 0.3, randf() * TAU)
	if speed > 5.0 and surface in ["sand", "earth"]:
		leave("dust", foot - ahead * 0.15 + Vector3(0, 0.08, 0))


func burst(at: Vector3) -> void:
	for i in 7:
		leave("dust", at + Vector3(cos(i * 0.9), 0.1, sin(i * 0.9)) * 0.28)


func _process(delta: float) -> void:
	for kind: String in _sets:
		var s: Dictionary = _sets[kind]
		var mm: MultiMesh = s["mm"]
		for i in EACH:
			if s["age"][i] > s["life"]:
				continue
			s["age"][i] += delta
			var k: float = minf(1.0, s["age"][i] / s["life"])
			var t: Transform3D = s["place"][i]
			var big := Vector3.ONE
			match kind:
				"print":
					big = Vector3(0.75, 1.0, 1.5)
					mm.set_instance_color(i, Color(0.42, 0.28, 0.2, 0.34 * (1.0 - k)))
				"dust":
					big = Vector3.ONE * (0.6 + 1.5 * k)
					t.origin.y += 0.35 * k
					mm.set_instance_color(i, Color(0.95, 0.86, 0.7, 0.45 * (1.0 - k)))
				"ring":
					big = Vector3(1.0 + 3.0 * k, 0.3, 1.0 + 3.0 * k)
					mm.set_instance_color(i, Color(1, 1, 1, 0.6 * (1.0 - k)))
				"flower":
					big = Vector3.ONE * maxf(0.001, smoothstep(0.0, 0.05, k) * smoothstep(1.0, 0.9, k)) * 0.9
			if k >= 1.0:
				big = Vector3.ONE * 0.0001
			mm.set_instance_transform(i, Transform3D(t.basis.scaled_local(big), t.origin))

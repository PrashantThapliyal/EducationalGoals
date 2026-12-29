class_name Kit
extends RefCounted
## Everything taken from the model kits goes through here: one two-band material for each painted picture.

static var leaves: Array[ShaderMaterial] = []   # the ones that must know where she and the camera are
static var _made: Dictionary = {}


static func forget() -> void:
	leaves.clear()
	_made.clear()


static func painted(from: Material, extra: Dictionary = {}) -> ShaderMaterial:
	var s := from as BaseMaterial3D
	var key: String = str(s.albedo_texture.resource_path if s.albedo_texture else "", s.albedo_color, extra)
	if _made.has(key):
		return _made[key]
	var called: String = s.resource_name.to_lower()
	var green: bool = called.contains("lea") or called.contains("grass") or called.contains("flower") or called.contains("vine")
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/kit.gdshader")
	m.set_shader_parameter("paint", s.albedo_texture)
	m.set_shader_parameter("tint", s.albedo_color)
	m.set_shader_parameter("leafy", 1.0 if green else 0.0)
	m.set_shader_parameter("cut", 0.4 if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else 0.0)
	m.set_shader_parameter("fades", 1.0 if green or called.contains("bark") else 0.0)
	if called.contains("grass"):
		m.set_shader_parameter("tint", Color(0.62, 0.72, 0.55))
	for k: String in extra:
		m.set_shader_parameter(k, extra[k])
	if green or called.contains("bark"):
		leaves.append(m)
	_made[key] = m
	return m


## Lets go of a material that belonged to something now removed.
static func drop(m: ShaderMaterial) -> void:
	leaves.erase(m)
	_made.erase(_made.find_key(m))


static func plain(shade: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/kit.gdshader")
	m.set_shader_parameter("tint", shade)
	return m


static func water(filled: float = 1000.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stream.gdshader")
	m.set_shader_parameter("filled", filled)
	m.set_shader_parameter("bank", 0.45)
	return m


static func model(path: String, extra: Dictionary = {}) -> Node3D:
	var n: Node3D = (load("res://assets/%s.gltf" % path) as PackedScene).instantiate()
	for c: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in c.mesh.get_surface_count():
			c.set_surface_override_material(i, painted(c.mesh.surface_get_material(i), extra))
	return n


static func put(parent: Node3D, path: String, at: Vector3, turn := 0.0, size := 1.0) -> Node3D:
	var n := model(path)
	n.position = at
	n.rotation.y = turn
	n.scale *= size
	parent.add_child(n)
	return n


## Many copies of one plant in one draw.
static func swarm(parent: Node3D, path: String, places: Array[Transform3D], shadow: bool, extra: Dictionary = {}) -> void:
	if places.is_empty():
		return
	var n := model(path, extra)
	for c: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var local: Transform3D = c.transform
		var up: Node = c.get_parent()
		while up is Node3D:
			local = (up as Node3D).transform * local
			up = up.get_parent()
		var mesh: ArrayMesh = c.mesh.duplicate()
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i, c.get_surface_override_material(i))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = places.size()
		for i in places.size():
			mm.set_instance_transform(i, places[i] * local)
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = mm
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(shown)
	n.free()


static func show(parent: Node3D, m: Mesh, mat: Material, shadow := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n


static func block(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var b := show(parent, m, mat, true)
	b.position = at
	return b


## A flat strip of water through points in space. UV.x is metres from the start.
static func ribbon(line: PackedVector3Array, wide: float) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := 0.0
	for i in line.size():
		var d: Vector3 = line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var side := Vector3(-d.z, 0, d.x).normalized() * wide
		if i > 0:
			far += line[i].distance_to(line[i - 1])
		for s: float in [-1.0, 1.0]:
			t.set_uv(Vector2(far, s * 0.5 + 0.5))
			t.set_normal(Vector3.UP)
			t.add_vertex(line[i] + side * s)
		if i > 0:
			var k: int = i * 2
			for q in [k - 2, k - 1, k, k - 1, k + 1, k]:
				t.add_index(q)
	return t.commit()

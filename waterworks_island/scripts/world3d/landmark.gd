class_name Landmark
extends Node3D
## A place to mend. The model comes from assets/models; this brings it to life by the names of its parts:
## spin* turns, grow* swells, pool* fills, steam* and fountain get effects. `wet` runs 0 to 1 as water returns.

const MODELS: Dictionary = {"spring": "spring", "terraces": "terraces", "orchard": "orchard_well", "bath": "bath_house", "lift": "boat_lift", "lighthouse": "lighthouse", "garden": "water_garden"}
## Where to stand, measured from the middle of the place.
const STAND := {"spring": Vector2(3.6, 5.0), "terraces": Vector2(7.6, 5.0), "orchard": Vector2(4.4, 7.4), "bath": Vector2(4.4, 7.0), "lift": Vector2(2.4, 6.0), "lighthouse": Vector2(10.5, -6.2), "garden": Vector2(-3.6, -4.8)}

var wet: float = 0.0: set = _set_wet
var held := false               # a puzzle is working the moving parts
var platform: Node3D
var wheel: Node3D

var _water := ShaderMaterial.new()
var _t: float = 0.0
var _spin: Array[Node3D] = []
var _grow: Array[Node3D] = []
var _pools: Array[Node3D] = []
var _steam: Array[MeshInstance3D] = []
var _lamp: Node3D
var _drops: MultiMeshInstance3D


static func make(which: String, solid: ShaderMaterial) -> Landmark:
	var l := Landmark.new()
	l._water.shader = preload("res://shaders/pool.gdshader")
	var model: Node3D = Assets.scene(MODELS[which], solid)
	l.add_child(model)
	for n: Node in model.find_children("*", "Node3D", true, false):
		var called: String = n.name
		if called.begins_with("spin"):
			l._spin.append(n)
			l.wheel = n
		elif called.begins_with("grow"):
			l._grow.append(n)
		elif called.begins_with("pool"):
			Assets.dress(n, l._water)
			l._pools.append(n)
		elif called.begins_with("steam"):
			l._add_steam(n)
		elif called == "fountain":
			l._add_spray(n, solid)
		elif called == "platform":
			l.platform = n
			var b: Node3D = Assets.scene("cargo_boat", solid)
			b.scale = Vector3.ONE * 0.62
			b.position = Vector3(0, 0.25, -0.5)
			b.rotation.y = PI * 0.5
			n.add_child(b)
		elif called == "lamp":
			l._lamp = n
			l._add_beams()
	l._set_wet(0.0)
	return l


## Lets a puzzle set how full the pool is and what colour its water has. An empty colour gives the pool back.
func tub(fill: float, color: Color) -> void:
	held = color.a > 0.0
	_water.set_shader_parameter("tint", color)
	if not held:
		_set_wet(wet)
		return
	for p in _pools:
		p.visible = fill > 0.01
	_water.set_shader_parameter("fill", lerpf(0.1, 1.0, fill))


func set_dusk(k: float) -> void:
	_water.set_shader_parameter("dusk", k)


func light() -> void:
	_lamp.visible = true


func _set_wet(k: float) -> void:
	wet = k
	for p in _pools:
		p.visible = k > 0.02
	for g in _grow:
		g.scale = Vector3.ONE * lerpf(0.25, 1.0, smoothstep(0.2, 1.0, k))
	_water.set_shader_parameter("fill", k)
	for s in _steam:
		s.visible = k > 0.4
	if _drops:
		_drops.visible = k > 0.1


func _process(delta: float) -> void:
	_t += delta
	if wet <= 0.0 or held:
		return
	for s in _spin:
		s.rotate_object_local(Vector3.BACK, delta * 0.9 * wet)
	for i in _steam.size():
		var q: float = fposmod(_t * 0.16 + i * 0.37, 1.0)
		_steam[i].position.y = q * 3.4
		_steam[i].scale = Vector3.ONE * (0.7 + q) * wet
		(_steam[i].material_override as StandardMaterial3D).albedo_color.a = 0.34 * sin(q * PI)
	if platform:
		platform.position.y = move_toward(platform.position.y, 0.5 + (sin(_t * 0.35) * 0.5 + 0.5) * 6.0 * wet, delta * 1.4)
	if _lamp:
		_lamp.rotation.y += delta * 0.7
	if _drops:
		var mm: MultiMesh = _drops.multimesh
		for i in mm.instance_count:
			var q: float = fposmod(_t * 0.75 + i * 0.137, 1.0)
			var a: float = i * 2.4
			var r: float = 1.5 * q
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (1.0 - q * 0.4)), Vector3(cos(a) * r, 1.4 + 5.2 * q * (1.0 - q) * wet * 1.2 - q * 0.9, sin(a) * r)))


func _add_steam(at: Node3D) -> void:
	var g := Gradient.new()
	g.colors = [Color.WHITE, Color(1, 1, 1, 0)]
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = tex
	var n := MeshInstance3D.new()
	n.mesh = QuadMesh.new()
	(n.mesh as QuadMesh).size = Vector2(2.6, 2.2)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	at.add_child(n)
	_steam.append(n)


func _add_spray(at: Node3D, solid: ShaderMaterial) -> void:
	var places: Array[Transform3D] = []
	places.resize(36)
	places.fill(Transform3D.IDENTITY)
	_drops = Flora.swarm(Assets.mesh("water_drop"), solid, places, false)
	at.add_child(_drops)


func _add_beams() -> void:
	_lamp.visible = false
	for s: float in [0.0, PI]:
		var im := MeshInstance3D.new()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 12:
			var a: float = TAU * i / 12.0
			var b: float = TAU * (i + 1) / 12.0
			st.set_color(Color(1.0, 0.93, 0.65, 0.55))
			st.add_vertex(Vector3.ZERO)
			st.set_color(Color(1.0, 0.9, 0.6, 0.0))
			st.add_vertex(Vector3(60, sin(a) * 6.0, cos(a) * 6.0))
			st.add_vertex(Vector3(60, sin(b) * 6.0, cos(b) * 6.0))
		im.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		im.material_override = m
		im.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		im.rotation.y = s
		_lamp.add_child(im)

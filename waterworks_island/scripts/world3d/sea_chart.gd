class_name SeaChart
extends Node3D
## The home screen: every island in the series on one stretch of sea, with her boat beside the last one visited.
## Islands that cannot be reached yet lie in mist.

signal chosen(id: String)

var active := true
var hovered: String = ""
var camera := Camera3D.new()

var _isles: Dictionary = {}      # id -> Node3D
var _mist: Dictionary = {}
var _boat: Boat
var _crew: Person
var _t: float = 0.0
var _solid := ShaderMaterial.new()
var _pan := Vector2.ZERO


func _ready() -> void:
	_solid.shader = preload("res://shaders/solid.gdshader")
	var sea := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(420, 420)
	p.subdivide_width = 100
	p.subdivide_depth = 100
	sea.mesh = p
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ocean.gdshader")
	m.set_shader_parameter("ground", _shallows())
	m.set_shader_parameter("half_size", 40.0)
	m.set_shader_parameter("reach", 190.0)
	m.set_shader_parameter("far_color", Vector3(0.65, 0.83, 0.84))
	sea.material_override = m
	add_child(sea)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.8, 0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 95.0
	add_child(sun)
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/sky.gdshader")
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9b9dc")
	env.ambient_light_energy = 0.47
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	for i: Dictionary in GameState.islands:
		var n: Node3D = Assets.scene("chart_" + String(i["shape"]), _solid)
		n.position = place(i["id"])
		add_child(n)
		_isles[i["id"]] = n
		if not GameState.unlocked(i["id"]):
			var c: Node3D = Assets.scene("mist", _solid)
			c.position = n.position + Vector3(0, 0.3, 0.3)
			add_child(c)
			_mist[i["id"]] = c
	_boat = Boat.make(_solid)
	_boat.scale = Vector3.ONE * 0.62
	_boat.position = place("waterworks") + Vector3(4.6, 0, 2.2)
	_boat.rotation.y = 0.9
	add_child(_boat)
	_crew = Person.make("player", _solid)
	_crew.pose = "sit"
	_crew.scale = Vector3.ONE * 0.62
	add_child(_crew)
	camera.fov = 38
	camera.far = 400.0
	add_child(camera)
	camera.make_current()
	_process(0.0)


func place(id: String) -> Vector3:
	for i: Dictionary in GameState.islands:
		if i["id"] == id:
			return Vector3(i["at"][0], 0, i["at"][1])
	return Vector3.ZERO


## Shallow water around every island, as a height picture for the sea shader.
func _shallows() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RH)
	for y in 128:
		for x in 128:
			var p := Vector2(x, y) / 128.0 * 80.0 - Vector2(40, 40)
			var d: float = 99.0
			for i: Dictionary in GameState.islands:
				d = minf(d, p.distance_to(Vector2(i["at"][0], i["at"][1])))
			img.set_pixel(x, y, Color(-clampf((d - 2.9) * 1.5, 0.0, 7.0), 0, 0))
	return ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	_t += delta
	var wide: float = clampf(1.78 / maxf(get_viewport().get_visible_rect().size.aspect(), 0.5), 0.95, 2.2)
	camera.position = Vector3(_pan.x * 2.0, 43.0 * wide, 48.0 * wide + _pan.y)
	camera.look_at(Vector3(_pan.x, 0, 0.8))
	for id: String in _mist:
		_mist[id].rotation.y = sin(_t * 0.13 + _mist[id].position.x) * 0.5
		_mist[id].position.y = 0.3 + sin(_t * 0.5 + _mist[id].position.x) * 0.12
	for id: String in _isles:
		var big: float = 1.1 if id == hovered and GameState.unlocked(id) else 1.0
		_isles[id].scale = _isles[id].scale.lerp(Vector3.ONE * big, 1.0 - exp(-delta * 10.0))
	_crew.global_transform = Transform3D(_boat._body.global_basis, _boat.seat())


func under(screen: Vector2) -> String:
	for id: String in _isles:
		var c: Vector2 = camera.unproject_position(_isles[id].position + Vector3(0, 0.8, 0))
		var e: Vector2 = camera.unproject_position(_isles[id].position + Vector3(3.6, 0.8, 0))
		if c.distance_to(screen) < c.distance_to(e) * 1.1:
			return id
	return ""


func handle(e: InputEvent) -> void:
	if not active:
		return
	if e is InputEventMouseMotion:
		hovered = under(e.position)
		_pan = _pan.lerp((e.position / get_viewport().get_visible_rect().size - Vector2(0.5, 0.5)) * 2.0, 0.1)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var id: String = under(e.position)
		if id != "":
			chosen.emit(id)


## Sails over to an island while the view closes in.
func sail(id: String) -> void:
	active = false
	set_process(false)
	var a: Vector3 = _boat.position
	var c: Vector3 = place(id)
	var b: Vector3 = c + Vector3(3.9, 0, 1.2)
	var mid: Vector3 = (a + b) * 0.5 + Vector3(2.5, 0, 3.0)
	var from: Vector3 = camera.position
	_boat.speed = 5.0
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_boat.position = a.lerp(mid, k).lerp(mid.lerp(b, k), k)
		var q: float = minf(1.0, k + 0.02)
		var d: Vector3 = a.lerp(mid, q).lerp(mid.lerp(b, q), q) - _boat.position
		if d.length() > 0.001:
			_boat.rotation.y = lerp_angle(_boat.rotation.y, atan2(d.x, d.z), 0.12)
		_crew.global_transform = Transform3D(_boat._body.global_basis, _boat.seat())
		camera.position = from.lerp(c + Vector3(3.0, 7.0, 13.0), smoothstep(0.0, 1.0, k))
		camera.look_at(Vector3(0, 0, 0.8).lerp(c + Vector3(1.0, 1.0, 0), smoothstep(0.0, 1.0, k))), 0.0, 1.0, 3.0).set_trans(Tween.TRANS_SINE)
	await tw.finished

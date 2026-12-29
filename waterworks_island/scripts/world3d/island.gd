class_name Island
extends Node3D
## The island in 3D: builds the scene from data/island.json, moves the player and the camera,
## and lets water and green spread from each mended place. Ground positions are Vector2(x, z).

signal site_entered(id: String)
signal item_found(id: String)
signal carving_found(index: int)

const WALK := 2.4
const RUN := 6.2
const SPRINT := 8.6
const JUMP := 5.6
const GRAVITY := 15.0
const REACH := {"spring": 4.6, "terraces": 6.4, "orchard": 4.6, "bath": 8.0, "lift": 5.4, "lighthouse": 6.4, "garden": 7.6, "boat": 3.4}
const SIZE := {"spring": 2.9, "terraces": 4.2, "orchard": 1.6, "bath": 5.6, "lift": 2.9, "lighthouse": 3.7, "garden": 2.5}
const BLOOM := 31.0

var active := false
var near_site: String = ""
var site_at: Dictionary = {}
var bloom: Dictionary = {}
var dusk: float = 0.0: set = _set_dusk
var pos := Vector2.ZERO
var camera := Camera3D.new()
var terrain: Terrain
var player: Person
var boat: Boat
var yaw: float = 0.0
var pitch: float = 0.24
var zoom: float = 6.8
var items: Dictionary = {}       # not yet collected: id -> Vector2
var people: Dictionary = {}

var _y: float = 0.0
var _vel := Vector2.ZERO
var _vy: float = 0.0
var _grounded := true
var _heading: float = PI
var _safe := Vector2.ZERO
var _jump_wish: float = 0.0
var _coyote: float = 0.0
var _route: PackedVector2Array = []
var _route_site: String = ""
var _stuck: float = 0.0
var _look_idle: float = 9.0
var _cam_at := Vector3.ZERO
var _shot: Dictionary = {}       # a set camera view: {"at", "from"}
var _mats: Dictionary = {}
var _marks: Dictionary = {}      # site id -> Landmark
var _streams: Array[Dictionary] = []
var _item_nodes: Dictionary = {}
var _carvings: Array[Vector2] = []
var _ping: Node3D
var _ping_t: float = 0.0
var _birds: Array[Node3D] = []
var _flutter: Array[Node3D] = []
var _sun := DirectionalLight3D.new()
var _env := Environment.new()
## Without shadows the renderer blends sunlight differently and it comes out dimmer.
const PLAIN_SUN := 2.0

var _sea: MeshInstance3D
var _grass: MultiMeshInstance3D
var _t: float = 0.0
var _press := Vector2.INF
var _dragged := false
var _slow: float = 0.0
var _walls: Array[Vector4] = []  # x, z, radius and top of things the view must not go inside
var _plain := false


func _ready() -> void:
	var data: Dictionary = GameState.island
	terrain = Terrain.load_from(data)
	for id: String in data["sites"]:
		site_at[id] = Vector2(data["sites"][id][0], data["sites"][id][1])
		bloom[id] = 1.0 if GameState.restored(id) else 0.0
	_make_materials()
	_make_light()
	var ground := MeshInstance3D.new()
	ground.mesh = terrain.mesh()
	ground.material_override = _mats["ground"]
	add_child(ground)
	_make_sea()
	_make_streams(data)
	_make_places(data)
	_make_decks()
	_make_plants(data)
	_make_life()
	terrain.build_routes()
	player = Person.make("player", _mats["solid"])
	player.floor_fn = terrain.floor_at
	player.stepped.connect(_on_step)
	add_child(player)
	place_player(Vector2(data["start"][0], data["start"][1]), PI)
	camera.fov = 52
	camera.far = 700.0
	camera.near = 0.15
	add_child(camera)
	camera.make_current()
	_ping = Assets.scene("footprint_ring", _mats["solid"])
	_ping.visible = false
	add_child(_ping)
	refresh()
	dusk = 0.0
	_camera(100.0)


# --- building --------------------------------------------------------------

func _shader(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % path)
	return m


func _make_materials() -> void:
	_mats = {"ground": _shader("ground"), "solid": _shader("solid"), "tree": _shader("plant"), "grass": _shader("plant"), "flower": _shader("plant"), "sea": _shader("ocean"), "sky": _shader("sky")}
	(_mats["grass"] as ShaderMaterial).set_shader_parameter("grow", 0.45)
	(_mats["grass"] as ShaderMaterial).set_shader_parameter("sway", 0.6)
	(_mats["flower"] as ShaderMaterial).set_shader_parameter("grow", 1.0)
	(_mats["flower"] as ShaderMaterial).set_shader_parameter("sway", 0.4)


func _make_light() -> void:
	_sun.rotation = Vector3(-0.82, 0.75, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 58.0
	_sun.directional_shadow_fade_start = 0.75
	_sun.shadow_bias = 0.06
	_sun.shadow_normal_bias = 1.4
	_sun.shadow_opacity = 0.86
	add_child(_sun)
	var sky := Sky.new()
	sky.sky_material = _mats["sky"]
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.fog_enabled = true
	_env.fog_density = 0.0022
	_env.fog_sky_affect = 0.0
	var w := WorldEnvironment.new()
	w.environment = _env
	add_child(w)


func _make_sea() -> void:
	_sea = MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(1000, 1000)
	p.subdivide_width = 120
	p.subdivide_depth = 120
	_sea.mesh = p
	_sea.material_override = _mats["sea"]
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_mats["sea"] as ShaderMaterial).set_shader_parameter("ground", terrain.texture())
	add_child(_sea)


func _make_streams(data: Dictionary) -> void:
	for s: Dictionary in data["streams"]:
		var path: Array = s["path"]
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		var centers := PackedVector3Array()
		var walked: float = 0.0
		for i in path.size():
			var p := Vector3(path[i][0], path[i][1], path[i][2])
			var a: Array = path[maxi(i - 1, 0)]
			var b: Array = path[mini(i + 1, path.size() - 1)]
			var side: Vector3 = Vector3(-(b[2] - a[2]), 0, b[0] - a[0]).normalized()
			if i > 0:
				walked += p.distance_to(centers[-1])
			centers.append(p)
			for k: float in [-1.0, -0.33, 0.33, 1.0]:
				v.append(p + side * 1.05 * k + Vector3(0, 0.05 * (1.0 - absf(k)), 0))
				uv.append(Vector2(walked, k * 0.5 + 0.5))
			if i > 0:
				var o: int = i * 4
				for j in 3:
					idx.append_array([o - 4 + j, o + j, o + j + 1, o - 4 + j, o + j + 1, o - 3 + j])
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var n := MeshInstance3D.new()
		n.mesh = mesh
		var m: ShaderMaterial = _shader("stream")
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_streams.append({"from": s["from"], "to": s["to"], "mat": m, "length": walked, "line": centers, "node": n})


func _stand(node: Node3D, at: Vector2, turn: float = 0.0, y: float = INF) -> void:
	node.position = Vector3(at.x, terrain.floor_at(at) if is_inf(y) else y, at.y)
	node.rotation.y = turn
	add_child(node)


func _make_places(data: Dictionary) -> void:
	for id: String in site_at:
		var l: Landmark = Landmark.make(id, _mats["solid"])
		_stand(l, site_at[id], 0.0, data["sites"][id][2])
		_marks[id] = l
		if id == "bath":  # columns, with room to walk in
			for i in 8:
				var a: float = TAU * (i + 0.5) / 8.0
				terrain.add_solid(site_at[id].x + cos(a) * 4.9, site_at[id].y + sin(a) * 4.9, 0.45)
			terrain.add_solid(site_at[id].x, site_at[id].y, 3.4)
		elif id == "terraces":
			for x in 3:
				for z in 3:
					terrain.add_solid(site_at[id].x - 3.4 + x * 2.8, site_at[id].y - 2.7 + z * 2.7, 1.7)
			terrain.add_solid(site_at[id].x + 4.7, site_at[id].y - 2.0, 1.2)
		elif id == "orchard":
			terrain.add_solid(site_at[id].x + 1.0, site_at[id].y, 1.5)
			terrain.add_solid(site_at[id].x + 3.3, site_at[id].y - 0.5, 1.1)
		else:
			terrain.add_solid(site_at[id].x, site_at[id].y, SIZE[id])
		if id == "lighthouse":
			_walls.append(Vector4(site_at[id].x, site_at[id].y, SIZE[id] + 0.5, 99.0))
		if Figure.LOOKS.has(id):
			var p: Person = Person.make(id, _mats["solid"])
			var o: Vector2 = site_at[id] + (Landmark.STAND[id] as Vector2) + Vector2(1.7, 0.4)
			_stand(p, o, 0.0)
			terrain.add_solid(o.x, o.y, 0.35)
			people[id] = p
	for h: Array in data["houses"]:
		var n: Node3D = Assets.scene("house_%d" % int(h[3]), _mats["solid"])
		_stand(n, Vector2(h[0], h[1]), h[2])
		for o: float in [-1.2, 0.0, 1.2]:
			var q: Vector3 = n.transform * Vector3(o, 0, 0)
			terrain.add_solid(q.x, q.z, 2.15)
			_walls.append(Vector4(q.x, q.z, 2.9, n.position.y + 6.0))
	for p: Array in data["carvings"]:
		var n: Node3D = Assets.scene("carved_stone", _mats["solid"])
		var at := Vector2(p[0], p[1])
		_stand(n, at, atan2(-at.x, -at.y) if at.length() > 1.0 else 0.0)
		terrain.add_solid(at.x, at.y, 0.6)
		_carvings.append(at)
	for id: String in data["items"]:
		if GameState.items.has(id):
			continue
		items[id] = Vector2(data["items"][id][0], data["items"][id][1])
		var n := Node3D.new()
		var m: Node3D = Assets.scene(id, _mats["solid"])
		m.scale = Vector3.ONE * 1.25
		n.add_child(m)
		n.add_child(_shaft())
		_stand(n, items[id])
		_item_nodes[id] = n


## A soft column of light over something worth walking to.
func _shaft() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var a := Vector3(cos(TAU * i / 14.0), 0, sin(TAU * i / 14.0)) * 0.55
		var b := Vector3(cos(TAU * (i + 1) / 14.0), 0, sin(TAU * (i + 1) / 14.0)) * 0.55
		var up := Vector3(0, 6.5, 0)
		var lo := Color(1.0, 0.92, 0.6, 0.5)
		var hi := Color(1.0, 0.92, 0.6, 0.0)
		for q: Array in [[a, lo], [b, lo], [b + up, hi], [a, lo], [b + up, hi], [a + up, hi]]:
			st.set_color(q[1])
			st.add_vertex(q[0])
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _make_decks() -> void:
	for i in 2:
		var a: Vector2 = terrain.decks[i]["from"]
		var b: Vector2 = terrain.decks[i]["to"]
		_stand(Assets.scene(["jetty", "bridge"][i], _mats["solid"]), a, atan2(b.x - a.x, b.y - a.y), terrain.decks[i]["h"])
	var end: Vector2 = terrain.decks[0]["to"]
	boat = Boat.make(_mats["solid"])
	boat.position = Vector3(end.x + 2.8, 0.05, end.y - 2.2)
	boat.rotation.y = PI
	add_child(boat)
	site_at["boat"] = Vector2(end.x, end.y - 1.6)


func _make_plants(data: Dictionary) -> void:
	var sets: Dictionary = {}
	for p: Array in data["props"]:
		var kind: String = p[0]
		var n: int = Flora.VARIANTS[kind]
		var v: int = int(p[4]) % n
		var y: float = terrain.ground(p[1], p[2])
		var t := Transform3D(Basis(Vector3.UP, float(p[4]) * 0.7).scaled(Vector3.ONE * float(p[3])), Vector3(p[1], y, p[2]))
		var list: Array[Transform3D] = sets.get_or_add(kind if n == 1 else "%s_%d" % [kind, v], [] as Array[Transform3D])
		list.append(t)
		if Flora.TRUNK_RADIUS.has(kind):
			terrain.add_solid(p[1], p[2], float(Flora.TRUNK_RADIUS[kind]) * float(p[3]))
	for key: String in sets:
		add_child(Flora.swarm(Assets.mesh(key), _mats["tree"], sets[key], key != "shell"))
	add_child(Flora.swarm(Assets.mesh("oranges"), _mats["flower"], sets["fruit_tree"]))
	var raw: PackedByteArray = FileAccess.get_file_as_bytes("res://data/grass.bin")
	var tufts: Array[Transform3D] = []
	var blooms: Array[Transform3D] = []
	for i in raw.size() / 6:
		var x: float = raw.decode_s16(i * 6) / 256.0
		var z: float = raw.decode_s16(i * 6 + 2) / 256.0
		var v: int = raw.decode_s16(i * 6 + 4)
		var s: float = 0.7 + v / 256.0 * 0.8
		var t := Transform3D(Basis(Vector3.UP, v * 1.3).scaled(Vector3(s, s, s)), Vector3(x, terrain.ground(x, z) - 0.02, z))
		if v % 11 == 0:
			blooms.append(t)
		else:
			tufts.append(t)
	_grass = Flora.swarm(Assets.mesh("grass"), _mats["grass"], tufts, false)
	add_child(_grass)
	add_child(Flora.swarm(Assets.mesh("wildflower"), _mats["flower"], blooms, false))


func _make_life() -> void:
	for i in 7:
		_birds.append(Assets.scene("seagull", _mats["solid"]))
		add_child(_birds[-1])
	for i in 12:
		_flutter.append(Assets.scene("butterfly_%d" % (i % 3), _mats["solid"]))
		add_child(_flutter[-1])


# --- water and light ---------------------------------------------------------

func refresh() -> void:
	bloom["garden"] = 1.0 if GameState.all_restored() else bloom["spring"]
	var wells := PackedVector3Array()
	for id: String in _marks:
		var k: float = bloom[id]
		wells.append(Vector3(site_at[id].x, site_at[id].y, k * BLOOM if k > 0.0 else 0.0))
		(_marks[id] as Landmark).wet = k
	wells.append(Vector3(0, 0, 110.0 if GameState.all_restored() else 0.0))
	for m: String in ["ground", "tree", "grass", "flower"]:
		(_mats[m] as ShaderMaterial).set_shader_parameter("wells", wells)
	for s in _streams:
		var k: float = bloom[s["from"]]
		(s["mat"] as ShaderMaterial).set_shader_parameter("filled", float(s["length"]) * minf(1.0, k * 1.15) if k > 0.0 else 0.0)
		(s["node"] as Node3D).visible = k > 0.0


func _set_dusk(k: float) -> void:
	dusk = k
	_sun.light_color = Color("fff1d6").lerp(Color("e58a7a"), k)
	_sun.light_energy = lerpf(0.62, 0.32, k) * (PLAIN_SUN if _plain else 1.0)
	_env.ambient_light_color = Color("a9b9dc").lerp(Color("6a62a8"), k)
	_env.ambient_light_energy = lerpf(0.47, 0.5, k)
	_env.fog_light_color = Color("b4d9da").lerp(Color("8a5a84"), k)
	(_mats["sky"] as ShaderMaterial).set_shader_parameter("dusk", k)
	(_mats["solid"] as ShaderMaterial).set_shader_parameter("glow", k)
	var sea: ShaderMaterial = _mats["sea"]
	sea.set_shader_parameter("dusk", k)
	var far: Color = Color("a5d4d6").lerp(Color("d5838c"), k)
	sea.set_shader_parameter("far_color", Vector3(far.r, far.g, far.b))
	for s in _streams:
		(s["mat"] as ShaderMaterial).set_shader_parameter("dusk", k)
	for id: String in _marks:
		(_marks[id] as Landmark).set_dusk(k)


## Water rises at the place, then the view follows the stream to wherever it leads next.
func restore(id: String) -> void:
	if people.has(id):
		(people[id] as Person).pose = "cheer"
	player.pose = "cheer"
	focus(id, 1.25)
	var out: Array[Dictionary] = _streams.filter(func(s: Dictionary) -> bool: return s["from"] == id)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		bloom[id] = k
		refresh(), 0.0, 1.0, 5.0 if out.is_empty() else 6.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(2.0).timeout
	player.pose = ""
	if not out.is_empty():
		var line: PackedVector3Array = out[0]["line"]
		var ride := create_tween()
		ride.tween_method(func(k: float) -> void:
			var i: int = clampi(int(k * (line.size() - 1)), 0, line.size() - 1)
			var at: Vector3 = line[i]
			var from: Vector3 = at + Vector3(0, 11, 14)
			from.y = maxf(from.y, terrain.ground(from.x, from.z) + 5.0)
			_shot = {"at": at, "from": from}, 0.15, 1.0, 5.0).set_trans(Tween.TRANS_SINE)
		await ride.finished
		await get_tree().create_timer(0.7).timeout
	elif tw.is_running():
		await tw.finished
	if people.has(id):
		(people[id] as Person).pose = ""
	release_view()


func light_beam() -> void:
	(_marks["lighthouse"] as Landmark).light()


# --- camera --------------------------------------------------------------------

func focus(id: String, back: float = 1.0) -> void:
	var o: Vector2 = site_at[id]
	var h: float = {"lighthouse": 6.0, "lift": 4.2, "bath": 2.6, "spring": 2.4}.get(id, 1.6)
	var at := Vector3(o.x, terrain.ground(o.x, o.y) + h, o.y)
	var d: float = (7.0 + h * 2.2) * back
	var best := Vector3.ZERO
	for a: float in [0.45, 0.0, -0.5, 1.0, -1.0, 1.6, -1.6, 2.6]:  # the first side with a clear view
		best = at + Vector3(sin(a) * d, 3.0 + h * 0.35, cos(a) * d)
		if terrain.ground(best.x, best.z) < best.y - 1.5 and terrain.ground((best.x + at.x) * 0.5, (best.z + at.z) * 0.5) < (best.y + at.y) * 0.5 - 0.8:
			break
	best.y = maxf(best.y, terrain.ground(best.x, best.z) + 1.5)
	_shot = {"at": at, "from": best}


func view(at: Vector3, from: Vector3) -> void:
	_shot = {"at": at, "from": from}


func release_view() -> void:
	_shot = {}


func _camera(delta: float) -> void:
	var at: Vector3
	var from: Vector3
	var ease_: float = 9.0
	if not _shot.is_empty():
		at = _shot["at"]
		from = _shot["from"]
		ease_ = 2.2
	else:
		at = Vector3(pos.x, _y + 1.35, pos.y)
		var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		var reach: float = zoom
		for i in range(1, 25):  # come closer rather than look through a hill or a house
			var q: Vector3 = at + dir * zoom * i / 24.0
			if terrain.ground(q.x, q.z) + 0.45 > q.y or _walled(q):
				reach = maxf(1.6, zoom * (i - 1) / 24.0)
				break
		from = at + dir * reach
		from.y = maxf(from.y, terrain.ground(from.x, from.z) + 0.6)
		from.y = maxf(from.y, 0.8)
	var k: float = 1.0 - exp(-delta * ease_)
	_cam_at = _cam_at.lerp(at, k)
	camera.position = camera.position.lerp(from, 1.0 - exp(-delta * (ease_ if _shot.is_empty() else ease_ * 0.8)))
	camera.position.y = maxf(camera.position.y, maxf(terrain.ground(camera.position.x, camera.position.z) + 0.5, 0.6))
	if camera.position.distance_to(_cam_at) > 0.1:
		camera.look_at(_cam_at)


func _walled(q: Vector3) -> bool:
	for w in _walls:
		if q.y < w.w and Vector2(q.x - w.x, q.z - w.y).length_squared() < w.z * w.z:
			return true
	return false


func snap_camera() -> void:
	_camera(100.0)


func turn_view(by: Vector2) -> void:
	yaw -= by.x * 0.0052
	pitch = clampf(pitch + by.y * 0.004, -0.12, 1.15)
	_look_idle = 0.0


# --- input -----------------------------------------------------------------------

func handle(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			zoom = maxf(3.6, zoom - 0.7)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			zoom = minf(16.0, zoom + 0.7)
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if e.pressed:
				_press = e.position
				_dragged = false
			else:
				if not _dragged and _press.is_finite() and e.button_index == MOUSE_BUTTON_LEFT:
					click(e.position)
				_press = Vector2.INF
	elif e is InputEventMouseMotion and _press.is_finite():
		if _dragged or e.position.distance_to(_press) > 10.0:
			if _dragged:
				turn_view(e.relative)
			_dragged = true
	elif e is InputEventMagnifyGesture:
		zoom = clampf(zoom / e.factor, 3.6, 16.0)
	elif e is InputEventPanGesture:
		turn_view(e.delta * 12.0)


func click(screen: Vector2) -> void:
	var o: Vector3 = camera.project_ray_origin(screen)
	var d: Vector3 = camera.project_ray_normal(screen)
	var hit := Vector3.INF
	var t: float = 0.5
	while t < 160.0:
		var p: Vector3 = o + d * t
		for id: String in _marks:
			var c: Vector2 = site_at[id]
			var tall: float = {"lighthouse": 14.0, "lift": 10.0, "bath": 7.0, "spring": 6.0}.get(id, 3.0)
			var base: float = (_marks[id] as Node3D).position.y
			if Vector2(p.x, p.z).distance_to(c) < SIZE[id] and p.y > base - 0.5 and p.y < base + tall:
				if near_site == id:
					_enter(id)
				else:
					visit(id)
				return
		if p.distance_to(boat.position + Vector3(0, 1.0, 0)) < 2.2:
			visit("boat")
			return
		if p.y < terrain.floor_at(Vector2(p.x, p.z), p.y + 0.5):
			hit = p
			break
		if p.y < -0.6:
			return
		t += maxf(0.12, t * 0.008)
	if hit.is_finite() and walk_to(Vector2(hit.x, hit.z)):
		_ping.position = Vector3(hit.x, terrain.floor_at(Vector2(hit.x, hit.z)) + 0.04, hit.z)
		_ping_t = 1.0


func visit(id: String) -> bool:
	return walk_to(site_at[id] + (Landmark.STAND.get(id, Vector2.ZERO) as Vector2), id)


func walk_to(target: Vector2, site: String = "") -> bool:
	_route = terrain.route(pos, target)
	_route_site = site
	_stuck = 0.0
	return not _route.is_empty() or pos.distance_to(target) < 2.0


func walking() -> bool:
	return not _route.is_empty()


func _enter(id: String) -> void:
	_route.clear()
	_route_site = ""
	_vel = Vector2.ZERO
	site_entered.emit(id)


func enter_near() -> void:
	if near_site != "":
		_enter(near_site)


func jump() -> void:
	_jump_wish = 0.14


# --- every frame ------------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_move(delta)
	_look_around(delta)
	_animate_life()
	_camera(delta)
	_ping_t = maxf(0.0, _ping_t - delta * 1.4)
	_ping.visible = _ping_t > 0.0
	_ping.scale = Vector3.ONE * (1.5 - _ping_t * 0.8)
	_ease_load(delta)


## On a machine that cannot keep up, give up shadows and half the grass rather than smoothness.
func _ease_load(delta: float) -> void:
	if _plain or not active:
		return
	_slow = clampf(_slow + (delta if Engine.get_frames_per_second() < 30.0 else -delta), 0.0, 5.0)
	if _slow > 4.0 and _t > 8.0:
		_plain = true
		_sun.shadow_enabled = false
		dusk = dusk
		_grass.multimesh.visible_instance_count = _grass.multimesh.instance_count / 2
		get_viewport().scaling_3d_scale = 0.75


func _wish() -> Vector2:
	var i := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	return i.normalized().rotated(-yaw)


func _move(delta: float) -> void:
	var want := Vector2.ZERO
	if active:
		var i: Vector2 = _wish()
		if i != Vector2.ZERO:
			_route.clear()
			_route_site = ""
			want = i * (SPRINT if Input.is_key_pressed(KEY_SHIFT) else RUN)
		elif not _route.is_empty():
			var left: float = pos.distance_to(_route[0])
			var total: float = left
			for k in range(1, _route.size()):
				total += _route[k - 1].distance_to(_route[k])
			var pace: float = clampf(1.4 + total * 1.5, WALK, RUN)
			if left < maxf(0.25, pace * delta * 1.5) or (left < 0.7 and _route.size() > 1):
				_route.remove_at(0)
				_stuck = 0.0
			if not _route.is_empty():
				want = (_route[0] - pos).normalized() * pace
	_vel = _vel.move_toward(want, delta * (30.0 if _grounded else 9.0))
	_coyote = 0.1 if _grounded else maxf(0.0, _coyote - delta)
	_jump_wish = maxf(0.0, _jump_wish - delta)
	if active and _jump_wish > 0.0 and _coyote > 0.0:
		_jump_wish = 0.0
		_coyote = 0.0
		_grounded = false
		_vy = JUMP
		Sfx.drop(0.6)
	var before: Vector2 = pos
	if _vel.length() > 0.01:
		for part: Vector2 in [_vel, Vector2(_vel.x, 0), Vector2(0, _vel.y)]:
			if part.length() < 0.05:
				continue
			var next: Vector2 = terrain.push_out(pos + part * delta, 0.32)
			if _can_step(next):
				pos = next
				break
	var floor_y: float = terrain.floor_at(pos, _y + 0.3)
	if _grounded:
		if floor_y < _y - 0.45:
			_grounded = false
			_vy = 0.0
		else:
			_y = lerpf(_y, floor_y, 1.0 - exp(-delta * 20.0))
			if terrain.on_deck(pos) or (terrain.ground(pos.x, pos.y) > 0.1 and terrain.steepness(pos.x, pos.y) < 1.0):
				_safe = pos
	else:
		_vy -= GRAVITY * delta
		_y += _vy * delta
		if _y <= floor_y and _vy <= 0.0:
			_y = floor_y
			_grounded = true
			Sfx.dig()
	if not terrain.on_deck(pos) and terrain.ground(pos.x, pos.y) < Terrain.DEEPEST and _y < -0.3:
		Sfx.drop(0.4)  # fell in: back to the last dry spot
		pos = _safe
		_y = terrain.floor_at(pos)
		_grounded = true
		_vel = Vector2.ZERO
		_route.clear()
	var moved: float = before.distance_to(pos) / maxf(delta, 0.0001)
	if not _route.is_empty():
		_stuck = _stuck + delta if moved < 0.4 else 0.0
		if _stuck > 0.6:
			_route.clear()
	var old: float = _heading
	if want.length() > 0.1:
		_heading = lerp_angle(_heading, atan2(want.x, want.y), 1.0 - exp(-delta * 11.0))
	player.lean = lerpf(player.lean, clampf(angle_difference(old, _heading) / maxf(delta, 0.001) * 0.06 * minf(1.0, moved / RUN), -0.35, 0.35), 1.0 - exp(-delta * 8.0))
	player.position = Vector3(pos.x, _y, pos.y)
	player.rotation.y = _heading
	player.speed = lerpf(player.speed, minf(moved, SPRINT), 1.0 - exp(-delta * 14.0))
	player.grounded = _grounded
	player.fall = _vy
	# the view drifts round behind her unless it was just turned by hand
	_look_idle += delta
	if _look_idle > 1.6 and moved > 1.0 and _shot.is_empty():
		var behind: float = angle_difference(yaw, _heading + PI)
		if absf(behind) < 2.4:
			yaw += behind * (1.0 - exp(-delta * 0.9))
		pitch = lerpf(pitch, 0.24, 1.0 - exp(-delta * 0.5))


func _can_step(p: Vector2) -> bool:
	var h: float = terrain.floor_at(p, _y + 0.3)
	var run_: float = maxf(pos.distance_to(p), 0.001)
	if not terrain.on_deck(p) and terrain.ground(p.x, p.y) < Terrain.DEEPEST:
		return terrain.on_deck(pos) or not _grounded
	if terrain.on_deck(p) and h - _y < 0.7:  # a step up onto a bridge or jetty
		return true
	if h > _y + 0.02 and (h - _y) / run_ > Terrain.STEEP * 1.15 and h - _y > 0.05:
		return not _grounded and h < _y + 0.15
	return true


func place_player(at: Vector2, heading: float) -> void:
	pos = at
	_safe = at
	_y = terrain.floor_at(at)
	_heading = heading
	yaw = heading + PI
	_vel = Vector2.ZERO
	_route.clear()
	player.position = Vector3(pos.x, _y, pos.y)
	player.rotation.y = heading


func _on_step() -> void:
	if terrain.ground(pos.x, pos.y) < 0.05 and not terrain.on_deck(pos):
		Sfx.drop(randf_range(0.7, 0.9))
	else:
		Sfx.step()


func _look_around(delta: float) -> void:
	near_site = ""
	var best: float = INF
	for id: String in REACH:
		var d: float = pos.distance_to(site_at[id])
		if d < REACH[id] and d < best:
			best = d
			near_site = id
	if active and _route_site != "" and _route.is_empty():
		var id: String = _route_site
		_route_site = ""
		if near_site == id:
			_enter(id)
	for id: String in items.keys():
		var n: Node3D = _item_nodes[id]
		n.get_child(0).position.y = 0.75 + sin(_t * 2.2) * 0.1
		n.get_child(0).rotation.y = _t * 1.4
		if active and pos.distance_to(items[id]) < 1.3:
			items.erase(id)
			n.queue_free()
			GameState.add_item(id)
			item_found.emit(id)
	if active:
		for i in _carvings.size():
			if not GameState.carvings.has(i) and pos.distance_to(_carvings[i]) < 2.2:
				GameState.find_carving(i)
				carving_found.emit(i)
	var eye := Vector3(pos.x, _y + 1.4, pos.y)
	for id: String in people:
		var p: Person = people[id]
		var d: float = p.position.distance_to(player.position)
		p.mood = bloom[id]
		p.look_at_point = eye if d < 9.0 else Vector3.INF
		if d < 7.0:
			p.rotation.y = lerp_angle(p.rotation.y, atan2(eye.x - p.position.x, eye.z - p.position.z), 1.0 - exp(-delta * 3.0))
		if p.pose != "cheer":
			p.pose = "wave" if d < 14.0 and d > 7.0 and bloom[id] >= 1.0 else ""
	player.look_at_point = Vector3.INF
	if near_site != "" and people.has(near_site) and player.speed < 0.5:
		player.look_at_point = (people[near_site] as Person).position + Vector3(0, 1.45, 0)


func _animate_life() -> void:
	for i in _birds.size():
		var a: float = _t * (0.13 + 0.012 * i) + i * 0.9
		var r: float = 34.0 + 6.0 * (i % 4)
		var b: Node3D = _birds[i]
		b.position = Vector3(cos(a) * r - 5.0, 19.0 + 2.0 * sin(_t * 0.4 + i) + i % 3, sin(a) * r)
		b.rotation = Vector3(0, -a, -0.25)
		var flap: float = sin(_t * 7.0 + i * 2.0) * 0.5 * clampf(sin(_t * 0.6 + i) + 0.6, 0.12, 1.0)
		b.get_node("left").rotation.z = -flap
		b.get_node("right").rotation.z = flap
	var homes: Array = ["garden", "orchard", "terraces", "spring"]
	for i in _flutter.size():
		var home: String = homes[i % 4]
		var b: Node3D = _flutter[i]
		b.visible = bloom[home] > 0.9
		if b.visible:
			var a: float = _t * 0.5 + i * 2.1
			var o: Vector2 = site_at[home] + Vector2(cos(a) * (3.6 + sin(_t * 0.7 + i)), sin(a * 1.3) * 4.2)
			b.position = Vector3(o.x, terrain.ground(o.x, o.y) + 1.3 + 0.4 * sin(_t * 1.7 + i), o.y)
			b.rotation.y = -a
			var flap: float = absf(sin(_t * 9.0 + i)) * 1.2
			b.get_node("left").rotation.z = -flap
			b.get_node("right").rotation.z = flap


## Where something stands on the screen; Vector2.INF when it is behind the camera.
func on_screen(p: Vector3) -> Vector2:
	return Vector2.INF if camera.is_position_behind(p) else camera.unproject_position(p)


func above(id: String, h: float = 3.0) -> Vector3:
	var o: Vector2 = items[id] if items.has(id) else site_at[id]
	return Vector3(o.x, terrain.floor_at(o) + h, o.y)


# --- coming and going ---------------------------------------------------------------

func arrive() -> void:
	var berth: Vector3 = boat.position
	var start: Vector3 = berth + Vector3(7, 0, 46)
	player.pose = "sit"
	active = false
	set_process(false)
	boat.speed = 6.0
	view(berth + Vector3(-6, 6, -40), start + Vector3(-5, 4.5, 11))
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var p: Vector3 = start.bezier_interpolate(start + Vector3(-2, 0, -16), berth + Vector3(3, 0, 14), berth, k)
		var q: Vector3 = start.bezier_interpolate(start + Vector3(-2, 0, -16), berth + Vector3(3, 0, 14), berth, minf(1.0, k + 0.01))
		boat.position = p
		if q.distance_to(p) > 0.001:
			boat.rotation.y = atan2(q.x - p.x, q.z - p.z)
		boat.speed = 6.0 * (1.0 - k)
		_ride()
		var from: Vector3 = p + Vector3(lerpf(-5.0, 7.0, k), lerpf(4.0, 5.0, k), lerpf(9.5, 8.5, k))
		view(p + Vector3(0, 1.8, -2.0).lerp(Vector3(-2, 1.5, -6), k), from), 0.0, 1.0, 6.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_drive_camera(tw)
	await tw.finished
	boat.speed = 0.0
	# hop out onto the jetty
	player.pose = ""
	var a: Vector3 = player.position
	var b := Vector3(site_at["boat"].x + 0.4, terrain.decks[0]["h"], site_at["boat"].y)
	player.grounded = false
	var hop := create_tween()
	hop.tween_method(func(k: float) -> void:
		player.position = a.lerp(b, k) + Vector3(0, 1.3 * sin(k * PI), 0)
		player.rotation = Vector3(0, lerp_angle(PI, atan2(b.x - a.x, b.z - a.z), minf(1.0, k * 3.0)), 0), 0.0, 1.0, 0.7)
	_drive_camera(hop)
	await hop.finished
	player.grounded = true
	set_process(true)
	place_player(Vector2(b.x, b.z), PI)
	release_view()


func depart() -> void:
	active = false
	set_process(false)
	player.speed = 0.0
	var a: Vector3 = player.position
	player.grounded = false
	var hop := create_tween()
	hop.tween_method(func(k: float) -> void:
		player.position = a.lerp(boat.seat(), k) + Vector3(0, 1.2 * sin(k * PI), 0), 0.0, 1.0, 0.7)
	_drive_camera(hop)
	await hop.finished
	player.grounded = true
	player.pose = "sit"
	var o: Vector3 = boat.position
	boat.speed = 5.0
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		boat.position = o.bezier_interpolate(o + Vector3(0, 0, -4), o + Vector3(12, 0, -4), o + Vector3(20, 0, 20), k)
		var q: Vector3 = o.bezier_interpolate(o + Vector3(0, 0, -4), o + Vector3(12, 0, -4), o + Vector3(20, 0, 20), minf(1.0, k + 0.02)) - boat.position
		if q.length() > 0.001:
			boat.rotation.y = lerp_angle(boat.rotation.y, atan2(q.x, q.z), 0.15)
		_ride()
		view(boat.position + Vector3(0, 1.5, 0), o + Vector3(-2, 5, 13)), 0.0, 1.0, 3.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	_drive_camera(tw)
	await tw.finished


func _ride() -> void:
	player.global_transform = Transform3D(boat._body.global_basis.orthonormalized(), boat.seat() + Vector3(0, 0.0, 0))


func _drive_camera(while_: Tween) -> void:
	while while_.is_running():
		await get_tree().process_frame
		var d: float = get_process_delta_time()
		_t += d
		_camera(d * 1.6)
		_animate_life()

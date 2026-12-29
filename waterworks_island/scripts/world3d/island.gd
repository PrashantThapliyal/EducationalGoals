class_name Island
extends Node3D
## The island in 3D: builds the scene from data/island.json, moves the player and the camera,
## and lets water and green spread from each mended place. Ground positions are Vector2(x, z).

signal site_entered(id: String)
signal item_found(id: String)
signal carving_found(index: int)

const WALK := 2.2
const RUN := 4.5
const SPRINT := 7.0
const JUMP := 5.6
const GRAVITY := 15.0
const REACH := 3.6                # how near the working spot of a place counts as being there
const SIZE := {"spring": 2.9, "terraces": 4.2, "orchard": 1.6, "bath": 5.6, "lift": 2.9, "lighthouse": 3.7, "garden": 2.5}
const PAVING := {"garden": [6.4, 0.1], "bath": [6.2, 0.2]}  # radius and height of a place's stone floor
## Parts of the places that stand outside their middle, so nobody walks through them: x, z, radius.
const PARTS := {
	"spring": [[-2.9, -2.4, 0.8], [2.9, -2.4, 0.8], [-3.7, -1.8, 0.65], [3.7, -1.8, 0.65], [4.6, -1.2, 0.65], [5.3, 1.05, 0.5], [4.6, 1.6, 0.5]],
	"bath": [[-3.5, 5.0, 0.7], [3.5, 5.0, 0.7], [-6.4, 6.4, 1.25]],
	"lift": [[-2.2, -2.0, 0.75], [2.2, -2.0, 0.75], [-2.2, 2.0, 0.75], [2.2, 2.0, 0.75]],
	"lighthouse": [[0.0, 0.0, 4.6]],
}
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

var beds: Dictionary = {}        # site id -> ChannelBed
var mixes: Dictionary = {}       # site id -> MixSet
var lifts: Dictionary = {}       # site id -> LiftSet
var errand := Vector3.INF        # where a puzzle wants her to stand and work
var errand_look := Vector3.INF
var errand_pose: String = ""      # how she works there
var carrier: Node3D              # something she rides on
var carried := Vector3.ZERO
var jump_held := false           # a longer press jumps higher
var footfall := Footfall.new()
var trail := Trail.new()
var turned: float = 0.0          # how far the view has been turned by hand
var guide: Person                # a villager who points the way

var _wanderers: Array[Dictionary] = []
var _village: Array = []         # [node, repairs needed]
var _glints: Dictionary = {}
var _skid: float = 0.0
var _idle: float = 0.0
var _fov: float = 52.0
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
const HAZE := 0.0032  # how fast distance fades into the sky, by land and sea

var _sea: MeshInstance3D
var _grass: MultiMeshInstance3D
var _t: float = 0.0
var _way_goal: String = ""
var _way_from := Vector2.INF
var _way_age: float = 0.0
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
	var lands := PackedVector4Array()
	for k: String in ["spring", "terraces", "orchard", "bath", "lighthouse"]:
		var l: Array = data["districts"][k]
		lands.append(Vector4(l[0], l[1], l[2], 0))
	_make_materials(lands)
	_make_light()
	var ground := MeshInstance3D.new()
	ground.mesh = terrain.mesh()
	ground.material_override = _mats["ground"]
	add_child(ground)
	_make_sea()
	_make_streams(data)
	_make_places(data)
	_make_decks()
	_make_kits(data, lands)
	_make_plants(data)
	_make_life()
	_make_village(data)
	terrain.build_routes()
	player = Person.make("player", _mats["solid"])
	player.floor_fn = terrain.floor_at
	player.stepped.connect(_on_step)
	add_child(player)
	add_child(footfall)
	add_child(trail)
	footfall.bloom_with(_mats["solid"])
	add_child(Wonders.make(self, data["wonders"], _mats["solid"]))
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


func _make_materials(lands: PackedVector4Array) -> void:
	_mats = {"ground": _shader("ground"), "solid": _shader("solid"), "tree": _shader("plant"), "grass": _shader("plant"), "flower": _shader("plant"), "sea": _shader("ocean"), "sky": _shader("sky")}
	for m: String in ["ground", "tree", "grass", "flower"]:
		(_mats[m] as ShaderMaterial).set_shader_parameter("lands", lands)
	(_mats["grass"] as ShaderMaterial).set_shader_parameter("grow", 0.45)
	(_mats["grass"] as ShaderMaterial).set_shader_parameter("sway", 0.6)
	(_mats["flower"] as ShaderMaterial).set_shader_parameter("grow", 1.0)
	(_mats["flower"] as ShaderMaterial).set_shader_parameter("sway", 0.4)


func _make_light() -> void:
	_sun.rotation = Vector3(-0.66, 0.75, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 58.0
	_sun.directional_shadow_fade_start = 0.75
	_sun.shadow_bias = 0.12
	_sun.shadow_normal_bias = 2.4
	add_child(_sun)
	var sky := Sky.new()
	sky.sky_material = _mats["sky"]
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.fog_enabled = true
	_env.fog_sun_scatter = 0.15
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
		if PAVING.has(id):
			terrain.paving.append(Vector4(site_at[id].x, site_at[id].y, PAVING[id][0], float(data["sites"][id][2]) + PAVING[id][1]))
		for s: Array in PARTS.get(id, []):
			terrain.add_solid(site_at[id].x + s[0], site_at[id].y + s[1], s[2])
		if id == "garden":  # flower beds
			for i in 12:
				var a: float = TAU * (i / 3 + 0.5) / 4.0
				var o: Vector2 = Vector2.from_angle(a) * 4.4 + Vector2.from_angle(a).orthogonal() * (i % 3 - 1) * 0.8
				terrain.add_solid(site_at[id].x + o.x, site_at[id].y + o.y, 0.7)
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
			if id in ["terraces", "orchard"]:  # behind the bed, out of the way of digging
				o = Vector2(data["beds"][id][0] + 1.2, data["beds"][id][1] - 4.2)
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
		var w: float = 2.1 + 0.2 * (int(h[3]) % 3)  # half its width: corners, doorstep and the jar beside it
		for o: Array in [[-w + 0.45, -1.45, 0.85], [w - 0.45, -1.45, 0.85], [-w + 0.45, 1.45, 0.85], [w - 0.45, 1.45, 0.85], [0.5, 1.95, 0.95], [-w - 0.4, 1.7, 0.4]]:
			var q: Vector3 = n.transform * Vector3(o[0], 0, o[1])
			terrain.add_solid(q.x, q.z, o[2])
	for w: Array in data["wonders"]:
		if w[0] == "view":  # the bench
			terrain.add_solid(w[1], w[2], 0.9)
	for i in 3:  # crates on the jetty
		terrain.add_solid(terrain.decks[0]["from"].x + 0.9, terrain.decks[0]["from"].y + 2.0 + i * 0.75, 0.4)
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
		var g: Node3D = Assets.scene("glint", _spark())
		g.position.y = 1.0
		n.add_child(g)
		_glints[id] = g
		_stand(n, items[id])
		_prints(data["trails"][id], items[id])
		_item_nodes[id] = n


func _spark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color("fff6cf")
	return m


## Someone came this way: old footprints leading off the path.
func _prints(from: Array, to: Vector2) -> void:
	var a := Vector2(from[0], from[1])
	var way: Vector2 = (to - a).normalized()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.1
	mesh.bottom_radius = 0.1
	mesh.height = 0.01
	mesh.radial_segments = 10
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.36, 0.22, 0.17, 0.42)
	var list: Array[Transform3D] = []
	for i in int(a.distance_to(to) / 0.62):
		var p: Vector2 = a + way * i * 0.62 + way.orthogonal() * (0.13 if i % 2 else -0.13)
		var up: Vector3 = terrain.normal(p.x, p.y)
		var ahead: Vector3 = Vector3(way.x, 0, way.y).slide(up).normalized()
		list.append(Transform3D(Basis(up.cross(ahead) * 0.8, up, ahead * 1.6), Vector3(p.x, terrain.ground(p.x, p.y) + 0.03, p.y)))
	add_child(Flora.swarm(mesh, m, list, false))


func _make_decks() -> void:
	for i in 2:
		var a: Vector2 = terrain.decks[i]["from"]
		var b: Vector2 = terrain.decks[i]["to"]
		_stand(Assets.scene(["jetty", "bridge"][i], _mats["solid"]), a, atan2(b.x - a.x, b.y - a.y), terrain.decks[i]["h"])
	var end: Vector2 = terrain.decks[0]["to"]
	boat = Boat.make(_mats["solid"])
	boat.sea = _mats["sea"]
	boat.position = Vector3(end.x + 2.8, 0.05, end.y - 2.2)
	boat.rotation.y = PI
	add_child(boat)
	site_at["boat"] = Vector2(end.x, end.y - 1.6)


## The beds, baths and lifts that puzzles are worked on.
func _make_kits(data: Dictionary, lands: PackedVector4Array) -> void:
	var solid: ShaderMaterial = _mats["solid"]
	for id: String in data["beds"]:
		var b: ChannelBed = ChannelBed.make(solid, lands)
		var at: Array = data["beds"][id]
		b.position = Vector3(at[0], at[2], at[1])
		add_child(b)
		beds[id] = b
		_rest_bed(id)
	mixes["bath"] = MixSet.make(solid, _marks["bath"])
	mixes["bath"].position = (_marks["bath"] as Node3D).position
	mixes["lighthouse"] = MixSet.make(solid)
	mixes["lighthouse"].position = Vector3(data["fuel"][0], data["sites"]["lighthouse"][2], data["fuel"][1])
	mixes["lighthouse"].visible = false
	for id: String in ["lift", "lighthouse"]:
		lifts[id] = LiftSet.make(solid, _marks["lift"] if id == "lift" else null)
		lifts[id].position = (_marks[id] as Node3D).position
	for id: String in mixes:
		add_child(mixes[id])
	for id: String in lifts:
		add_child(lifts[id])
		lifts[id].begin(false)


## A bed at rest: as it was left when mended, or waiting to be dug.
func _rest_bed(id: String) -> void:
	var site: Dictionary = GameState.sites[id]
	var net := FlowNetwork.new()
	var settled: bool = GameState.restored(id)
	if site["kind"] == "garden":
		net.size = FlowNetwork.cell(site["grid"])
		net.source = FlowNetwork.cell(site["source"])
		net.compute()
	else:
		var digs: Array = GameState.stages(id).filter(func(l: Dictionary) -> bool: return l.has("grid") and not l.has("guess"))
		net.load_level(digs[-1])
		if settled:
			for p: Array in digs[-1]["solution"]:
				net.add_path(p)
	show_bed(id, net)
	if settled:
		beds[id].settle()


func show_bed(id: String, net: FlowNetwork) -> void:
	var b: ChannelBed = beds[id]
	b.show_net(net)
	var things: PackedVector2Array = []
	for c: Vector2i in net.basins.keys() + net.blocked.keys() + [net.source]:
		var p: Vector3 = b.spot(Vector2(c))
		things.append(Vector2(p.x, p.z))
	terrain.beds[id] = {"at": Vector2(b.position.x, b.position.z), "half": b.half(), "h": b.position.y + ChannelBed.HIGH, "things": things}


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


## People and things that come back to the village as places are mended.
func _make_village(data: Dictionary) -> void:
	for v: Array in data["village"]:
		var n: Node3D = Assets.scene(v[0], _mats["solid"])
		_stand(n, Vector2(v[1], v[2]), v[3])
		n.position.y += float(v[5])
		_village.append([n, int(v[4])])
	for w: Dictionary in data["wanderers"]:
		var p: Person = Person.make(w["who"], _mats["solid"])
		p.scale = Vector3.ONE * float(w["size"])
		p.floor_fn = terrain.floor_at
		add_child(p)
		var line: PackedVector2Array = []
		for q: Array in w["way"]:
			line.append(Vector2(q[0], q[1]))
		_wanderers.append({"p": p, "way": line, "at": line[0], "next": 1 % line.size(), "wait": 0.0, "needs": int(w["needs"]), "pace": float(w["pace"])})
	guide = _wanderers[0]["p"]
	_refresh_village()


func _refresh_village() -> void:
	var n: int = 0
	for id: String in people:
		n += 1 if GameState.restored(id) else 0
	for v: Array in _village:
		var on: bool = n >= int(v[1])
		if on and not v[0].visible and is_inside_tree() and _t > 1.0:
			var full: Vector3 = v[0].scale
			v[0].scale = full * 0.01
			create_tween().tween_property(v[0], "scale", full, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		v[0].visible = on
	for w in _wanderers:
		w["p"].visible = n >= w["needs"]


func _walk_village(delta: float) -> void:
	for w in _wanderers:
		var p: Person = w["p"]
		if not p.visible:
			continue
		var at: Vector2 = w["at"]
		var near: float = at.distance_to(pos)
		var goal: Vector2 = w["way"][w["next"]]
		var pace: float = 0.0
		w["wait"] = maxf(0.0, w["wait"] - delta)
		p.look_at_point = Vector3(pos.x, _y + 1.4, pos.y) if near < 6.0 else Vector3.INF
		if w["way"].size() == 1 or near < 2.2:
			p.pose = "cheer" if near < 2.2 and w["needs"] > 0 else p.pose
		elif w["wait"] <= 0.0:
			p.pose = ""
			pace = w["pace"]
			var d: Vector2 = goal - at
			if d.length() < 0.3:
				w["next"] = (w["next"] + 1) % w["way"].size()
				w["wait"] = randf_range(0.0, 2.5)
			else:
				at += d.normalized() * pace * delta
				p.rotation.y = lerp_angle(p.rotation.y, atan2(d.x, d.y), 1.0 - exp(-delta * 7.0))
		w["at"] = at
		p.speed = lerpf(p.speed, pace, 1.0 - exp(-delta * 8.0))
		p.position = Vector3(at.x, terrain.floor_at(at), at.y)
	_point(guide, delta, 14.0)


## Turns someone toward the next goal, arm out, while she is near enough to see it.
func _point(p: Person, delta: float, reach: float) -> void:
	var goal: String = GameState.next_goal()
	var d: float = p.position.distance_to(player.position)
	if goal == "" or d > reach or d < 1.2 or not (items.has(goal) or site_at.has(goal)):
		if p.pose == "point":
			p.pose = ""
		return
	var to: Vector2 = items[goal] if items.has(goal) else site_at[goal]
	p.pose = "point"
	p.rotation.y = lerp_angle(p.rotation.y, atan2(to.x - p.position.x, to.y - p.position.z), 1.0 - exp(-delta * 4.0))


func _make_life() -> void:
	for i in 7:
		_birds.append(Assets.scene("seagull", _mats["solid"]))
		add_child(_birds[-1])
	for i in 12:
		_flutter.append(Assets.scene("butterfly_%d" % (i % 3), _mats["solid"]))
		add_child(_flutter[-1])


# --- water and light ---------------------------------------------------------

func refresh() -> void:
	_refresh_village()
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
	_sun.light_color = Color("ffeac6").lerp(Color("ff9d7e"), k)
	_sun.light_energy = lerpf(0.54, 0.44, k) * (PLAIN_SUN if _plain else 1.0)
	_env.ambient_light_color = Color("7f9df0").lerp(Color("6a62a8"), k)
	_env.ambient_light_energy = lerpf(0.62, 0.55, k)
	var haze := Color(0.97, 0.89, 0.72).lerp(Color(0.86, 0.48, 0.46), k)  # the sky's colour at the horizon, as light
	_env.fog_density = lerpf(HAZE, HAZE * 0.35, k)  # the evening is clear
	_env.fog_light_color = haze.linear_to_srgb()
	(_mats["sky"] as ShaderMaterial).set_shader_parameter("dusk", k)
	(_mats["solid"] as ShaderMaterial).set_shader_parameter("glow", k)
	var sea: ShaderMaterial = _mats["sea"]
	sea.set_shader_parameter("dusk", k)
	sea.set_shader_parameter("haze", _env.fog_density)
	sea.set_shader_parameter("far_color", Vector3(haze.r, haze.g, haze.b))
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
	Sfx.fanfare()
	(_mats["ground"] as ShaderMaterial).set_shader_parameter("pulse", 1.0)
	tw.tween_method(func(k: float) -> void:
		(_mats["ground"] as ShaderMaterial).set_shader_parameter("pulse", sin(k * PI))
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
	var o: Vector2 = items[id] if items.has(id) else site_at[id]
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


## Someone's face, seen from the side she stands on.
func face(p: Person) -> void:
	var o: Vector3 = p.position + Vector3(0, 1.3, 0)
	var way: Vector3 = Vector3(player.position.x - o.x, 0, player.position.z - o.z).normalized().rotated(Vector3.UP, 0.75)
	var from: Vector3 = o + way * 3.6 + Vector3(0, 0.5, 0)
	from.y = maxf(from.y, terrain.ground(from.x, from.z) + 0.8)
	_shot = {"at": o - Vector3(0, 0.35, 0), "from": from}


## A look at the next thing to do, and then along the way that leads there.
func show_goal() -> void:
	var goal: String = GameState.next_goal()
	if goal == "":
		return
	focus(goal)
	await get_tree().create_timer(2.8).timeout
	face_way()


func face_way() -> void:
	_way_goal = ""
	_show_way(0.0)
	var far: float = 0.0
	for i in range(1, trail.way.size()):
		far += trail.way[i - 1].distance_to(trail.way[i])
		if far > 5.0 or i == trail.way.size() - 1:
			var to: Vector2 = trail.way[i] - pos
			yaw = atan2(-to.x, -to.y)
			_heading = atan2(to.x, to.y)
			break
	release_view()


## Where to stand for something: the working spot of a place, or the thing itself.
func goal_spot(id: String) -> Vector2:
	return items[id] if items.has(id) else site_at[id] + (Landmark.STAND.get(id, Vector2.ZERO) as Vector2)


func _show_way(delta: float) -> void:
	var goal: String = GameState.next_goal()
	trail.visible = goal != "" and not errand.is_finite() and carrier == null
	if not trail.visible:
		return
	_way_age += delta
	if goal != _way_goal or (_way_age > 0.5 and pos.distance_to(_way_from) > 1.0):
		_way_goal = goal
		_way_age = 0.0
		_way_from = pos
		var way := PackedVector2Array([pos])
		way.append_array(terrain.route(pos, goal_spot(goal)))
		trail.way = way
		trail.beam.position = above(goal, 0.0)
	var near: float = pos.distance_to(goal_spot(goal))
	trail.beam.visible = near > 5.0
	trail.run(delta, terrain, pos)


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
		at = Vector3(pos.x, _y + 1.35, pos.y) + Vector3(_vel.x, 0, _vel.y) * 0.22  # look where she is going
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
	_fov = lerpf(_fov, 52.0 + (6.0 if _shot.is_empty() and _vel.length() > RUN + 0.6 else 0.0), 1.0 - exp(-delta * 4.0))
	camera.fov = _fov
	for m: String in ["tree", "flower", "grass"]:  # leaves between the camera and her thin out, and grass parts around her
		(_mats[m] as ShaderMaterial).set_shader_parameter("eye", camera.position)
		(_mats[m] as ShaderMaterial).set_shader_parameter("her", player.position + Vector3(0, 1.1, 0) if _shot.is_empty() else camera.position)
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
	turned += absf(by.x) * 0.0052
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
	_walk_village(delta)
	_animate_life()
	_show_way(delta)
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
	if carrier:
		player.global_position = carrier.global_position + carried
		player.rotation.y = lerp_angle(player.rotation.y, 0.0, 1.0 - exp(-delta * 6.0))
		player.speed = 0.0
		pos = Vector2(player.position.x, player.position.z)
		_y = player.position.y
		return
	var want := Vector2.ZERO
	var working: bool = not active and errand.is_finite()
	if working:
		var to: Vector2 = Vector2(errand.x, errand.z) - pos
		want = to.normalized() * minf(4.2, to.length() * 5.0) if to.length() > 0.08 else Vector2.ZERO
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
			var pace: float = clampf(1.4 + total * 1.5, WALK, RUN + clampf((total - 16.0) * 0.15, 0.0, 1.8))
			if left < maxf(0.25, pace * delta * 1.5) or (left < 0.7 and _route.size() > 1):
				_route.remove_at(0)
				_stuck = 0.0
			if not _route.is_empty():
				want = (_route[0] - pos).normalized() * pace
	var fast: float = _vel.length()
	var turning: bool = want != Vector2.ZERO and want.dot(_vel) < -0.3 * fast * want.length()
	var grip: float = 15.0  # gathers speed, stops short, and skids out of a sprint
	if want == Vector2.ZERO or turning:
		grip = 13.0 if fast > RUN + 0.8 or _skid > 0.1 else 26.0
		if fast > RUN + 1.2 and _skid == 0.0 and _grounded:
			_skid = 1.0
			Sfx.dig()
			footfall.burst(player.position)
	_skid = move_toward(_skid, 0.0, delta * 2.2)
	player.brake = lerpf(player.brake, _skid if fast > 1.0 else 0.0, 1.0 - exp(-delta * 12.0))
	_vel = _vel.move_toward(want, delta * (grip if _grounded else 9.0))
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
			var next: Vector2 = pos + part * delta if working else terrain.push_out(pos + part * delta, 0.32)
			if working or _can_step(next):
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
		var pull: float = 1.0
		if absf(_vy) < 1.3:
			pull = 0.6  # light at the top
		elif _vy > 0.0 and not jump_held:
			pull = 2.3
		_vy -= GRAVITY * pull * delta
		_y += _vy * delta
		if _y <= floor_y and _vy <= 0.0:
			_y = floor_y
			_grounded = true
			Sfx.dig()
			if _vy < -4.0 and surface() != "wood":
				footfall.burst(player.position)
	if not terrain.on_deck(pos) and terrain.ground(pos.x, pos.y) < Terrain.DEEPEST and _y < -0.3:
		Sfx.drop(0.4)  # fell in: back to the last dry spot
		pos = _safe
		_y = terrain.floor_at(pos)
		_grounded = true
		_vel = Vector2.ZERO
		_route.clear()
	var moved: float = before.distance_to(pos) / maxf(delta, 0.0001)
	if not _route.is_empty():
		_stuck = _stuck + delta if moved < 0.4 and active else 0.0
		if _stuck > 0.6:
			_route.clear()
	var old: float = _heading
	if working and want.length() < 1.0:
		_heading = lerp_angle(_heading, atan2(errand_look.x - pos.x, errand_look.z - pos.y), 1.0 - exp(-delta * 8.0))
		player.pose = errand_pose
	elif want.length() > 0.1:
		player.pose = ""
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


## What she is standing on.
func surface() -> String:
	var h: float = terrain.ground(pos.x, pos.y)
	for d in terrain.decks:
		if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos, d["from"], d["to"])) < d["w"] and _y > h + 0.05:
			return "wood"
	if h < 0.08:
		return "water"
	for id: String in ["bath", "garden", "lighthouse", "lift"]:
		if pos.distance_to(site_at[id]) < {"bath": 6.2, "garden": 5.0, "lighthouse": 4.2, "lift": 2.7}[id]:
			return "stone"
	if h < 2.0:
		return "sand"
	for id: String in bloom:
		if site_at.has(id) and pos.distance_to(site_at[id]) < bloom[id] * BLOOM - 5.0:
			return "grass"
	return "earth"


func _on_step() -> void:
	var on: String = surface()
	Sfx.step(on)
	footfall.step(player.position, _heading, on, player.speed)


func _look_around(delta: float) -> void:
	near_site = ""
	var best: float = INF
	for id: String in site_at:
		var d: float = pos.distance_to(site_at[id] + (Landmark.STAND.get(id, Vector2.ZERO) as Vector2))
		if d < REACH and d < best:
			best = d
			near_site = id
	if active and _route_site != "" and _route.is_empty():
		var id: String = _route_site
		_route_site = ""
		if near_site == id:
			_enter(id)
	for id: String in items.keys():
		var n: Node3D = _item_nodes[id]
		n.get_child(0).position.y = 0.12
		n.get_child(0).rotation.z = 0.5
		var g: Node3D = _glints[id]  # a glint now and then, to be noticed from afar
		var k: float = maxf(0.0, 1.0 - absf(fmod(_t, 2.4) - 0.5) * 2.4)
		g.scale = Vector3.ONE * maxf(0.001, k * (0.5 + 0.06 * pos.distance_to(items[id])))
		g.global_rotation = Vector3(camera.global_rotation.x, camera.global_rotation.y, _t * 0.8)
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
		if d < 7.0 and p.pose != "point":
			p.rotation.y = lerp_angle(p.rotation.y, atan2(eye.x - p.position.x, eye.z - p.position.z), 1.0 - exp(-delta * 3.0))
		if d < 6.0 and bloom[id] >= 1.0 and active:
			_point(p, delta, 6.0)
		elif active and p.pose != "cheer":
			p.pose = "wave" if d < 14.0 and d > 7.0 and bloom[id] >= 1.0 else ""
	player.look_at_point = Vector3.INF
	_idle = _idle + delta if active and player.speed < 0.2 else 0.0
	if active:
		var goal: String = GameState.next_goal()
		var gaze: bool = _idle > 5.0 and fmod(_idle, 12.0) > 5.0 and goal != "" and near_site == ""
		player.pose = "shade" if gaze else ""
		if gaze:  # left alone, she looks out toward what needs her
			var to: Vector3 = above(goal, 2.0)
			_heading = lerp_angle(_heading, atan2(to.x - pos.x, to.z - pos.y), 1.0 - exp(-delta * 2.0))
			player.look_at_point = to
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

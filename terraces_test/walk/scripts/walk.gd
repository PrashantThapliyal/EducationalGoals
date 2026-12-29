extends Node3D
## A short walk from the beach up to the terraces, to judge movement, sound and the look of the place.

const WALK := 1.4
const JOG := 4.8
const SPRINT := 7.4
const GATE := Vector2(0, -21.2)
const EYE := 1.35

var land := Land.new()
var sound := Sound.new()
var her: KitPerson
var rosa: KitPerson
var solids: Array[Vector3] = []     # x, z, radius
var leaves: Array[ShaderMaterial] = []
var _kit: Dictionary = {}           # one material for each painted picture
var _solid := ShaderMaterial.new()
var _hill := ShaderMaterial.new()
var _sea := ShaderMaterial.new()
var _crops: Array[ShaderMaterial] = []
var _runs: Array[ShaderMaterial] = []
var _gate: Node3D
var _cam := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _yaw := 0.0                     # the camera looks up the hill
var _pitch := 0.16
var _dist := 4.6
var _aim := Vector3.ZERO
var _vel := Vector2.ZERO
var _facing := PI
var _up := 0.0
var _busy := 0.0
var _open := false
var _idle_look := 0.0
var _touch_move := -1
var _touch_look := -1
var _touch_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _hint := Label.new()
var _act := Button.new()
var _swap := Button.new()
var _jump := Button.new()
var _clock := 0.0
var _moved := false
var script_move := Vector3.INF      # used by the picture test: x, z of the wish and pace


func _ready() -> void:
	_solid.shader = load("res://shaders/solid.gdshader")
	_light()
	_ground()
	_trees()
	_village()
	_works()
	add_child(sound)
	for z: Vector2 in [Vector2(13, -29), Vector2(21, -14), Vector2(18, 4), Vector2(19, 16)]:
		sound.place("river", _on(z), -4.0, 3.2)
	sound.place("waves", _on(Vector2(-6, 38)), -3.0, 7.0)
	her = _person("player", Vector2(-1, 30), PI)
	her.stepped.connect(func() -> void: sound.step(land.surface(_flat(her)), clampf(_vel.length() / SPRINT, 0.0, 1.0)))
	rosa = _person("terraces", Vector2(2.1, -18.6), PI * 0.93)
	rosa.talk = true
	solids.append(Vector3(2.1, -18.6, 0.45))
	add_child(_cam)
	_cam.fov = 55.0
	_cam.far = 420.0
	_aim = her.position + Vector3(0, EYE, 0)
	_screen()
	_camera(10.0)


func _person(who: String, at: Vector2, turn: float) -> KitPerson:
	var p := KitPerson.dressed(who, _solid)
	add_child(p)
	p.position = _on(at)
	p.rotation.y = turn
	p.floor_fn = func(q: Vector2, _y: float) -> float: return land.at(q)
	return p


func _on(p: Vector2) -> Vector3:
	return Vector3(p.x, land.at(p), p.y)


func _flat(n: Node3D) -> Vector2:
	return Vector2(n.position.x, n.position.z)


func _light() -> void:
	_sun.rotation = Vector3(deg_to_rad(-44), deg_to_rad(38), 0)
	_sun.light_color = Color("ffeac6")
	_sun.light_energy = 0.62
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 60.0
	_sun.shadow_bias = 0.05
	_sun.shadow_normal_bias = 1.4
	add_child(_sun)
	var env := Environment.new()
	var sky := Sky.new()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = paint
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8fa6ee")
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_density = 0.0036
	env.fog_sun_scatter = 0.15
	env.fog_sky_affect = 0.0
	env.fog_light_color = Color(0.97, 0.89, 0.72).linear_to_srgb()
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)


func _show(m: Mesh, mat: Material, shadow := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _ground() -> void:
	_hill.shader = load("res://shaders/hill.gdshader")
	_show(land.mesh(), _hill, true)
	_sea.shader = load("res://shaders/ocean.gdshader")
	_sea.set_shader_parameter("ground", land.picture())
	_sea.set_shader_parameter("half_size", Land.HALF)
	_sea.set_shader_parameter("haze", 0.0036)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(840, 840)
	sheet.subdivide_width = 120
	sheet.subdivide_depth = 120
	_show(sheet, _sea)
	_show(land.ribbon(land.stream, 1.75, 0.5), _water(1000.0))


func _water(filled: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stream.gdshader")
	m.set_shader_parameter("filled", filled)
	m.set_shader_parameter("bank", 0.45)
	return m


# ---- the kits

func _painted(from: Material, extra: Dictionary = {}) -> ShaderMaterial:
	var s := from as BaseMaterial3D
	var key: String = str(s.albedo_texture.resource_path if s.albedo_texture else "", s.albedo_color, extra)
	if _kit.has(key):
		return _kit[key]
	var called: String = s.resource_name.to_lower()
	var green: bool = called.contains("lea") or called.contains("grass") or called.contains("flower") or called.contains("vine")
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/kit.gdshader")
	m.set_shader_parameter("paint", s.albedo_texture)
	m.set_shader_parameter("tint", s.albedo_color)
	m.set_shader_parameter("leafy", 1.0 if green else 0.0)
	m.set_shader_parameter("cut", 0.4 if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else 0.0)
	for k: String in extra:
		m.set_shader_parameter(k, extra[k])
	m.set_shader_parameter("fades", 1.0 if green or called.contains("bark") else 0.0)
	if called.contains("grass"):
		m.set_shader_parameter("tint", Color(0.62, 0.72, 0.55))
	if green or called.contains("bark"):
		leaves.append(m)
	_kit[key] = m
	return m


func _model(path: String, extra: Dictionary = {}) -> Node3D:
	var n: Node3D = (load("res://assets/%s.gltf" % path) as PackedScene).instantiate()
	for c: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in c.mesh.get_surface_count():
			c.set_surface_override_material(i, _painted(c.mesh.surface_get_material(i), extra))
	return n


func _put(path: String, at: Vector3, turn := 0.0, size := 1.0, parent: Node3D = self) -> Node3D:
	var n := _model(path)
	n.position = at
	n.rotation.y = turn
	n.scale *= size
	parent.add_child(n)
	return n


## Many copies of one plant in one draw.
func _swarm(path: String, places: Array[Transform3D], shadow: bool, extra: Dictionary = {}) -> void:
	if places.is_empty():
		return
	var n := _model(path, extra)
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
		var show_ := MultiMeshInstance3D.new()
		show_.multimesh = mm
		show_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(show_)
	n.free()


func _free(p: Vector2, path_gap: float) -> bool:
	if land.at(p) < 1.7 or land.in_field(p, 1.0 + path_gap * 0.3) or Land.away(p, land.path) < path_gap or Land.away(p, land.stream) < 1.7 + path_gap * 0.4:
		return false
	for line: Array in [Land.FEED, Land.LEFT, Land.RIGHT]:
		if Land.away(p, PackedVector2Array(line)) < 0.8 + path_gap * 0.5:
			return false
	for f: Vector3 in Land.FLAT:
		if p.distance_to(Vector2(f.x, f.y)) < f.z * (0.62 if path_gap < 2.0 else 1.15):
			return false
	return true


func _scatter(path: String, how_many: int, box: Rect2, gap: float, sizes: Vector2, rng: RandomNumberGenerator, trunk := 0.0, clump := 0.0, shadow := false, extra: Dictionary = {}) -> void:
	var out: Array[Transform3D] = []
	var tries := 0
	while out.size() < how_many and tries < how_many * 12:
		tries += 1
		var p := Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
		if clump > 0.0 and sin(p.x * 0.55 + 2.0) * cos(p.y * 0.47) + sin(p.x * 0.21 - p.y * 0.3) < clump:
			continue
		if not _free(p, gap):
			continue
		if trunk > 0.0 and solids.any(func(s: Vector3) -> bool: return Vector2(s.x, s.y).distance_to(p) < s.z + trunk + 2.2):
			continue
		var size: float = rng.randf_range(sizes.x, sizes.y)
		out.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), _on(p) - Vector3(0, 0.04, 0)))
		if trunk > 0.0:
			solids.append(Vector3(p.x, p.y, trunk * size))
	_swarm(path, out, shadow, extra)


func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var all := Rect2(-40, -46, 80, 74)
	# one big old tree beside the path is the thing to walk towards
	_put("nature/TwistedTree_1", _on(Vector2(-6.5, -4.5)) - Vector3(0, 0.1, 0), 2.6, 0.62)
	solids.append(Vector3(-6.5, -4.5, 1.0))
	for t: Array in [["CommonTree_1", 17, 0.9, 1.25], ["CommonTree_3", 13, 0.8, 1.1], ["CommonTree_5", 17, 0.9, 1.3], ["Pine_1", 14, 1.0, 1.5], ["Pine_3", 12, 1.0, 1.5]]:
		_scatter("nature/" + t[0], t[1], all, 3.4, Vector2(t[2], t[3]), rng, 0.4, 0.0, true)
	for r: Array in [["Rock_Medium_1", 14], ["Rock_Medium_2", 12], ["Rock_Medium_3", 10]]:
		_scatter("nature/" + r[0], r[1], all, 2.4, Vector2(0.45, 1.1), rng, 1.3, 0.0, true)
	for b: Array in [["Bush_Common", 7], ["Bush_Common_Flowers", 60], ["Fern_1", 40]]:
		_scatter("nature/" + b[0], b[1], all, 2.0, Vector2(0.6, 1.05), rng, 0.0, 0.1, true)
	var near := Rect2(-24, -32, 48, 58)
	for g: Array in [["Grass_Common_Short", 1500, 0.35, 0.6, -0.3], ["Grass_Common_Tall", 520, 0.35, 0.55, 0.3], ["Grass_Wispy_Tall", 260, 0.4, 0.6, 0.5], ["Clover_1", 260, 0.35, 0.6, 0.1], ["Flower_3_Group", 90, 0.32, 0.45, 0.5], ["Flower_4_Group", 90, 0.3, 0.42, 0.5]]:
		_scatter("nature/" + g[0], g[1], near, 1.15, Vector2(g[2], g[3]), rng, 0.0, g[4], false, {"part": 1.0})


func _village() -> void:
	_house(Vector2(-13, 3), 1.15, "Plaster", "UnevenBrick")
	_house(Vector2(-9.5, 14), 1.9, "UnevenBrick", "Plaster")
	_house(Vector2(11.5, -1), -1.2, "Plaster", "UnevenBrick")
	for f: Array in [[Vector2(-8.4, 4.6), 0.4], [Vector2(-8.0, 6.6), 0.2], [Vector2(7.8, 2.6), -1.1], [Vector2(8.6, 4.4), -1.3]]:
		_put("village/Prop_WoodenFence_Extension1", _on(f[0]), f[1] + PI * 0.5)
	_put("village/Prop_Wagon", _on(Vector2(-6.2, 10.4)), 2.2, 0.8)
	solids.append(Vector3(-6.2, 10.4, 1.2))
	for p: Array in [["props/Barrel", Vector2(-9.6, 4.9), 1.0], ["props/Barrel", Vector2(8.7, -0.9), 1.0], ["village/Prop_Crate", Vector2(8.3, 0.4), 0.7], ["props/Bucket_Wooden_1", Vector2(2.9, -19.0), 1.2], ["props/Barrel", Vector2(-6.6, 13.0), 1.0], ["village/Prop_Crate", Vector2(-6.4, 14.2), 0.8]]:
		_put(p[0], _on(p[1]), (p[1] as Vector2).x, p[2])
		solids.append(Vector3(p[1].x, p[1].y, 0.4))


## A small cottage from the kit's two-metre wall pieces.
func _house(at: Vector2, turn: float, wall: String, other: String) -> void:
	var h := Node3D.new()
	h.position = _on(at) - Vector3(0, 0.08, 0)
	h.rotation.y = turn
	add_child(h)
	for side in 4:
		var s := Node3D.new()
		s.rotation.y = side * PI * 0.5
		h.add_child(s)
		for k in 2:
			var x: float = -1.0 + 2.0 * k
			var piece := "Straight"
			if side == 0:
				piece = "Door_Round" if k == 0 else "Window_Wide_Round"
			elif side == 1 or (side == 3 and k == 1):
				piece = "Window_Wide_Round"
			var from: String = "UnevenBrick" if piece == "Door_Round" else (wall if side % 2 == 0 else other)
			if piece == "Straight" and from == "Plaster":
				piece = "WoodGrid"
			_put("village/Wall_%s_%s" % [from, piece], Vector3(x, 0, 2), 0.0, 1.0, s)
			if piece == "Door_Round":
				_put("village/DoorFrame_Round_WoodDark", Vector3(x, 0, 2), 0.0, 1.0, s)
				_put("village/Door_1_Round", Vector3(x - 0.51, 0, 2), 0.0, 1.0, s)
			elif piece == "Window_Wide_Round":
				_put("village/Window_Wide_Round1", Vector3(x, 0, 2), 0.0, 1.0, s)
				if side == 0:
					_put("village/WindowShutters_Wide_Round_Open", Vector3(x, 0, 2), 0.0, 1.0, s)
		_put("village/Corner_Exterior_Wood", Vector3(2, 0, 2), 0.0, 1.0, s)
	_put("village/Roof_RoundTiles_4x4", Vector3(0, 3, 0), 0.0, 1.0, h)
	_put("village/Roof_Front_Brick4", Vector3(0, 3, 2), 0.0, 1.0, h)
	_put("village/Roof_Front_Brick4", Vector3(0, 3, -2), PI, 1.0, h)
	_put("village/Prop_Chimney", Vector3(1.2, 3.6, -0.8), 0.0, 0.8, h)
	_put("village/Prop_Vine1", Vector3(1.2, 3.0, 2.12), 0.0, 1.0, h)
	for c: Vector2 in [Vector2(0, 0), Vector2(1.3, 1.3), Vector2(-1.3, 1.3), Vector2(1.3, -1.3), Vector2(-1.3, -1.3)]:
		var q: Vector3 = h.transform * Vector3(c.x, 0, c.y)
		solids.append(Vector3(q.x, q.z, 1.55 if c != Vector2.ZERO else 2.2))


func _wood(shade: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/kit.gdshader")
	m.set_shader_parameter("tint", shade)
	return m


func _block(size: Vector3, at: Vector3, mat: Material, parent: Node3D) -> void:
	var b := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	b.mesh = m
	b.material_override = mat
	b.position = at
	parent.add_child(b)


## The gate, the notched log (2 notches to 3) and the five fields it feeds.
func _works() -> void:
	var dark := _wood(Color("6b4a30"))
	var pale := _wood(Color("b98a55"))
	var top := Node3D.new()
	top.position = _on(GATE + Vector2(0, -2.0))
	add_child(top)
	for x: float in [-0.75, 0.75]:
		_block(Vector3(0.2, 1.6, 0.2), Vector3(x, 0.6, 0), dark, top)
	_block(Vector3(1.9, 0.2, 0.24), Vector3(0, 1.4, 0), dark, top)
	_gate = Node3D.new()
	top.add_child(_gate)
	_block(Vector3(1.34, 0.75, 0.1), Vector3(0, 0.25, 0), pale, _gate)
	_block(Vector3(0.12, 0.9, 0.08), Vector3(0, 0.95, 0), pale, _gate)
	var split := Node3D.new()
	split.position = _on(GATE + Vector2(0, -1.15))
	add_child(split)
	_block(Vector3(2.5, 0.16, 0.34), Vector3(0, 0.12, 0), dark, split)
	for i in 6:
		var x: float = [-1.15, -0.72, -0.2, 0.27, 0.7, 1.15][i]
		_block(Vector3(0.34 if i == 2 else 0.14, 0.34, 0.34), Vector3(x, 0.34, 0), dark, split)
	solids.append(Vector3(0, GATE.y - 1.8, 1.15))
	_show(land.ribbon(Land.smooth(Land.FEED), 0.55, 0.26), _water(1000.0))
	for line: Array in [Land.LEFT, Land.RIGHT]:
		var m := _water(0.0)
		_runs.append(m)
		_show(land.ribbon(Land.smooth(line), 0.42, 0.22), m)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for r: Rect2 in Land.FIELDS:
		var rows: Array[Transform3D] = []
		var small: Array[Transform3D] = []
		for i in 5:
			for j in 7:
				var p: Vector2 = r.position + Vector2(0.45 + i * 0.92, 0.45 + j * 0.95) + Vector2(rng.randf_range(-0.08, 0.08), rng.randf_range(-0.08, 0.08))
				rows.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 0.68)), _on(p)))
		_swarm("nature/Plant_1", rows, true, {"dry": 0.92, "part": 0.8})
		for side: float in [r.position.x - 0.15, r.end.x + 0.15]:
			for k in 6:
				small.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.36, 0.26, 0.36) * rng.randf_range(0.85, 1.15)), _on(Vector2(side, r.position.y + 0.4 + k * 1.15)) - Vector3(0, 0.05, 0)))
		_swarm("nature/Rock_Medium_2", small, true)
	for m: ShaderMaterial in leaves:
		if float(m.get_shader_parameter("dry") if m.get_shader_parameter("dry") != null else 0.0) > 0.5:
			_crops.append(m)


## She kneels, lifts the board, and the water runs to every field.
func _open_gate() -> void:
	_open = true
	_busy = 9.0
	_vel = Vector2.ZERO
	_facing = PI
	_act.hide()
	if her.kit:
		her.act("Fixing_Kneeling")
	else:
		her.pose = "kneel"
	await get_tree().create_timer(1.5).timeout
	sound.one("chop")
	var t := create_tween().set_parallel()
	t.tween_property(_gate, "position:y", 0.55, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.5).timeout
	sound.one("splash")
	sound.place("river", _on(Vector2(0, -20)) , -2.0, 3.0)
	if not sound.recorded:
		sound.use(false)
	her.pose = ""
	her.clip = ""
	_facing = 0.0  # she turns to watch it reach the fields, and the camera comes round with her
	_idle_look = 9.0
	var turn := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	turn.tween_property(self, "_yaw", roundf(_yaw / TAU) * TAU + PI, 2.4)
	turn.tween_property(self, "_pitch", 0.42, 2.4)
	var w := create_tween().set_parallel()
	for m in _runs:
		w.tween_method(func(v: float) -> void: m.set_shader_parameter("filled", v), 0.0, 22.0, 4.0)
	w.tween_method(func(v: float) -> void: _hill.set_shader_parameter("watered", v), 0.0, 1.0, 3.0).set_delay(2.0)
	for m in _crops:
		w.tween_method(func(v: float) -> void: m.set_shader_parameter("dry", v), 0.92, 0.0, 3.5).set_delay(2.6)
	await get_tree().create_timer(4.2).timeout
	sound.one("win")
	rosa.talk = false
	rosa.act("Dance")
	if rosa.kit == false:
		rosa.pose = "cheer"
	_say("Every field is getting water.")
	await get_tree().create_timer(5.0).timeout
	rosa.clip = ""
	rosa.pose = ""


# ---- moving

func _wish() -> Vector2:
	if script_move.is_finite():
		return Vector2(script_move.x, script_move.y)
	var w := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	w += Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	w += _stick
	w = w.limit_length(1.0)
	return w.rotated(-_yaw)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_clock += delta
	_busy = maxf(0.0, _busy - delta)
	var wish: Vector2 = _wish() if _busy == 0.0 else Vector2.ZERO
	var fast: bool = Input.is_key_pressed(KEY_SHIFT) or _stick.length() > 0.97 or script_move.z > 1.5 and script_move.is_finite()
	var slow: bool = Input.is_key_pressed(KEY_CTRL) or script_move.is_finite() and script_move.z < 0.5
	var pace: float = SPRINT if fast else (WALK if slow else lerpf(WALK, JOG, smoothstep(0.3, 0.8, wish.length())))
	var here := _flat(her)
	var want: Vector2 = wish.normalized() * pace if wish.length() > 0.1 else Vector2.ZERO
	# uphill is slower, and she needs a moment to get going and to stop
	var rise: float = (land.at(here + want.normalized() * 0.5) - land.at(here)) * 2.0
	want *= clampf(1.0 - rise * 0.45, 0.35, 1.1)
	_vel = _vel.move_toward(want, delta * (11.0 if want.length() > _vel.length() else 15.0))
	if _vel.length() > 0.2 and want != Vector2.ZERO:
		var old := _facing
		_facing = lerp_angle(_facing, atan2(_vel.x, _vel.y), 1.0 - exp(-delta * 11.0))
		her.lean = lerpf(her.lean, clampf(angle_difference(old, _facing) / maxf(delta, 0.001) * 0.07, -0.4, 0.4), 1.0 - exp(-delta * 8.0))
		_moved = true
	else:
		her.lean = lerpf(her.lean, 0.0, 1.0 - exp(-delta * 8.0))
	var to: Vector2 = here + _vel * delta
	for s in solids:
		var off: Vector2 = to - Vector2(s.x, s.y)
		if off.length() < s.z + 0.28:
			to = Vector2(s.x, s.y) + off.normalized() * (s.z + 0.28)
	to = to.clamp(Vector2(-25, -30), Vector2(25, 33.5))
	if land.at(to) > land.at(here) + 1.4 * maxf(to.distance_to(here), 0.01):
		to = here  # too steep to walk up
	var moved: float = to.distance_to(here) / maxf(delta, 0.001)
	_vel = _vel.limit_length(maxf(moved, 0.6)) if want != Vector2.ZERO else _vel
	var floor_: float = land.at(to)
	var y: float = her.position.y
	if her.grounded:
		y = floor_ if absf(floor_ - y) > 0.4 else lerpf(y, floor_, 1.0 - exp(-delta * 25.0))
	else:
		_up -= 15.0 * delta
		y += _up * delta
		if y <= floor_ and _up < 0.0:
			y = floor_
			her.grounded = true
			sound.step(land.surface(to), 1.0)
	her.position = Vector3(to.x, y, to.y)
	her.rotation.y = lerp_angle(her.rotation.y, _facing, 1.0 - exp(-delta * 18.0))
	her.speed = minf(moved, _vel.length()) if her.grounded else _vel.length()
	her.fall = _up
	var talk_near: bool = here.distance_to(_flat(rosa)) < 7.0
	her.look_at_point = rosa.position + Vector3(0, 1.5, 0) if talk_near else Vector3.INF
	rosa.look_at_point = her.position + Vector3(0, 1.5, 0) if talk_near else Vector3.INF
	_act.visible = not _open and here.distance_to(GATE) < 2.0
	if not sound.recorded:
		sound.water_level(clampf(1.0 - Land.away(here, land.stream) / 14.0, 0.0, 1.0))
	_camera(delta)
	for m in leaves:
		m.set_shader_parameter("eye", _cam.position)
		m.set_shader_parameter("her", her.position + Vector3(0, 1.0, 0))
	_sea.set_shader_parameter("clock", _clock)


func _jump_now() -> void:
	if her.grounded and _busy == 0.0:
		her.grounded = false
		_up = 5.4


## Behind her shoulder. It turns after her slowly, and slides in rather than going through a hill or a wall.
func _camera(delta: float) -> void:
	_idle_look = maxf(0.0, _idle_look - delta)
	if _idle_look == 0.0 and _vel.length() > 1.0:
		var behind: float = _facing - PI
		var side: float = angle_difference(_yaw, behind)
		if absf(side) < 2.3:  # running at the camera should not spin it
			_yaw += side * (1.0 - exp(-delta * 0.9 * minf(1.0, _vel.length() / JOG)))
		_pitch = lerpf(_pitch, 0.17, 1.0 - exp(-delta * 0.6))
	var ahead := Vector3(_vel.x, 0, _vel.y) * 0.13
	var goal: Vector3 = her.position + Vector3(0, EYE, 0) + ahead
	if delta > 5.0:
		_aim = goal
	_aim.x = lerpf(_aim.x, goal.x, 1.0 - exp(-delta * 9.0))
	_aim.z = lerpf(_aim.z, goal.z, 1.0 - exp(-delta * 9.0))
	_aim.y = lerpf(_aim.y, goal.y, 1.0 - exp(-delta * (6.0 if her.grounded else 2.5)))
	var out := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	var room := 4.8
	var d := 0.8
	while d < 4.8:
		var p: Vector3 = _aim + out * d
		var hit: bool = p.y < land.at(Vector2(p.x, p.z)) + 0.3
		for s in solids:
			if s.z > 1.4 and Vector2(p.x - s.x, p.z - s.y).length() < s.z + 0.35:
				hit = true
		if hit:
			room = maxf(0.9, d - 0.25)
			break
		d += 0.15
	_dist = minf(lerpf(_dist, room, 1.0 - exp(-delta * 2.5)), lerpf(_dist, room, 1.0 - exp(-delta * 16.0)) if room < _dist else 99.0)
	_cam.position = _aim + out * _dist
	_cam.position.y = maxf(_cam.position.y, land.at(Vector2(_cam.position.x, _cam.position.z)) + 0.25)
	_cam.look_at(_aim + Vector3(0, 0.12, 0))


func _look_by(d: Vector2) -> void:
	_yaw -= d.x * 0.0045
	_pitch = clampf(_pitch + d.y * 0.0035, -0.25, 1.0)
	_idle_look = 2.0


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match (e as InputEventKey).physical_keycode:
			KEY_SPACE: _jump_now()
			KEY_E, KEY_ENTER:
				if _act.visible:
					_open_gate()
			KEY_T: _switch()
	elif e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask != 0 and _touch_look == -1 and _touch_move == -1:
		_look_by((e as InputEventMouseMotion).relative)
	elif e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and t.position.x < get_viewport().get_visible_rect().size.x * 0.45 and _touch_move == -1:
			_touch_move = t.index
			_touch_from = t.position
		elif t.pressed:
			_touch_look = t.index
		elif t.index == _touch_move:
			_touch_move = -1
			_stick = Vector2.ZERO
		elif t.index == _touch_look:
			_touch_look = -1
	elif e is InputEventScreenDrag:
		var g := e as InputEventScreenDrag
		if g.index == _touch_move:
			_stick = ((g.position - _touch_from) / 90.0).limit_length(1.0)
		elif g.index == _touch_look:
			_look_by(g.relative)


# ---- the few words on screen

func _button(b: Button, words: String, tap: Callable) -> void:
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	for s: String in ["normal", "hover", "pressed"]:
		var f := StyleBoxFlat.new()
		f.bg_color = {"normal": Color(0.07, 0.2, 0.25, 0.82), "hover": Color(0.1, 0.3, 0.36, 0.92), "pressed": Color(0.04, 0.12, 0.15, 0.95)}[s]
		f.set_corner_radius_all(12)
		f.set_content_margin_all(12)
		f.content_margin_left = 20
		f.content_margin_right = 20
		b.add_theme_stylebox_override(s, f)
	b.pressed.connect(tap)


func _screen() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	_button(_swap, "", _switch)
	_button(_act, "Open the gate", _open_gate)
	_button(_jump, "Jump", _jump_now)
	for b: Array in [[_swap, Control.PRESET_CENTER_TOP], [_act, Control.PRESET_CENTER], [_jump, Control.PRESET_BOTTOM_RIGHT], [_hint, Control.PRESET_CENTER_BOTTOM]]:
		root.add_child(b[0])
		(b[0] as Control).set_anchors_and_offsets_preset(b[1], Control.PRESET_MODE_MINSIZE, 20)
		(b[0] as Control).grow_vertical = Control.GROW_DIRECTION_BEGIN if b[0] == _jump or b[0] == _hint else Control.GROW_DIRECTION_END
		(b[0] as Control).grow_horizontal = Control.GROW_DIRECTION_BEGIN if b[0] == _jump else Control.GROW_DIRECTION_BOTH
	_act.offset_top += 130
	_act.offset_bottom += 130
	_act.hide()
	_jump.visible = DisplayServer.is_touchscreen_available()
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_outline_color", Color(0.05, 0.15, 0.2, 0.9))
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label()
	_say("Drag on the left to move, on the right to look." if _jump.visible else "Arrow keys or WASD to move, Shift to run, Space to jump, drag to look.\nFollow the path up to the fields.", 14.0)


func _label() -> void:
	_swap.text = "Movement and sound: %s   (tap or press T to compare)" % ("new" if her.kit else "current game")


func _switch() -> void:
	her.kit = not her.kit
	rosa.kit = her.kit
	her.clip = ""
	rosa.pose = ""
	sound.use(her.kit)
	_label()


func _say(words: String, long := 6.0) -> void:
	_hint.text = words
	_hint.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(long)
	t.tween_property(_hint, "modulate:a", 0.0, 1.0)

extends Node3D
## The terraces: a walk up from the beach to the fields, where the sub-levels in data/sublevels.json are played.

const WALK := 1.4
const JOG := 4.8
const SPRINT := 7.4
const GATE := Vector2(0, -21.2)
const EYE := 1.35
const OVER := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.55, -0.8352), Vector3(0, 0.8352, 0.55)), Vector3(-0.8, 25.0, -3.0))  # above the fields, looking down the works

var land := Land.new()
var sound := Sound.new()
var her: KitPerson
var ines: KitPerson
var rosa: KitPerson
var bram: KitPerson
var world := Node3D.new()           # everything on the island; hidden during a sub-level
var puzzle: SharePuzzle
var fields: Array[Field] = []
var done := 0                       # sub-levels finished here
var solids: Array[Vector3] = []     # x, z, radius
var _solid := ShaderMaterial.new()
var _hill := ShaderMaterial.new()
var _paint := ShaderMaterial.new()
var _env := Environment.new()
var _plugs: Array = []
var _film := false                  # the camera is being moved for her
var _ear := AudioListener3D.new()
var _veil := ColorRect.new()
var _sea := ShaderMaterial.new()
var _cam := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _yaw := 0.0                     # the camera looks up the hill
var _pitch := 0.16
var _dist := 4.6
var _aim := Vector3.ZERO
var _vel := Vector2.ZERO
var _facing := PI
var _up := 0.0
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
	Kit.forget()
	add_child(world)
	_light()
	_ground()
	_trees()
	_village()
	_works()
	add_child(sound)
	for z: Vector2 in [Vector2(13, -29), Vector2(21, -14), Vector2(18, 4), Vector2(19, 16)]:
		sound.place("river", _on(z), -4.0, 3.2)
	sound.place("waves", _on(Vector2(-6, 38)), -3.0, 7.0)
	her = _person("player", Vector2(0, -9.2) if "fields" in OS.get_cmdline_user_args() else Vector2(-1, 30), PI)
	her.stepped.connect(func() -> void: sound.step(land.surface(_flat(her)), clampf(_vel.length() / SPRINT, 0.0, 1.0)))
	ines = _person("terraces", Vector2(-3.0, -10.1), 0.5)
	rosa = _person("orchard", Vector2(2.9, -10.3), -0.5)
	bram = _person("spring", Vector2(-17.1, -10.2), 0.3)
	for p: KitPerson in [ines, rosa, bram]:
		solids.append(Vector3(p.position.x, p.position.z, 0.45))
	add_child(_ear)
	_ear.position = _on(Vector2(9, -26)) + Vector3(0, 2, 0)
	add_child(_cam)
	_cam.fov = 55.0
	_cam.far = 420.0
	_aim = her.position + Vector3(0, EYE, 0)
	_screen()
	_camera(10.0)


func _person(who: String, at: Vector2, turn: float) -> KitPerson:
	var p := KitPerson.dressed(who, _solid)
	world.add_child(p)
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
	var env := _env
	var sky := Sky.new()
	_paint.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = _paint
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


func _ground() -> void:
	_hill.shader = load("res://shaders/hill.gdshader")
	Kit.show(world, land.mesh(), _hill, true)
	_sea.shader = load("res://shaders/ocean.gdshader")
	_sea.set_shader_parameter("ground", land.picture())
	_sea.set_shader_parameter("half_size", Land.HALF)
	_sea.set_shader_parameter("haze", 0.0036)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(840, 840)
	sheet.subdivide_width = 120
	sheet.subdivide_depth = 120
	Kit.show(world, sheet, _sea)
	Kit.show(world, land.ribbon(land.stream, 1.75, 0.5), Kit.water())


# ---- plants and houses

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
		if trunk > 0.0 and Rect2(-22, -26, 43, 22).has_point(p):
			continue  # nothing tall between the high camera and the works
		if not _free(p, gap):
			continue
		if trunk > 0.0 and solids.any(func(s: Vector3) -> bool: return Vector2(s.x, s.y).distance_to(p) < s.z + trunk + 2.2):
			continue
		var size: float = rng.randf_range(sizes.x, sizes.y)
		out.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), _on(p) - Vector3(0, 0.04, 0)))
		if trunk > 0.0:
			solids.append(Vector3(p.x, p.y, trunk * size))
	Kit.swarm(world, path, out, shadow, extra)


func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var all := Rect2(-40, -46, 80, 74)
	# one big old tree beside the path is the thing to walk towards
	Kit.put(world, "nature/TwistedTree_1", _on(Vector2(-6.2, -1.0)) - Vector3(0, 0.1, 0), 2.6, 0.62)
	solids.append(Vector3(-6.2, -1.0, 1.0))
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
		Kit.put(world, "village/Prop_WoodenFence_Extension1", _on(f[0]), f[1] + PI * 0.5)
	Kit.put(world, "village/Prop_Wagon", _on(Vector2(-6.2, 10.4)), 2.2, 0.8)
	solids.append(Vector3(-6.2, 10.4, 1.2))
	for p: Array in [["props/Barrel", Vector2(-9.6, 4.9), 1.0], ["props/Barrel", Vector2(8.7, -0.9), 1.0], ["village/Prop_Crate", Vector2(8.3, 0.4), 0.7], ["props/Bucket_Wooden_1", Vector2(2.6, -18.9), 1.2], ["props/Barrel", Vector2(-6.6, 13.0), 1.0], ["village/Prop_Crate", Vector2(-6.4, 14.2), 0.8]]:
		Kit.put(world, p[0], _on(p[1]), (p[1] as Vector2).x, p[2])
		solids.append(Vector3(p[1].x, p[1].y, 0.4))


## A small cottage from the kit's two-metre wall pieces.
func _house(at: Vector2, turn: float, wall: String, other: String) -> void:
	var h := Node3D.new()
	h.position = _on(at) - Vector3(0, 0.08, 0)
	h.rotation.y = turn
	world.add_child(h)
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
			Kit.put(s, "village/Wall_%s_%s" % [from, piece], Vector3(x, 0, 2), 0.0, 1.0)
			if piece == "Door_Round":
				Kit.put(s, "village/DoorFrame_Round_WoodDark", Vector3(x, 0, 2), 0.0, 1.0)
				Kit.put(s, "village/Door_1_Round", Vector3(x - 0.51, 0, 2), 0.0, 1.0)
			elif piece == "Window_Wide_Round":
				Kit.put(s, "village/Window_Wide_Round1", Vector3(x, 0, 2), 0.0, 1.0)
				if side == 0:
					Kit.put(s, "village/WindowShutters_Wide_Round_Open", Vector3(x, 0, 2), 0.0, 1.0)
		Kit.put(s, "village/Corner_Exterior_Wood", Vector3(2, 0, 2), 0.0, 1.0)
	Kit.put(h, "village/Roof_RoundTiles_4x4", Vector3(0, 3, 0), 0.0, 1.0)
	Kit.put(h, "village/Roof_Front_Brick4", Vector3(0, 3, 2), 0.0, 1.0)
	Kit.put(h, "village/Roof_Front_Brick4", Vector3(0, 3, -2), PI, 1.0)
	Kit.put(h, "village/Prop_Chimney", Vector3(1.2, 3.6, -0.8), 0.0, 0.8)
	Kit.put(h, "village/Prop_Vine1", Vector3(1.2, 3.0, 2.12), 0.0, 1.0)
	for c: Vector2 in [Vector2(0, 0), Vector2(1.3, 1.3), Vector2(-1.3, 1.3), Vector2(1.3, -1.3), Vector2(-1.3, -1.3)]:
		var q: Vector3 = h.transform * Vector3(c.x, 0, c.y)
		solids.append(Vector3(q.x, q.z, 1.55 if c != Vector2.ZERO else 2.2))


## The works at the top of the path: the log that shares the stream, two channels and six fields.
func _works() -> void:
	var dark := Kit.plain(Color("5d3f28"))
	var split := Node3D.new()
	split.position = _on(GATE + Vector2(0, -1.15)) + Vector3(0, 0.05, 0)
	world.add_child(split)
	Kit.block(split, Vector3(3.5, 0.2, 0.4), Vector3(0, 0.12, 0), dark)
	Kit.block(split, Vector3(0.24, 0.8, 1.0), Vector3(0, 0.3, 0), Kit.plain(Color("8d8a86")))
	for side in 2:
		var row: Array[Node3D] = []
		for j in 6:
			row.append(Kit.block(split, Vector3(0.24, 0.34, 0.38), Vector3((0.26 + j * 0.265) * (-1.0 if side == 0 else 1.0), 0.37, 0), Kit.plain(Color("8a5f3a"))))
		_plugs.append(row)
	solids.append(Vector3(-0.9, GATE.y - 1.3, 0.8))
	solids.append(Vector3(0.9, GATE.y - 1.3, 0.8))
	Kit.show(world, land.ribbon(Land.smooth(Land.FEED), 0.55, 0.26), Kit.water())
	for line: Array in [Land.LEFT, Land.RIGHT]:
		Kit.show(world, land.ribbon(Land.smooth(line), 0.42, 0.22), Kit.water())
	for i in Land.FIELDS.size():
		var f := Field.make(Land.FIELDS[i].size, 50 + i)
		world.add_child(f)
		f.position = _on(Land.FIELDS[i].get_center())
		fields.append(f)
	island(0, false)


## The island as it stands after so many sub-levels: the log, the fields and who is happy.
func island(finished: int, moving: bool) -> void:
	done = finished
	var log_: Array = [[3, 3], [2, 3], [4, 6], [4, 6], [6, 6]][mini(finished, 4)]
	for side in 2:
		for j in 6:
			_plugs[side][j].visible = j >= int(log_[side])
	for i in fields.size():
		var owner_: int = [0, 1, 1, 2, 2, 2][i]
		var share: float = 1.0
		var lush: float = 1.0
		if owner_ == 0 and finished < 4:
			share = 0.3
			lush = 0.15
		elif finished == 0:
			share = 1.25 if owner_ == 1 else 0.83
			lush = Field.health(share)
		if moving:
			fields[i].grow_to(share, lush, 1.6, 0.5 + 0.18 * i)
		else:
			fields[i].set_now(share, lush)


# ---- into a sub-level and back

func _wash(to: float, long: float) -> void:
	var t := create_tween()
	t.tween_property(_veil, "modulate:a", to, long)
	await t.finished


## The camera leaves her shoulder, rises over the fields, and comes down into the close-up of the same place.
func enter() -> void:
	if _film or puzzle != null:
		return
	_film = true
	_vel = Vector2.ZERO
	_act.hide()
	_swap.hide()
	_hint.modulate.a = 0.0
	_fly(_cam.global_transform, OVER, 1.3)
	await get_tree().create_timer(1.0).timeout
	await _wash(1.0, 0.3)
	world.hide()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	_ear.make_current()  # the stream still sounds close by
	for m in Kit.leaves:
		m.set_shader_parameter("eye", Vector3(0, 900, 0))
		m.set_shader_parameter("her", Vector3(0, 900, 0))
	puzzle = SharePuzzle.new()
	puzzle.sound = sound
	puzzle.solid = _solid
	puzzle.set_dusk = _dusk
	puzzle.left.connect(_come_back)
	add_child(puzzle)
	puzzle.start("terraces", done if done < SharePuzzle.read("terraces").size() else 0)
	puzzle.done = done
	puzzle._label_chips()
	_dusk(0.0)
	puzzle.glide_in()
	_wash(0.0, 0.5)


func _come_back(finished: int) -> void:
	await _wash(1.0, 0.3)
	puzzle.queue_free()
	puzzle = null
	_dusk(0.0)
	_ear.clear_current()
	world.show()
	world.process_mode = Node.PROCESS_MODE_INHERIT
	_cam.current = true
	_cam.global_transform = OVER
	var better: bool = finished > done
	_wash(0.0, 0.5)
	if better:
		island(finished, true)
		sound.one("splash")
		_say("Every field on the terraces is green." if finished >= 4 else ("The fields are green again. Bram's is still dry." if finished == 3 else "The fields are green again."), 7.0)
		for p: KitPerson in ([ines, rosa, bram] if finished >= 4 else [ines, rosa]):
			p.act("Dance")
		await get_tree().create_timer(3.4).timeout
	her.clip = ""
	_facing = PI  # facing the fields she has just mended
	_yaw = 0.0
	_pitch = 0.3
	_dist = 4.6
	_aim = her.position + Vector3(0, EYE, 0)
	var home := Transform3D(Basis(), _aim + Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * 4.6)
	_fly(OVER, home.looking_at(_aim + Vector3(0, 0.12, 0)), 1.5)
	await get_tree().create_timer(1.5).timeout
	for p: KitPerson in [ines, rosa, bram]:
		p.clip = ""
	_film = false
	_idle_look = 2.0
	_swap.show()


func _fly(from: Transform3D, to: Transform3D, long: float) -> void:
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(func(v: float) -> void: _cam.global_transform = from.interpolate_with(to, v), 0.0, 1.0, long)


func _dusk(k: float) -> void:
	_sun.light_energy = lerpf(0.62, 0.1, k)
	_env.ambient_light_energy = lerpf(0.62, 0.42, k)
	_env.fog_light_color = Color(0.97, 0.89, 0.72).lerp(Color(0.2, 0.2, 0.42), k).linear_to_srgb()
	_paint.set_shader_parameter("dusk", k)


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
	_env.fog_density = lerpf(_env.fog_density, 0.0008 if _film else 0.0036, 1.0 - exp(-delta * 4.0))  # clear air for the high camera
	_sea.set_shader_parameter("clock", _clock)
	if puzzle != null:
		return
	var wish: Vector2 = _wish() if not _film else Vector2.ZERO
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
	her.look_at_point = Vector3.INF
	for p: KitPerson in [ines, rosa, bram]:
		var near: bool = here.distance_to(_flat(p)) < 7.0
		p.look_at_point = her.position + Vector3(0, 1.5, 0) if near else Vector3.INF
		p.talk = near and not _film and done < 4 and p != bram
		if near and here.distance_to(_flat(p)) < 4.5:
			her.look_at_point = p.position + Vector3(0, 1.5, 0)
	_act.visible = not _film and here.y < -8.4 and absf(here.x) < 4.5 and here.y > -22.5
	_act.text = "Share the water" if done == 0 else ("Next problem" if done < 4 else "Play these again")
	if not sound.recorded:
		sound.water_level(clampf(1.0 - Land.away(here, land.stream) / 14.0, 0.0, 1.0))
	if not _film:
		_camera(delta)
	for m in Kit.leaves:
		m.set_shader_parameter("eye", _cam.position)
		m.set_shader_parameter("her", her.position + Vector3(0, 1.0, 0))


func _jump_now() -> void:
	if her.grounded and not _film:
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
	if _film:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match (e as InputEventKey).physical_keycode:
			KEY_SPACE: _jump_now()
			KEY_E, KEY_ENTER:
				if _act.visible:
					enter()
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
	b.add_theme_font_size_override("font_size", 28 if b == _act else 20)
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
	_button(_act, "Share the water", enter)
	_button(_jump, "Jump", _jump_now)
	for b: Array in [[_swap, Control.PRESET_CENTER_TOP], [_act, Control.PRESET_CENTER], [_jump, Control.PRESET_BOTTOM_RIGHT], [_hint, Control.PRESET_CENTER_BOTTOM]]:
		root.add_child(b[0])
		(b[0] as Control).set_anchors_and_offsets_preset(b[1], Control.PRESET_MODE_MINSIZE, 20)
		(b[0] as Control).grow_vertical = Control.GROW_DIRECTION_BEGIN if b[0] == _jump or b[0] == _hint else Control.GROW_DIRECTION_END
		(b[0] as Control).grow_horizontal = Control.GROW_DIRECTION_BEGIN if b[0] == _jump else Control.GROW_DIRECTION_BOTH
	_act.offset_top += 130
	_act.offset_bottom += 130
	_act.hide()
	_veil.color = Color("d8efe9")
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.modulate.a = 0.0
	var top := CanvasLayer.new()
	top.layer = 5
	add_child(top)
	top.add_child(_veil)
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
	her.clip = ""
	for p: KitPerson in [ines, rosa, bram]:
		p.kit = her.kit
	sound.use(her.kit)
	_label()


func _say(words: String, long := 6.0) -> void:
	_hint.text = words
	_hint.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(long)
	t.tween_property(_hint, "modulate:a", 0.0, 1.0)

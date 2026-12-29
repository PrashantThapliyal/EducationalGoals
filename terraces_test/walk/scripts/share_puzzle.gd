class_name SharePuzzle
extends Node3D
## The close-up of the terraces where one stream is shared by cutting notches in a log.
## Everything is laid out from an entry in data/sublevels.json, so a new sub-level needs no new scene.

signal left(done: int)

const NOTCH := 0.86
const PIER := 0.55
const FIELD := Vector2(2.9, 4.2)
const GAP := 1.7
const LOG_Z := -1.75
const FACES := {"Ines": ["terraces", "8ee06a"], "Rosa": ["orchard", "ff9ec2"], "Bram": ["spring", "7fe0ea"]}

var levels: Array = []
var now := 0
var done := 0
var tries: Array[int] = []
var cut: Array = []             # for each side, which notches are open
var busy := true
var sound: Sound
var her: KitPerson
var solid: ShaderMaterial
var set_dusk := Callable()      # darkens the shared sun and sky

var _l: Dictionary
var _log := 0                   # notches on each side of the log now shown
var _strands_n := 0
var _stage: Node3D
var _cam := Camera3D.new()
var _plugs: Array = []
var _marks: Array = []
var _strand: Array[ShaderMaterial] = []
var _waters: Array[ShaderMaterial] = []
var _jets: Array = []
var _over: Array[MeshInstance3D] = []
var _puddles: Array[MeshInstance3D] = []
var _runs: Array = []
var _fields: Array = []         # [side, Field]
var _people: Dictionary = {}
var _width := 0.0
var _span := 0.0
var _pick := Vector2i(-1, -1)
var _keys := false
var _turn := 0                  # goes up when the scene changes, so an old wait knows to stop
var _step := Callable()
var _shot := Vector3.ZERO
var _look := Vector3.ZERO

var _ui := CanvasLayer.new()
var _words := RichTextLabel.new()
var _go := Button.new()
var _need := RichTextLabel.new()
var _need_box := PanelContainer.new()
var _win := RichTextLabel.new()
var _win_box := PanelContainer.new()
var _chips := HBoxContainer.new()
var _bottom := HBoxContainer.new()
var _say_box := PanelContainer.new()


static func read(place: String) -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string("res://data/sublevels.json")) as Dictionary)[place]


func start(place: String, finished: int) -> void:
	levels = read(place)
	done = finished
	tries.resize(levels.size())
	tries.fill(0)
	add_child(_cam)
	_cam.fov = 38.0
	_cam.far = 300.0
	_cam.current = true
	_screen()
	get_viewport().size_changed.connect(_fit)
	open(mini(done, levels.size() - 1))


# ---- the rules

func opened() -> Array:
	return cut.map(func(s: Array) -> int: return s.count(true))


static func total(a: Array) -> int:
	return a.reduce(func(x: int, y: int) -> int: return x + y, 0)


## What each side's fields get, where 1 is an equal part of all the water.
static func shares(open_: Array, sides: Array) -> Array:
	var all: int = total(open_)
	var fields: int = total(sides.map(func(s: Array) -> int: return int(s[1])))
	var out: Array = []
	for i in sides.size():
		out.append(float(open_[i]) / all * fields / float(sides[i][1]) if all > 0 else 0.0)
	return out


static func fair(open_: Array, sides: Array) -> bool:
	return total(open_) > 0 and shares(open_, sides).all(func(s: float) -> bool: return absf(s - 1.0) < 0.01)


# ---- building the scene

func open(i: int) -> void:
	now = i
	_turn += 1
	busy = true
	_l = levels[i]
	_win_box.hide()
	_label_chips()
	var before: Dictionary = _l.get("before", {})
	_build(int(before.get("log", _l["log"])), before.get("open", _l.get("start", [])))
	if not before.is_empty():
		_water(true)
	var got: Array = shares(opened(), _l["sides"]) if not before.is_empty() else []
	var crops: Array = _l.get("crops", [])
	for f: Array in _fields:
		var s: float = got[f[0]] if not got.is_empty() else 1.0
		var c: float = crops[f[0]] if not crops.is_empty() else Field.health(s)
		(f[1] as Field).set_now(s if crops.is_empty() or c > 0.5 else 0.3, c)
	_need_show()
	_say(_l["intro"], "Next", _ready_to_cut)


func _ready_to_cut() -> void:
	if _l.has("before"):
		var was: Array = _fields.map(func(f: Array) -> Vector2: return Vector2((f[1] as Field).share, (f[1] as Field).lush))
		_build(int(_l["log"]), _l.get("start", []))
		for k in _fields.size():
			(_fields[k][1] as Field).set_now(was[k].x, was[k].y)
		sound.one("chop")
	_let_cut([["", _l["ask"]]])


func _let_cut(lines: Array) -> void:
	busy = false
	_water(false)
	_need_show()
	_say(lines, "Open the gate", _gate)


func _side_x(i: int) -> float:
	return -_width * 0.5 + i * (_log * NOTCH + PIER)


func _build(log_: int, start_open: Array) -> void:
	if _stage:
		_stage.queue_free()
	for c: Array in [_plugs, _marks, _strand, _waters, _jets, _over, _puddles, _runs, _fields]:
		c.clear()
	_people.clear()
	_pick = Vector2i(-1, -1)
	_stage = Node3D.new()
	add_child(_stage)
	_log = log_
	_strands_n = int(_l["stream"])
	var sides: Array = _l["sides"]
	var n: int = sides.size()
	cut = []
	for i in n:
		var row: Array = []
		for j in _log:
			row.append(j < int(start_open[i]) if i < start_open.size() else false)
		cut.append(row)
	_width = n * _log * NOTCH + (n - 1) * PIER
	_span = total(sides.map(func(s: Array) -> int: return int(s[1]))) * (FIELD.x + 0.45) + (n - 1) * GAP
	_land()
	var stone := Kit.plain(Color("8d8a86"))
	var dark := Kit.plain(Color("5d3f28"))
	var bed := Kit.plain(Color("8a6846"))
	# the stream and its strands
	for s: float in [-1.0, 1.0]:
		for k in 8:
			Kit.put(_stage, "nature/Rock_Medium_%d" % (1 + k % 3), Vector3(s * (_width * 0.5 + 0.75), 0.75, -2.6 - k * 1.6), k * 1.7, 0.52)
	Kit.show(_stage, Kit.ribbon(PackedVector3Array([Vector3(0, 1.12, -26), Vector3(0, 1.12, LOG_Z - 0.2)]), _width * 0.5 + 0.35), _wet(1000.0))
	var lane := PlaneMesh.new()
	lane.size = Vector2(_width / _strands_n * 0.34, 13.0)
	for i in _strands_n:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/strand.gdshader")
		_strand.append(m)
		_waters.append(m)
		Kit.show(_stage, lane, m).position = Vector3(-_width * 0.5 + _width * (i + 0.5) / _strands_n, 1.2, LOG_Z - 6.8)
	var x: float = -_span * 0.5
	for i in n:
		_side(i, x, stone, dark, bed)
		x += int(sides[i][1]) * (FIELD.x + 0.45) + GAP
	for s: float in [-1.0, 1.0]:
		var disc := PlaneMesh.new()
		disc.size = Vector2(6.0, 5.0)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/standing.gdshader")
		m.set_shader_parameter("round_", 1.0)
		_waters.append(m)
		var p := Kit.show(_stage, disc, m)
		p.position = Vector3(s * (_width * 0.5 + 2.6), 0.95, 0.0)
		p.rotation.x = 0.12
		p.scale = Vector3.ONE * 0.01
		p.hide()
		_puddles.append(p)
	her = _person("player", Vector3(-_width * 0.5 - 2.3, 0.0, LOG_Z + 0.3), 1.0)
	_show_cut()
	_fit()


func _wet(filled: float) -> ShaderMaterial:
	var m := Kit.water(filled)
	_waters.append(m)
	return m


func _person(who: String, at: Vector3, turn: float) -> KitPerson:
	var p := KitPerson.dressed(who, solid)
	_stage.add_child(p)
	p.position = Vector3(at.x, _height(at.x, at.z), at.z)
	p.rotation.y = turn
	p.kit = sound.recorded
	return p


## One farmer's part: a length of log, its channel, their fields, and them.
func _side(i: int, x: float, stone: Material, dark: Material, bed: Material) -> void:
	var who: String = _l["sides"][i][0]
	var count := int(_l["sides"][i][1])
	var left_: float = _side_x(i)
	var long: float = _log * NOTCH
	var mid: float = left_ + long * 0.5
	if i > 0:
		Kit.block(_stage, Vector3(PIER, 1.5, 2.6), Vector3(left_ - PIER * 0.5, 1.1, LOG_Z + 0.6), stone)
	Kit.block(_stage, Vector3(long, 0.5, 0.75), Vector3(mid, 0.86, LOG_Z), dark)
	var plugs: Array = []
	var marks: Array = []
	var jets: Array = []
	for j in _log:
		var at: float = left_ + (j + 0.5) * NOTCH
		plugs.append(Kit.block(_stage, Vector3(NOTCH * 0.93, 0.62, 0.72), Vector3(at, 1.4, LOG_Z), Kit.plain(Color("8a5f3a"))))
		marks.append(Kit.block(_stage, Vector3(NOTCH * 0.86, 0.05, 0.78), Vector3(at, 1.12, LOG_Z), Kit.plain(Color("e8c993"))))
		var fall := PackedVector3Array([Vector3(at, 1.2, LOG_Z - 0.4), Vector3(at, 1.2, LOG_Z + 0.42), Vector3(at, 0.95, LOG_Z + 0.75), Vector3(at, 0.8, LOG_Z + 1.4), Vector3(at, 0.72, LOG_Z + 2.5)])
		jets.append(Kit.show(_stage, Kit.ribbon(fall, NOTCH * 0.4), _wet(1000.0)))
	_plugs.append(plugs)
	_marks.append(marks)
	_jets.append(jets)
	var spill := PackedVector3Array([Vector3(mid, 1.78, LOG_Z - 0.5), Vector3(mid, 1.78, LOG_Z + 0.4), Vector3(mid, 1.2, LOG_Z + 0.7), Vector3(mid, 0.8, LOG_Z + 1.3)])
	_over.append(Kit.show(_stage, Kit.ribbon(spill, long * 0.5), _wet(1000.0)))
	# down the slope to the head of the fields, then along them
	var wide: float = count * (FIELD.x + 0.45)
	var gx: float = x + wide * 0.5
	var run := PackedVector3Array()
	for k in 13:
		var t: float = k / 12.0
		var z: float = lerpf(LOG_Z + 2.2, 3.35, t)
		var px: float = lerpf(mid, gx, smoothstep(0.0, 1.0, t))
		run.append(Vector3(px, _height(px, z) + 0.12, z))
	var head := PackedVector3Array([Vector3(x + 0.2, 0.13, 3.4), Vector3(x + wide - 0.2, 0.13, 3.4)])
	Kit.show(_stage, Kit.ribbon(PackedVector3Array([Vector3(mid, 0.7, LOG_Z + 0.3), Vector3(mid, 0.66, LOG_Z + 2.6)]), long * 0.5), bed)
	Kit.show(_stage, Kit.ribbon(_lower(run, 0.05), 1.0), bed)
	Kit.show(_stage, Kit.ribbon(_lower(head, 0.05), 0.5), bed)
	var m := _wet(0.0)
	var m2 := _wet(0.0)
	_runs.append([Kit.show(_stage, Kit.ribbon(run, 0.8), m), Kit.show(_stage, Kit.ribbon(head, 0.36), m2), run, m, m2, head[0].distance_to(head[1])])
	for c in count:
		var f := Field.make(FIELD, i * 10 + c + 1)
		_stage.add_child(f)
		f.position = Vector3(x + (c + 0.5) * (FIELD.x + 0.45), 0, 6.3)
		_fields.append([i, f])
	_people[who] = _person(FACES[who][0], Vector3(gx + (0.0 if count % 2 == 0 else (FIELD.x + 0.45) * 0.5), 0, 9.3), 0.0)


func _lower(line: PackedVector3Array, by: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in line:
		out.append(p - Vector3(0, by, 0))
	return out


func _height(x: float, z: float) -> float:
	var y: float = lerpf(0.95, 0.0, smoothstep(-0.6, 3.0, z))
	y += pow(maxf(0.0, -z - 15.0), 1.3) * 0.16
	y += pow(maxf(0.0, absf(x) - maxf(_span, _width) * 0.5 - 3.5), 1.25) * 0.13
	return y - 0.25 * smoothstep(10.5, 16.0, z)


func _land() -> void:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 81
	var nz := 61
	for j in nz:
		for i in nx:
			var x: float = (i - 40) * 1.0
			var z: float = -38.0 + j * 1.0
			var y: float = _height(x, z)
			if absf(x) < _width * 0.5 - 0.1 and z < 1.0:
				y -= 0.6
			t.set_color(Color(smoothstep(12.5, 11.0, z) * smoothstep(7.9, 9.0, z), 0, 0))
			t.set_normal(Vector3(_height(x - 0.5, z) - _height(x + 0.5, z), 1.0, _height(x, z - 0.5) - _height(x, z + 0.5)).normalized())
			t.add_vertex(Vector3(x, y, z))
	for j in nz - 1:
		for i in nx - 1:
			var k: int = j * nx + i
			for q in [k, k + 1, k + nx, k + 1, k + nx + 1, k + nx]:
				t.add_index(q)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hill.gdshader")
	m.set_shader_parameter("lift", 6.0)  # well above the beach, so it is painted as grass
	Kit.show(_stage, t.commit(), m, true)
	# the same trees, bushes and grass as on the island, kept clear of the works
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + now
	var out: float = maxf(_span, _width) * 0.5
	for g: Array in [["Grass_Common_Short", 420, 0.4, 0.62, false], ["Grass_Common_Tall", 120, 0.35, 0.55, false], ["Flower_3_Group", 26, 0.32, 0.45, false], ["Flower_4_Group", 26, 0.3, 0.42, false], ["Bush_Common_Flowers", 14, 0.6, 1.0, true], ["Rock_Medium_1", 6, 0.5, 0.9, true], ["CommonTree_1", 9, 0.8, 1.1, true], ["CommonTree_5", 9, 0.8, 1.1, true], ["Pine_3", 7, 0.9, 1.2, true]]:
		var big: bool = (g[0] as String).contains("Tree") or (g[0] as String).contains("Pine")
		var spots: Array[Transform3D] = []
		for tries_ in 4000:
			if spots.size() >= int(g[1]):
				break
			var x: float = rng.randf_range(-34, 34)
			var z: float = rng.randf_range(-30, 13)
			var clear_: float = 2.4 if big else (1.4 if g[4] else 0.6)
			if absf(x) < _width * 0.5 + 0.8 + clear_ and z < 1.0:
				continue
			if absf(x) < out + clear_ + (2.0 if big else 0.0) and z > -1.0 - clear_:
				continue
			if big and (z > -7.0 and absf(x) < out + 7.0 or z > 3.0):
				continue
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(g[2], g[3])), Vector3(x, _height(x, z) - 0.05, z)))
		Kit.swarm(_stage, "nature/" + g[0], spots, g[4], {"part": 0.0})


# ---- the camera

## Moves straight back until the log, the fields and the farmers all fit above the words.
func _fit() -> void:
	if _stage == null:
		return
	var size: Vector2 = get_viewport().get_visible_rect().size
	var half: float = maxf(_span, _width + 5.0) * 0.5
	var must := [Vector3(-_width * 0.5 - 0.4, 1.2, -5.6), Vector3(_width * 0.5 + 0.4, 1.2, -5.6), Vector3(-half, 0, 9.4), Vector3(half, 0, 9.4), Vector3(-half, 0, 4), Vector3(half, 0, 4)]
	var keep: Transform3D = _cam.global_transform
	var d := 9.0
	var aim := 2.6
	while d < 60.0:
		_shot = Vector3(0, d * 0.62, d * 0.78 + 1.0)
		_look = Vector3(0, 0, aim)
		_cam.position = _shot
		_cam.look_at(_look)
		if must.all(func(p: Vector3) -> bool:
				var s: Vector2 = _cam.unproject_position(p)
				return s.x > 24 and s.x < size.x - 24 and s.y > 74 and s.y < size.y - 138):
			break
		# keep the picture centred in the space the words leave free
		var top: float = _cam.unproject_position(must[0]).y - 74.0
		var foot: float = size.y - 138.0 - _cam.unproject_position(must[2]).y
		aim = clampf(aim + (0.12 if top > foot else -0.12), -2.0, 8.0)
		d += 0.25
	_cam.global_transform = keep
	if now > 0 or _arrived:
		_cam.position = _shot
		_cam.look_at(_look)

var _arrived := false


## Comes down from above, the way the island camera was already moving.
func glide_in() -> void:
	_cam.position = _shot + Vector3(0, 9, 7)
	_cam.look_at(_look)
	var from: Vector3 = _cam.position
	var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(func(v: float) -> void:
		_cam.position = from.lerp(_shot, v)
		_cam.look_at(_look), 0.0, 1.0, 1.7)
	t.tween_callback(func() -> void: _arrived = true)


func camera() -> Camera3D:
	return _cam


# ---- cutting the log

func _show_cut() -> void:
	for i in cut.size():
		for j in _log:
			(_plugs[i][j] as Node3D).visible = not cut[i][j]
			(_plugs[i][j] as Node3D).position.y = 1.4


func toggle(i: int, j: int) -> void:
	if busy:
		return
	cut[i][j] = not cut[i][j]
	_show_cut()
	if not cut[i][j]:
		var p: Node3D = _plugs[i][j]
		p.position.y = 1.9
		create_tween().tween_property(p, "position:y", 1.4, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sound.one("chop")
	_need_show()


func _spot(at: Vector2) -> Vector2i:
	var from: Vector3 = _cam.project_ray_origin(at)
	var way: Vector3 = _cam.project_ray_normal(at)
	var p: Vector3 = from + way * ((1.4 - from.y) / way.y)
	if absf(p.z - LOG_Z) > 1.3:
		return Vector2i(-1, -1)
	for i in cut.size():
		var j := floori((p.x - _side_x(i)) / NOTCH)
		if j >= 0 and j < _log:
			return Vector2i(i, j)
	return Vector2i(-1, -1)


func _unhandled_input(e: InputEvent) -> void:
	if not visible or busy and not e is InputEventKey:
		return
	if e is InputEventMouseMotion:
		_keys = false
		_pick = _spot((e as InputEventMouseMotion).position)
	elif e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var s := _spot((e as InputEventMouseButton).position)
		if s.x >= 0:
			toggle(s.x, s.y)
	elif e is InputEventKey and e.pressed and not (e as InputEventKey).echo:
		match (e as InputEventKey).physical_keycode:
			KEY_ENTER, KEY_KP_ENTER: _press()
			KEY_ESCAPE: _leave()
			KEY_LEFT, KEY_A: _move_pick(-1)
			KEY_RIGHT, KEY_D: _move_pick(1)
			KEY_SPACE, KEY_E:
				if _pick.x >= 0 and not busy:
					toggle(_pick.x, _pick.y)


func _move_pick(by: int) -> void:
	var k: int = 0 if _pick.x < 0 else posmod(_pick.x * _log + _pick.y + by, cut.size() * _log)
	_pick = Vector2i(k / _log, k % _log)
	_keys = true


func _process(_delta: float) -> void:
	if _stage == null:
		return
	for i in _plugs.size():
		for j in _log:
			var lit: bool = _pick == Vector2i(i, j) and not busy
			(_plugs[i][j].material_override as ShaderMaterial).set_shader_parameter("tint", Color("c98d55") if lit else Color("8a5f3a"))
			(_marks[i][j].material_override as ShaderMaterial).set_shader_parameter("tint", Color("fff0c4") if lit else Color("e8c993"))


# ---- the gate and the next morning

func _water(on: bool) -> bool:
	var o: Array = opened()
	var all: int = total(o)
	var spills: bool = on and all < _strands_n
	for i in cut.size():
		for j in _log:
			(_jets[i][j] as Node3D).visible = on and cut[i][j]
		(_over[i] as Node3D).visible = spills
		var r: Array = _runs[i]
		var part: float = float(o[i]) / all if all > 0 else 0.0
		(r[0] as MeshInstance3D).mesh = Kit.ribbon(r[2], 0.25 + 0.6 * clampf(part * 1.5, 0.0, 1.0))
		(r[0] as Node3D).visible = on and part > 0.0
		(r[1] as Node3D).visible = on and part > 0.0
		if on:
			var t := create_tween()
			t.tween_method(func(v: float) -> void: (r[3] as ShaderMaterial).set_shader_parameter("filled", v), 0.0, 9.0, 0.7)
			t.tween_method(func(v: float) -> void: (r[4] as ShaderMaterial).set_shader_parameter("filled", v), 0.0, float(r[5]) + 1.0, 0.5)
	for p in _puddles:
		if spills:
			p.show()
			create_tween().tween_property(p, "scale", Vector3.ONE, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		elif p.visible:
			create_tween().tween_property(p, "scale", Vector3.ONE * 0.01, 0.6)
	return spills


func _gate() -> void:
	var o: Array = opened()
	if total(o) == 0:
		_say([["", "The log is closed. Tap it to cut a notch."]], "Open the gate", _gate)
		return
	busy = true
	tries[now] += 1
	_turn += 1
	var mine: int = _turn
	_need_show()
	_act(her, "Interact", "kneel")
	var spills: bool = _water(true)
	sound.one("splash")
	var got: Array = shares(o, _l["sides"])
	var ok: bool = fair(o, _l["sides"])
	_say([["", "The water runs all day and all night…"]], "", Callable())
	await get_tree().create_timer(1.3).timeout
	if mine != _turn: return
	var night := create_tween().set_trans(Tween.TRANS_SINE)
	night.tween_method(_dark, 0.0, 1.0, 0.9)
	night.tween_interval(0.5)
	night.tween_method(_dark, 1.0, 0.0, 1.1)
	await get_tree().create_timer(1.0).timeout
	if mine != _turn: return
	var best := float(_l.get("harvest", 1.0))
	for f: Array in _fields:
		(f[1] as Field).grow_to(got[f[0]], Field.health(got[f[0]]) * best, 1.3)
	await get_tree().create_timer(1.9).timeout
	if mine != _turn: return
	her.pose = ""
	if ok and not spills:
		_solved()
	else:
		_say(verdict(o, _strands_n, _l["sides"]), "Change the log", func() -> void: _let_cut([["", "Tap a notch to close it, or tap the wood to cut one."]]))


## What the farmers say when it did not work: what went wrong, and what was already right.
static func verdict(o: Array, stream: int, sides: Array) -> Array:
	var all: int = total(o)
	var lost: int = stream - all
	var out: Array = []
	if lost > 0 and fair(o, sides):
		var names: String = " and ".join(o.map(func(v: int) -> String: return str(v))) if o.size() == 2 else ", ".join(o.map(func(v: int) -> String: return str(v)))
		return [["", "%s is a fair share! But %d strands arrive and only %d fit through, so %d spill onto the path. Keep it fair with at least %d notches." % [names, stream, all, lost, stream]]]
	if lost > 0:
		out.append(["", "%d strands arrive and only %d fit through, so %d %s onto the path." % [stream, all, lost, "spills" if lost == 1 else "spill"]])
	var got: Array = shares(o, sides)
	var hi: int = got.find(got.max())
	var lo: int = got.find(got.min())
	out.append([sides[hi][0], "%s standing in water." % ("My field is" if int(sides[hi][1]) == 1 else "My fields are")])
	out.append([sides[lo][0], "Not a drop came to me." if float(got[lo]) == 0.0 else ("Mine is cracked and dry." if int(sides[lo][1]) == 1 else "Mine are cracked and dry.")])
	return out


func _solved() -> void:
	done = maxi(done, now + 1)
	_label_chips()
	_win.text = "[center][font_size=42][b]%s[/b][/font_size]\n%s[/center]" % [_l["ratio"], _l["note"]]
	_win_box.show()
	sound.one("win")
	for who: String in _people:
		_act(_people[who], "Dance", "cheer")
	var last: bool = now == levels.size() - 1
	_say([_l["thanks"]], "Back to the island" if last else "Next", _leave if last else func() -> void: open(now + 1))


func _act(p: KitPerson, clip: String, pose: String) -> void:
	if p.kit:
		p.act(clip)
	else:
		p.pose = pose


func _dark(k: float) -> void:
	if set_dusk.is_valid():
		set_dusk.call(k)
	for m in _waters:
		m.set_shader_parameter("dusk", k)


func _leave() -> void:
	_turn += 1
	busy = true
	_dark(0.0)
	_ui.hide()
	left.emit(done)


# ---- the words

func _panel(shade: Color, edge := Color.TRANSPARENT) -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.bg_color = shade
	f.set_corner_radius_all(16)
	f.set_content_margin_all(14)
	f.content_margin_left = 22
	f.content_margin_right = 22
	if edge.a > 0.0:
		f.border_color = edge
		f.set_border_width_all(4)
	return f


func _button(b: Button, words: String, tap: Callable, size := 26) -> void:
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", _panel(Color("1b6f86")))
	b.add_theme_stylebox_override("hover", _panel(Color("258aa5")))
	b.add_theme_stylebox_override("pressed", _panel(Color("124e5f")))
	b.add_theme_stylebox_override("disabled", _panel(Color(0.1, 0.2, 0.25, 0.7)))
	b.pressed.connect(tap)


func _text(r: RichTextLabel, size: int) -> void:
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	var strong := FontVariation.new()
	strong.variation_embolden = 0.7
	r.add_theme_font_override("bold_font", strong)


func _screen() -> void:
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	_text(_words, 25)
	_text(_need, 23)
	_text(_win, 23)
	_say_box.add_theme_stylebox_override("panel", _panel(Color(0.05, 0.15, 0.19, 0.93)))
	_say_box.custom_minimum_size = Vector2(820, 96)
	_say_box.add_child(_words)
	_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_button(_go, "Next", _press)
	_go.custom_minimum_size = Vector2(230, 96)
	_bottom.add_theme_constant_override("separation", 14)
	_bottom.add_child(_say_box)
	_bottom.add_child(_go)
	_need.custom_minimum_size.x = 540
	_need_box.add_child(_need)
	_win.custom_minimum_size.x = 470
	_win_box.add_theme_stylebox_override("panel", _panel(Color(0.05, 0.15, 0.19, 0.95), Color("e9b04a")))
	_win_box.add_child(_win)
	_chips.add_theme_constant_override("separation", 8)
	var back := Button.new()
	_button(back, "Back to the island", _leave, 20)
	for c: Array in [[_bottom, Control.PRESET_CENTER_BOTTOM], [_need_box, Control.PRESET_TOP_RIGHT], [_win_box, Control.PRESET_TOP_RIGHT], [_chips, Control.PRESET_TOP_LEFT]]:
		var box: Control = c[0]
		root.add_child(box)
		box.set_anchors_and_offsets_preset(c[1], Control.PRESET_MODE_MINSIZE, 18)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_need_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_win_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_chips.add_child(back)
	for i in levels.size():
		var b := Button.new()
		_button(b, str(i + 1), func() -> void: open(i), 20)
		b.custom_minimum_size = Vector2(58, 58)
		b.tooltip_text = levels[i]["title"]
		_chips.add_child(b)


## Finished sub-levels and the next one can be opened again at any time.
func _label_chips() -> void:
	for i in levels.size():
		var b: Button = _chips.get_child(i + 1)
		b.disabled = i > done or i == now
		b.text = str(i + 1)
		b.add_theme_stylebox_override("disabled", _panel(Color("e9b04a") if i == now else Color(0.1, 0.2, 0.25, 0.6)))
		b.add_theme_color_override("font_disabled_color", Color("2a1c08") if i == now else Color(1, 1, 1, 0.5))
		b.add_theme_stylebox_override("normal", _panel(Color("3c8f45") if i < done else Color("1b6f86")))


func _say(lines: Array, button: String, then: Callable) -> void:
	var out: Array[String] = []
	for l: Array in lines:
		out.append(("[b][color=#%s]%s[/color][/b]  " % [FACES[l[0]][1], l[0]] if l[0] != "" else "") + l[1])
	_words.text = "\n".join(out)
	for who: String in _people:
		(_people[who] as KitPerson).talk = lines.any(func(l: Array) -> bool: return l[0] == who)
	_go.text = button
	_go.visible = button != ""
	_step = then


func _press() -> void:
	if _go.visible and _step.is_valid():
		_step.call()


## The total the water needs, never how to share it out.
func _need_show() -> void:
	var o: int = total(opened())
	var lost: int = maxi(0, _strands_n - o)
	_need_box.visible = not busy
	_need_box.add_theme_stylebox_override("panel", _panel(Color(0.05, 0.15, 0.19, 0.93), Color("ff9a3d") if lost else Color("7ccf6a")))
	_need.text = "[center][b]Open at least %d notches in all[/b]\n%d open. %s[/center]" % [_strands_n, o, "Nothing will spill." if lost == 0 else "%d %s no notch and will spill." % [lost, "strand has" if lost == 1 else "strands have"]]
	for i in _strand.size():
		_strand[i].set_shader_parameter("shade", Color("ff9a3d") if not busy and i >= o else Color("e1f7ff"))

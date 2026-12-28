class_name Island
extends Node2D
## The explorable island, built from data/island.json. Mending a site sends water down its
## streams and turns the land around it green.

signal site_entered(id: String)
signal item_found(id: String)

const SPEED := 4.6
const REACH := 1.9
const BLOOM := 7.5

var heights: Dictionary = {}
var site_at: Dictionary = {}
var player: Figure
var pos := Vector2.ZERO        # player, in tiles
var near_site: String = ""
var active := true
var bloom: Dictionary = {}     # site id -> 0..1 spread
var dusk: float = 0.0: set = _set_dusk
var camera: Camera2D
var whole_view := false        # show the island instead of following the player

var _astar := AStar2D.new()
var _route: PackedVector2Array = []
var _route_site: String = ""
var _height: float = 1.0
var _props: Array[Dictionary] = []
var _sites: Dictionary = {}
var _people: Dictionary = {}
var _items: Dictionary = {}
var _tufts: Array = []
var _land: Node2D
var _water: Node2D
var _marks: Node2D
var _sea: ColorRect
var _t: float = 0.0
var _step: float = 0.0
var _beam: float = 0.0
var _ping := Vector3.ZERO


func _ready() -> void:
	var data: Dictionary = GameState.island
	var rows: Array = data["rows"]
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] != ".":
				heights[Vector2i(x, y)] = int(rows[y][x])
	for id: String in data["sites"]:
		site_at[id] = Vector2(data["sites"][id][0], data["sites"][id][1])
		bloom[id] = 1.0 if GameState.restored(id) else 0.0
	_sea = ColorRect.new()
	_sea.position = Vector2(-2600, -1700)
	_sea.size = Vector2(5200, 4200)
	_sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sea.gdshader")
	_sea.material = mat
	add_child(_sea)
	_land = _layer(_draw_land)
	_water = _layer(_draw_water)
	var sorted := Node2D.new()
	sorted.y_sort_enabled = true
	add_child(sorted)
	_marks = _layer(_draw_marks)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for c: Vector2i in heights:
		for i in 3:
			_tufts.append([c, rng.randf_range(-0.42, 0.42), rng.randf_range(-0.42, 0.42), rng.randi_range(0, 9)])
	var solid: Dictionary = {}
	for p: Dictionary in data["props"]:
		var at := Vector2(p["at"][0], p["at"][1])
		_add_prop(sorted, p["kind"], int(p["v"]), at)
		solid[Vector2i(at)] = true
	for id: String in site_at:
		var node: Prop = _add_prop(sorted, "site_" + id, 0, site_at[id])
		node.animated = true
		_sites[id] = node
		solid[Vector2i(site_at[id])] = true
		if Figure.LOOKS.has(id):
			var f := Figure.new()
			f.look = id
			_place(f, site_at[id] + Vector2(1.15, 1.15))
			f.facing = -1.0
			sorted.add_child(f)
			_people[id] = f
	for id: String in data["items"]:
		_items[id] = Vector2(data["items"][id][0], data["items"][id][1])
	for b: Array in [[0, Vector2(20.6, 20.4)], [1, Vector2(3.2, 18.6)]]:
		var node := Prop.new()
		node.kind = "boat"
		node.v = b[0]
		node.animated = true
		node.position = Iso.at(b[1].x, b[1].y)
		node.scale = Vector2(1.15, 1.15)
		node.wet = 1.0
		sorted.add_child(node)
	_build_paths(solid)
	player = Figure.new()
	sorted.add_child(player)
	pos = Vector2(data["start"][0], data["start"][1])
	_height = heights[Vector2i(pos)]
	camera = Camera2D.new()
	camera.zoom = Vector2(1.25, 1.25)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 4.0
	add_child(camera)
	_move_player(Vector2.ZERO, 0.0)
	camera.position = player.position + Vector2(0, -40)
	camera.reset_smoothing()
	_refresh_wet()


func _layer(painter: Callable) -> Node2D:
	var n := Node2D.new()
	n.draw.connect(painter)
	add_child(n)
	return n


func _add_prop(parent: Node2D, kind: String, v: int, at: Vector2) -> Prop:
	var node := Prop.new()
	node.kind = kind
	node.v = v
	_place(node, at)
	parent.add_child(node)
	_props.append({"node": node, "at": at})
	return node


## Nodes sort by ground position, so lift is applied through the drawing offset instead.
func _place(node: Node2D, at: Vector2, h: float = -1.0) -> void:
	var lift: float = height_at(at) if h < 0.0 else h
	node.position = Iso.at(at.x, at.y, lift)


func height_at(at: Vector2) -> float:
	return float(heights.get(Vector2i(at.round()), 0))


func _build_paths(solid: Dictionary) -> void:
	for c: Vector2i in heights:
		if not solid.has(c):
			_astar.add_point(_pid(c), Vector2(c))
	for c: Vector2i in heights:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
			var n: Vector2i = c + d
			if not _open(c) or not _open(n) or absi(heights[c] - heights[n]) > 1:
				continue
			if d.x != 0 and d.y != 0 and not (_open(c + Vector2i(d.x, 0)) and _open(c + Vector2i(0, d.y))):
				continue
			_astar.connect_points(_pid(c), _pid(n))


func _pid(c: Vector2i) -> int:
	return c.x * 100 + c.y


func _open(c: Vector2i) -> bool:
	return _astar.has_point(_pid(c))


func walk_to(target: Vector2, site: String = "") -> bool:
	if _astar.get_point_count() == 0:
		return false
	var a: int = _astar.get_closest_point(pos)
	var b: int = _astar.get_closest_point(target)
	_route = _astar.get_point_path(a, b)
	if _route.size() > 1:
		_route.remove_at(0)
	_route_site = site
	return not _route.is_empty()


func click(world: Vector2) -> void:
	for id: String in _sites:
		if Rect2(_sites[id].position + Vector2(-48, -88), Vector2(96, 112)).has_point(world):
			if near_site == id:
				_enter(id)
			else:
				walk_to(site_at[id] + Vector2(0.6, 1.4), id)
			return
	# Find the tile under the pointer, trying the highest ground first.
	for h in range(5, 0, -1):
		var g: Vector2 = _to_tile(world + Vector2(0, h * Iso.STEP))
		if int(height_at(g)) == h:
			_ping = Vector3(g.x, g.y, 1.0)
			walk_to(g)
			return


func _to_tile(s: Vector2) -> Vector2:
	return Vector2(s.x / Iso.HALF.x + s.y / Iso.HALF.y, s.y / Iso.HALF.y - s.x / Iso.HALF.x) * 0.5


func _enter(id: String) -> void:
	player.walking = false
	_route.clear()
	site_entered.emit(id)


func enter_near() -> void:
	if near_site != "":
		_enter(near_site)


func _process(delta: float) -> void:
	_t += delta
	_ping.z = maxf(0.0, _ping.z - delta * 1.6)
	var dir := Vector2.ZERO
	if active:
		var i := Vector2(
			float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		if i != Vector2.ZERO:
			_route.clear()
			_route_site = ""
			dir = Vector2(i.x + i.y * 2.0, i.y * 2.0 - i.x).normalized()
		elif not _route.is_empty():
			dir = _route[0] - pos
			if dir.length() < SPEED * delta * 1.2:
				pos = _route[0]
				_route.remove_at(0)
				dir = Vector2.ZERO if _route.is_empty() else (_route[0] - pos)
			dir = dir.normalized()
	_move_player(dir, delta)
	_look_around()
	_water.queue_redraw()
	_marks.queue_redraw()
	if _beam > 0.0:
		_beam += delta


func _move_player(dir: Vector2, delta: float) -> void:
	var moved := false
	if dir != Vector2.ZERO:
		for part: Vector2 in [dir, Vector2(dir.x, 0), Vector2(0, dir.y)]:
			var next: Vector2 = pos + part * SPEED * delta
			var c := Vector2i(next.round())
			var here := Vector2i(pos.round())
			if part != Vector2.ZERO and (_open(c) and absi(heights[c] - heights.get(here, 1)) <= 1):
				pos = next
				moved = true
				break
	player.walking = moved
	if moved:
		var sx: float = dir.x - dir.y
		if absf(sx) > 0.1:
			player.facing = signf(sx)
		_step += delta
		if _step > 0.33:
			_step = 0.0
			Sfx.dig()
	_height = lerpf(_height, height_at(pos), minf(1.0, delta * 12.0)) if delta > 0.0 else height_at(pos)
	player.position = Iso.at(pos.x, pos.y, _height)
	camera.position = Iso.at(12, 12, 2) + Vector2(0, -20) if whole_view else player.position + Vector2(0, -40)


func _look_around() -> void:
	near_site = ""
	var best: float = REACH
	for id: String in site_at:
		var d: float = pos.distance_to(site_at[id])
		if d < best:
			best = d
			near_site = id
	if active and _route_site != "" and _route.is_empty():
		var id: String = _route_site
		_route_site = ""
		if near_site == id:
			_enter(id)
	for id: String in _items:
		if not GameState.items.has(id) and pos.distance_to(_items[id]) < 0.8:
			GameState.add_item(id)
			item_found.emit(id)
	for id: String in _people:
		var f: Figure = _people[id]
		f.mood = bloom[id]
		f.facing = 1.0 if player.position.x > f.position.x else -1.0
		if bloom[id] > 0.0 and bloom[id] < 1.0:
			f.wave = 0.5


## Plays the site's recovery: water runs, colour spreads.
func restore(id: String) -> void:
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		bloom[id] = k
		_refresh_wet(), 0.0, 1.0, 3.4)
	await tw.finished


func wetness(p: Vector2) -> float:
	var w: float = 0.0
	for id: String in site_at:
		var k: float = bloom[id]
		if k > 0.0:
			w = maxf(w, clampf((k * BLOOM - p.distance_to(site_at[id])) / 2.6, 0.0, 1.0))
	return w


func _refresh_wet() -> void:
	bloom["garden"] = bloom["spring"] if not GameState.all_restored() else 1.0
	for p: Dictionary in _props:
		p["node"].wet = wetness(p["at"])
	for id: String in _sites:
		_sites[id].wet = bloom[id]
	_land.queue_redraw()


func _set_dusk(k: float) -> void:
	dusk = k
	if _sea:
		(_sea.material as ShaderMaterial).set_shader_parameter("dusk", k)


func light_beam() -> void:
	_beam = 0.01
	_sites["lighthouse"].glow = 1.0


func site_position(id: String) -> Vector2:
	return _sites[id].position


func _ground(p: Vector2, h: int, wet: float) -> Color:
	var n: float = sin(p.x * 1.7 + p.y * 0.6) * 0.5 + sin(p.y * 2.3 - p.x * 0.9) * 0.5
	var dry: Color = Pal.SAND if h <= 1 else Pal.DRY.lerp(Pal.DRY_HIGH, (h - 2) / 3.0)
	var lush: Color = Pal.SAND.lerp(Pal.LUSH, 0.25) if h <= 1 else Pal.LUSH.lerp(Pal.LUSH_HIGH, (h - 2) / 3.0)
	var c: Color = dry.lerp(lush, wet)
	return c.lightened(n * 0.09) if n > 0.0 else c.darkened(-n * 0.09)


func _draw_land() -> void:
	var m := MeshPaint.new()
	var order: Array = heights.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x + a.y < b.x + b.y)
	for c: Vector2i in order:
		var coast := false
		for d: Vector2i in FlowNetwork.DIRS:
			coast = coast or not heights.has(c + d)
		if coast:
			m.glow(Iso.at(c.x, c.y, -0.1), Vector2(86, 45), Color(0.6, 0.95, 0.88, 0.3))
	for c: Vector2i in order:
		if not heights.has(c + Vector2i(1, 0)) or not heights.has(c + Vector2i(0, 1)):
			var o: Vector2 = Iso.at(c.x, c.y, -0.25)
			m.poly([o + Iso.at(-0.62, -0.62), o + Iso.at(0.66, -0.62), o + Iso.at(0.66, 0.66), o + Iso.at(-0.62, 0.66)], Color(0.92, 1.0, 0.96, 0.6))
	for c: Vector2i in order:
		var h: int = heights[c]
		var x: float = c.x
		var y: float = c.y
		var a: Vector2 = Iso.at(x - 0.5, y - 0.5, h)
		var b: Vector2 = Iso.at(x + 0.5, y - 0.5, h)
		var f: Vector2 = Iso.at(x + 0.5, y + 0.5, h)
		var l: Vector2 = Iso.at(x - 0.5, y + 0.5, h)
		var cols: Array[Color] = []
		for k: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			var q: Vector2 = Vector2(c) + k
			cols.append(_ground(q, h, wetness(q)))
		var edge: Color = cols[2]
		var low_l: int = heights.get(c + Vector2i(0, 1), 0)
		var low_r: int = heights.get(c + Vector2i(1, 0), 0)
		if low_l < h:
			var drop := Vector2(0, (h - low_l) * Iso.STEP + (5 if low_l == 0 else 0))
			m.quad(l, f, f + drop, l + drop, Pal.EARTH.lightened(0.08), Pal.EARTH.darkened(0.18))
			m.quad(l, f, f + Vector2(0, 4), l + Vector2(0, 4), edge.darkened(0.12), edge.darkened(0.22))
		if low_r < h:
			var drop := Vector2(0, (h - low_r) * Iso.STEP + (5 if low_r == 0 else 0))
			m.quad(f, b, b + drop, f + drop, Pal.EARTH_DARK.lightened(0.12), Pal.EARTH_DARK)
			m.quad(f, b, b + Vector2(0, 4), f + Vector2(0, 4), edge.darkened(0.3), edge.darkened(0.4))
		m.poly_grad([a, b, f, l], PackedColorArray(cols), 0.6)
		# contact shade below higher ground, bright rim on open edges
		if heights.get(c + Vector2i(0, -1), 0) > h:
			m.quad(a, b, b.lerp(f, 0.35), a.lerp(l, 0.35), Color(0.2, 0.05, 0.2, 0.26), Color(0.2, 0.05, 0.2, 0.0), 0.0)
		if heights.get(c + Vector2i(-1, 0), 0) > h:
			m.quad(a, l, l.lerp(f, 0.35), a.lerp(b, 0.35), Color(0.2, 0.05, 0.2, 0.16), Color(0.2, 0.05, 0.2, 0.0), 0.0)
		if low_l < h:
			m.line(l, f, 1.4, edge.lightened(0.35))
		if low_r < h:
			m.line(f, b, 1.2, edge.lightened(0.18))
	for t: Array in _tufts:
		var c: Vector2i = t[0]
		var p := Vector2(c.x + t[1], c.y + t[2])
		var w: float = wetness(p)
		var o: Vector2 = Iso.at(p.x, p.y, heights[c])
		var kind: int = t[3]
		var g: Color = _ground(p, heights[c], w)
		if heights[c] == 1:
			if kind < 2:
				m.ellipse(o, Vector2(2.4, 1.5), g.darkened(0.16), Color(0, 0, 0, -1), 8)
		elif kind < 6:
			var s: float = 4.0 + 5.0 * w
			var k: Color = g.darkened(0.2)
			m.line(o, o + Vector2(-2.5, -s * 0.8), 1.4, k)
			m.line(o, o + Vector2(0.4, -s), 1.6, k.lightened(0.18))
			m.line(o, o + Vector2(3, -s * 0.7), 1.4, k)
		elif kind > 7 and w > 0.4:
			m.line(o, o + Vector2(0, -7 * w), 1.3, Pal.LEAF)
			m.ellipse(o + Vector2(0, -8 * w), Vector2(2.7, 2.3) * w, [Color("fff4cf"), Color("f59ab8")][kind - 8], Color(0, 0, 0, -1), 8)
	_draw_beds(m)
	m.flush(_land)


func _stream_points(s: Dictionary) -> PackedVector2Array:
	var p := PackedVector2Array()
	var path: Array = s["path"]
	for i in range(1, path.size() - 1):
		var c := Vector2i(int(path[i][0]), int(path[i][1]))
		if i > 1:
			var prev := Vector2i(int(path[i - 1][0]), int(path[i - 1][1]))
			var mid: Vector2 = Vector2(prev + c) * 0.5
			if heights[prev] != heights[c]:
				p.append(Iso.at(mid.x, mid.y, heights[prev]))
				p.append(Iso.at(mid.x, mid.y, heights[c]))
		p.append(Iso.at(c.x, c.y, heights[c]))
	return p


func _draw_beds(m: MeshPaint) -> void:
	for s: Dictionary in GameState.island["streams"]:
		var p: PackedVector2Array = _stream_points(s)
		m.stroke(p, 15, Pal.STONE_MID.darkened(0.1))
		var lit := PackedVector2Array()
		for v in p:
			lit.append(v + Vector2(0, -1.5))
		m.stroke(lit, 13, Pal.STONE)
		m.stroke(p, 9, Pal.EARTH_DARK.lightened(0.08))


func _draw_water() -> void:
	var m := MeshPaint.new()
	for s: Dictionary in GameState.island["streams"]:
		var k: float = bloom[s["from"]]
		if k <= 0.0:
			continue
		var p: PackedVector2Array = _cut(_stream_points(s), k)
		m.stroke(p, 8, Pal.WATER_DARK.lerp(Pal.WATER, 0.6))
		m.stroke(p, 5, Pal.WATER)
		_dashes(m, p, _t * 34.0, 24.0, 7.0, 2.2, Color(Pal.WATER_LIGHT, 0.95))
	if _ping.z > 0.0:
		var c: Vector2 = Iso.at(_ping.x, _ping.y, height_at(Vector2(_ping.x, _ping.y)))
		var r: float = 6.0 + 14.0 * (1.0 - _ping.z)
		m.ellipse(c, Vector2(r, r * 0.5), Color(1, 1, 0.9, 0.5 * _ping.z))
	m.flush(_water)


static func _cut(p: PackedVector2Array, k: float) -> PackedVector2Array:
	var total: float = 0.0
	for i in p.size() - 1:
		total += p[i].distance_to(p[i + 1])
	var left: float = total * k
	var r := PackedVector2Array([p[0]])
	for i in p.size() - 1:
		var d: float = p[i].distance_to(p[i + 1])
		if d >= left:
			r.append(p[i].lerp(p[i + 1], left / maxf(d, 0.01)))
			break
		r.append(p[i + 1])
		left -= d
	return r


## Moving highlights that show which way water runs.
static func _dashes(m: MeshPaint, p: PackedVector2Array, offset: float, gap: float, length: float, w: float, c: Color) -> void:
	var walked: float = 0.0
	for i in p.size() - 1:
		var d: float = p[i].distance_to(p[i + 1])
		if d < 0.01:
			continue
		var s: float = fposmod(offset - walked, gap)
		while s < d:
			m.line(p[i].lerp(p[i + 1], s / d), p[i].lerp(p[i + 1], minf(1.0, (s + length) / d)), w, c)
			s += gap
		walked += d


func _draw_marks() -> void:
	var m := MeshPaint.new()
	for id: String in _items:
		if GameState.items.has(id):
			continue
		var at: Vector2 = _items[id]
		var o: Vector2 = Iso.at(at.x, at.y, height_at(at))
		var y: float = sin(_t * 2.4) * 3.0
		m.glow(o + Vector2(0, -18), Vector2(40, 36), Color(1.0, 0.9, 0.5, 0.6 + 0.2 * sin(_t * 3.0)))
		m.glow(o, Vector2(16, 7), Color(0.2, 0.05, 0.2, 0.4))
		Icons.draw(m, id, o + Vector2(0, -19 + y), 15)
	if active and dusk < 0.1:
		for id: String in _people:
			var f: Figure = _people[id]
			var at: Vector2 = f.position + Vector2(4, -96)
			if bloom[id] >= 1.0:
				if near_site == id:
					Figure.bubble(m, at, "heart", _t)
			elif bloom[id] <= 0.0 and GameState.locked_by(id) != "site":
				var need: String = GameState.locked_by(id)
				Figure.bubble(m, at, GameState.sites[id]["item"] if need == "item" else "drop", _t)
	if _beam > 0.0:
		var o: Vector2 = _sites["lighthouse"].position + Vector2(0, -143)
		for s: float in [0.0, PI]:
			var a: float = _beam * 0.7 + s
			var d := Vector2(cos(a), sin(a) * 0.42)
			var side: Vector2 = d.orthogonal() * 150.0
			var c := Color(1.0, 0.92, 0.6, 0.8)
			m.poly_grad([o, o + d * 900 + side, o + d * 900 - side], [c, Color(c, 0.0), Color(c, 0.0)])
	m.flush(_marks)

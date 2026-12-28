class_name FlowNetwork
extends RefCounted
## Channels on a grid. Water leaves the source as one whole; a cell with k outgoing
## channels sends 1/k of its water down each. Channels that meet add up.
## Pure logic: no drawing and no input, so it can be tested and reused on its own.

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

var size: Vector2i
var source: Vector2i
var basins: Dictionary = {}   # Vector2i -> basin data (Dictionary)
var blocked: Dictionary = {}  # Vector2i -> true
var locked: Dictionary = {}   # Vector2i -> true, stonework the player cannot change
var links: Dictionary = {}    # Vector2i -> Array of Vector2i
var flow: Dictionary = {}     # Vector2i -> Vector2i fraction


static func cell(a: Array) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))


func load_level(level: Dictionary) -> void:
	size = cell(level["grid"])
	source = cell(level["source"])
	for b: Dictionary in level.get("basins", []):
		basins[cell(b["at"])] = b
	for r: Array in level.get("rocks", []):
		blocked[cell(r)] = true
	var stone: Array = level.get("stone", [])
	for path: Array in stone:
		add_path(path)
	for path: Array in stone:
		for i in path.size() - 1:
			if cell(path[i]) != source:
				locked[cell(path[i])] = true
	compute()


func add_path(path: Array) -> bool:
	var ok := true
	for i in path.size() - 1:
		if not has_link(cell(path[i]), cell(path[i + 1])):
			ok = link(cell(path[i]), cell(path[i + 1])) and ok
	return ok


func outs(c: Vector2i) -> Array:
	return links.get(c, [])


func has_link(a: Vector2i, b: Vector2i) -> bool:
	return outs(a).has(b)


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y


func can_link(a: Vector2i, b: Vector2i) -> bool:
	if not in_bounds(a) or not in_bounds(b) or not DIRS.has(b - a):
		return false
	if blocked.has(a) or blocked.has(b) or basins.has(a) or b == source:
		return false
	if locked.has(a) or has_link(a, b) or has_link(b, a):
		return false
	return not reaches(b, a)


func reaches(from: Vector2i, to: Vector2i) -> bool:
	if from == to:
		return true
	for n: Vector2i in outs(from):
		if reaches(n, to):
			return true
	return false


func link(a: Vector2i, b: Vector2i) -> bool:
	if not can_link(a, b):
		return false
	if not links.has(a):
		links[a] = []
	links[a].append(b)
	compute()
	return true


func unlink(a: Vector2i, b: Vector2i) -> bool:
	if locked.has(a) or not has_link(a, b):
		return false
	links[a].erase(b)
	if links[a].is_empty():
		links.erase(a)
	compute()
	return true


func remove_cell(c: Vector2i) -> bool:
	var changed := false
	for b: Vector2i in outs(c).duplicate():
		changed = unlink(c, b) or changed
	for a: Vector2i in links.keys():
		if has_link(a, c):
			changed = unlink(a, c) or changed
	return changed


func has_channel(c: Vector2i) -> bool:
	return not outs(c).is_empty() or not incoming(c).is_empty()


func incoming(c: Vector2i) -> Array:
	var r: Array = []
	for d: Vector2i in DIRS:
		if has_link(c + d, c):
			r.append(c + d)
	return r


func link_flow(a: Vector2i) -> Vector2i:
	var k: int = outs(a).size()
	return Frac.div_int(flow_at(a), k) if k > 0 else Vector2i(0, 1)


func flow_at(c: Vector2i) -> Vector2i:
	return flow.get(c, Vector2i(0, 1))


func compute() -> void:
	flow.clear()
	flow[source] = Vector2i(1, 1)
	var order: Array[Vector2i] = []
	_visit(source, {}, order)
	order.reverse()
	for c: Vector2i in order:
		var share: Vector2i = link_flow(c)
		for n: Vector2i in outs(c):
			flow[n] = Frac.add(flow_at(n), share)


func _visit(c: Vector2i, seen: Dictionary, order: Array[Vector2i]) -> void:
	if seen.has(c):
		return
	seen[c] = true
	for n: Vector2i in outs(c):
		_visit(n, seen, order)
	order.append(c)


func basin_ok(c: Vector2i) -> bool:
	return flow_at(c) == Frac.parse(basins[c]["need"])


func is_solved() -> bool:
	for c: Vector2i in basins:
		if not basin_ok(c):
			return false
	return not basins.is_empty()


func snapshot() -> Dictionary:
	return links.duplicate(true)


func restore(s: Dictionary) -> void:
	links = s.duplicate(true)
	compute()

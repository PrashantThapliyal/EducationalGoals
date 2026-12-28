extends SceneTree
## godot --headless --path . -s res://tests/run_tests.gd
## Checks the maths, that every stage's stored solution works, and that the island is walkable.

var _failed: int = 0
var _count: int = 0


func check(ok: bool, what: String) -> void:
	_count += 1
	if not ok:
		_failed += 1
		printerr("FAIL  ", what)


func _init() -> void:
	check(Frac.add(Vector2i(1, 2), Vector2i(1, 3)) == Vector2i(5, 6), "1/2 + 1/3")
	check(Frac.add(Vector2i(1, 4), Vector2i(1, 4)) == Vector2i(1, 2), "2/4 reduces to 1/2")
	check(Frac.div_int(Vector2i(2, 3), 2) == Vector2i(1, 3), "half of 2/3")
	_network_rules()
	var sites: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/sites.json"))["sites"]
	for s: Dictionary in sites:
		var i: int = 0
		for level: Dictionary in s.get("stages", []):
			i += 1
			var name: String = "%s stage %d" % [s["id"], i]
			check(level.has("teaches") and level.has("reveal"), name + " has its topic and reveal")
			match s["kind"]:
				"channel": _channel(level, name)
				"mix": _mix(level, name)
				"lift": _lift(level, name)
	_island(sites)
	print("%d checks, %d failed" % [_count, _failed])
	quit(1 if _failed else 0)


func _network_rules() -> void:
	var n := FlowNetwork.new()
	n.load_level({"grid": [4, 4], "source": [0, 0], "rocks": [[3, 3]], "basins": [{"at": [3, 0], "need": "1/2"}]})
	check(n.add_path([[0, 0], [1, 0], [2, 0], [3, 0]]), "dig to a basin")
	check(n.flow_at(Vector2i(3, 0)) == Vector2i(1, 1) and not n.is_solved(), "whole stream is too much")
	check(not n.link(Vector2i(3, 0), Vector2i(3, 1)), "no digging out of a basin")
	check(not n.link(Vector2i(1, 1), Vector2i(0, 0)) or n.has_link(Vector2i(1, 1), Vector2i(0, 0)) == false, "no digging into the source")
	check(n.link(Vector2i(1, 0), Vector2i(1, 1)) and n.is_solved(), "a fork halves the stream")
	check(n.link(Vector2i(1, 1), Vector2i(2, 1)) and n.link(Vector2i(2, 1), Vector2i(2, 0)), "channels may meet")
	check(n.flow_at(Vector2i(3, 0)) == Vector2i(1, 1), "halves that meet make a whole")
	check(not n.link(Vector2i(2, 0), Vector2i(1, 0)), "no running backwards")
	check(n.link(Vector2i(2, 1), Vector2i(2, 2)) and n.link(Vector2i(2, 2), Vector2i(1, 2)) and not n.link(Vector2i(1, 2), Vector2i(1, 1)), "no loops")


func _channel(level: Dictionary, name: String) -> void:
	var n := FlowNetwork.new()
	n.load_level(level)
	check(not n.is_solved(), name + " starts unsolved")
	var total := Vector2i(0, 1)
	for b: Dictionary in level["basins"]:
		total = Frac.add(total, Frac.parse(b["need"]))
	check(total == Vector2i(1, 1), name + " needs exactly one whole")
	for p: Array in level["solution"]:
		check(n.add_path(p), name + " solution can be dug")
	check(n.is_solved(), name + " solution works")


func _mix(level: Dictionary, name: String) -> void:
	var x := MixModel.new()
	x.load_level(level)
	check(not x.is_solved(), name + " starts unsolved")
	while x.hot < int(level["solution"][0]):
		x.pour(true)
	while x.cold < int(level["solution"][1]):
		check(not x.is_solved(), name + " is not solved early")
		x.pour(false)
	check(x.is_solved(), name + " solution works")


func _lift(level: Dictionary, name: String) -> void:
	var l := LiftModel.new()
	l.load_level(level)
	var hits: int = 0
	if l.turns_locked:
		for g: Array in level["gears"]:
			l.rate = FlowNetwork.cell(g)
			hits += int(l.is_solved())
		l.rate = FlowNetwork.cell(level["gears"][int(level["solution"])])
	else:
		for t in l.max_turns + 1:
			l.turns = t
			hits += int(l.is_solved())
		l.turns = int(level["solution"])
	check(hits == 1, name + " has one answer")
	check(l.is_solved(), name + " solution works")
	for m: Array in level.get("marks", []):
		check(is_equal_approx(l.height(m[0]), m[1]), name + " mark fits the rate")


func _island(sites: Array) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/island.json"))
	var h: Dictionary = {}
	for y in d["rows"].size():
		for x in d["rows"][y].length():
			if d["rows"][y][x] != ".":
				h[Vector2i(x, y)] = int(d["rows"][y][x])
	var solid: Dictionary = {}
	for p: Dictionary in d["props"]:
		solid[FlowNetwork.cell(p["at"])] = true
	for id: String in d["sites"]:
		solid[FlowNetwork.cell(d["sites"][id])] = true
	var seen: Dictionary = {FlowNetwork.cell(d["start"]): true}
	var todo: Array = seen.keys()
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for v: Vector2i in FlowNetwork.DIRS:
			var n: Vector2i = c + v
			if h.has(n) and not seen.has(n) and not solid.has(n) and absi(h[n] - h[c]) <= 1:
				seen[n] = true
				todo.append(n)
	for s: Dictionary in sites:
		check(d["sites"].has(s["id"]), s["id"] + " is on the map")
		var at: Vector2i = FlowNetwork.cell(d["sites"][s["id"]])
		check(FlowNetwork.DIRS.any(func(v: Vector2i) -> bool: return seen.has(at + v)), s["id"] + " can be reached")
		if s.has("item"):
			check(seen.has(FlowNetwork.cell(d["items"][s["item"]])), s["item"] + " can be reached")

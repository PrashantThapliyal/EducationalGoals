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
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sites.json"))
	var sites: Array = data["sites"]
	for s: Dictionary in sites:
		if s["kind"] == "garden":
			continue
		for run: String in ["story", "easy", "normal", "hard", "extreme"]:
			var stages: Array = s["runs"].get(run, [])
			check(not stages.is_empty(), "%s has %s puzzles" % [s["id"], run])
			for i in stages.size():
				var level: Dictionary = stages[i]
				var name: String = "%s %s %d" % [s["id"], run, i + 1]
				check(level.has("teaches") and not level["reveal"].is_empty(), name + " has its topic and reveal")
				if level.has("guess"):
					_guess(level, name)
					continue
				if level.has("compare"):
					_compare(level, name)
					continue
				match level.get("kind", s["kind"]):
					"channel": _channel(level, name)
					"mix": _mix(level, name)
					"lift": _lift(level, name)
	_assets()
	_island(sites, data["carvings"].size())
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


## Already dug: the water does what the cisterns are marked for, and one of them is asked about.
func _guess(level: Dictionary, name: String) -> void:
	var n := FlowNetwork.new()
	n.load_level(level)
	check(n.is_solved(), name + " flows as marked")
	var asked: Array = level["basins"].filter(func(b: Dictionary) -> bool: return b.has("ask"))
	check(asked.size() == 1, name + " asks about one cistern")
	var eighths: float = Frac.to_f(Frac.parse(asked[0]["need"])) * 8.0
	check(is_equal_approx(eighths, roundf(eighths)), name + " can be guessed exactly")


## The tub with more hot water has to be the cooler one, or counting drops would be enough.
func _compare(level: Dictionary, name: String) -> void:
	var a: Array = level["compare"][0]
	var b: Array = level["compare"][1]
	var more_hot: bool = a[0] > b[0]
	check(a[0] != b[0] and more_hot == (float(a[0]) / (a[0] + a[1]) < float(b[0]) / (b[0] + b[1])), name + " cannot be answered by counting hot drops")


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
	for i in int(level["solution"][0]) - (x.fixed_hot if not x.blended() else 0):
		check(x.pour(true), name + " has room for the hot pours")
	for i in int(level["solution"][1]):
		check(not x.is_solved(), name + " is not solved early")
		check(x.pour(false), name + " has room for the cold pours")
	check(x.is_solved(), name + " solution works")
	x.undo()
	check(not x.is_solved(), name + " undo takes a pour back")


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
	check(l.target <= 16 and l.total <= 16, name + " fits the tower")
	for m: Array in level.get("marks", []):
		check(is_equal_approx(l.height(m[0]), m[1]), name + " mark fits the rate")


func _assets() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/catalog.json"))
	for called: String in catalog:
		check(ResourceLoader.exists(Assets.FOLDER % called), called + " has its model file")
	for who: String in Figure.LOOKS:
		var n: Node = (load(Assets.FOLDER % ("person_" + who)) as PackedScene).instantiate()
		for part: String in ["hips", "chest", "head", "skirt_front", "skirt_back", "thigh_l", "thigh_r", "shin_l", "shin_r", "foot_l", "foot_r", "arm_l", "arm_r", "fore_l", "fore_r", "eye_l", "eye_r", "brow_l", "brow_r"]:
			check(n.find_child(part, true, false) != null, "person_%s has %s" % [who, part])
		n.free()


func _island(sites: Array, stones: int) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/island.json"))
	var t: Terrain = Terrain.load_from(d)
	for p: Array in d["props"]:
		if Flora.TRUNK_RADIUS.has(p[0]):
			t.add_solid(p[1], p[2], float(Flora.TRUNK_RADIUS[p[0]]) * float(p[3]))
	for id: String in d["beds"]:
		check(d["sites"].has(id), id + " bed belongs to a place")
	for w: Array in d["wonders"]:
		check(t.ground(w[1], w[2]) > 0.0, w[0] + " is on dry land")
	for h: Array in d["houses"]:
		t.add_solid(h[0], h[1], 2.2)
	t.build_routes()
	var start := Vector2(d["start"][0], d["start"][1])
	var goals: Dictionary = {"the boat": Vector2(d["jetty"]["to"][0], d["jetty"]["to"][1] - 1.6)}
	for s: Dictionary in sites:
		check(d["sites"].has(s["id"]), s["id"] + " is on the map")
		goals[s["id"]] = Vector2(d["sites"][s["id"]][0], d["sites"][s["id"]][1]) + (Landmark.STAND[s["id"]] as Vector2)
		if s.has("item"):
			goals[s["item"]] = Vector2(d["items"][s["item"]][0], d["items"][s["item"]][1])
	check(d["carvings"].size() == stones, "every carved stone has a pattern")
	for i in stones:
		goals["carved stone %d" % i] = Vector2(d["carvings"][i][0], d["carvings"][i][1])
	for k: String in goals:
		var r: PackedVector2Array = t.route(start, goals[k])
		check(not r.is_empty() and r[-1].distance_to(goals[k]) < 2.0, k + " can be reached")

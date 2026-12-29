class_name Wonders
extends Node3D
## A small surprise on each path: crabs that scuttle off, gulls that take flight, stones that ring, chimes, frogs, and a
## bench with a view. None of them asks for anything.

var island: Island
var _finds: Array[Dictionary] = []
var _t: float = 0.0
var _still: float = 0.0
var _looking := false


static func make(home: Island, list: Array, solid: ShaderMaterial) -> Wonders:
	var w := Wonders.new()
	w.island = home
	for d: Array in list:
		w._add(d[0], Vector2(d[1], d[2]), solid)
	return w


func _add(kind: String, at: Vector2, solid: ShaderMaterial) -> void:
	var f: Dictionary = {"kind": kind, "at": at, "nodes": [], "home": [], "state": 0.0, "hit": {}}
	var many: int = {"crabs": 5, "gulls": 7, "stones": 6, "frogs": 4}.get(kind, 1)
	for i in many:
		var n: Node3D = Assets.scene({"crabs": "crab", "gulls": "seagull", "stones": "note_stone", "chimes": "chimes", "view": "bench", "frogs": "frog"}[kind], solid)
		var o: Vector2 = at + Vector2(cos(i * 2.4), sin(i * 2.4)) * 0.75 * sqrt(float(i))
		if kind == "stones":
			o = at + Vector2(-0.88, -0.48) * (i - 2.5) * 1.35
		elif kind == "gulls":
			o = at + Vector2(cos(i * 2.4), sin(i * 2.4)) * 1.3 * sqrt(float(i))
			n.scale = Vector3.ONE * 0.6
		n.position = Vector3(o.x, island.terrain.ground(o.x, o.y), o.y)
		n.rotation.y = {"view": 2.6, "chimes": 1.4}.get(kind, i * 1.9)
		add_child(n)
		f["nodes"].append(n)
		f["home"].append(o)
	_finds.append(f)


func _process(delta: float) -> void:
	if island.player == null:
		return
	_t += delta
	for f in _finds:
		var d: float = island.pos.distance_to(f["at"])
		if d > 45.0:
			continue
		match f["kind"]:
			"crabs": _scatter(f, d, delta, 3.2, 3.4)
			"frogs": _scatter(f, d, delta, 3.0, 2.2)
			"gulls": _fly(f, d, delta)
			"stones": _ring(f, delta)
			"chimes": _chime(f, d, delta)
			"view": _view(d, delta, f["at"])


func _scatter(f: Dictionary, near: float, delta: float, fright: float, speed: float) -> void:
	var frog: bool = f["kind"] == "frogs"
	f["state"] = 1.0 if near < fright + 1.5 else maxf(0.0, f["state"] - delta * 0.2)
	for i in f["nodes"].size():
		var n: Node3D = f["nodes"][i]
		var p := Vector2(n.position.x, n.position.z)
		var away: Vector2 = p - island.pos
		var go := Vector2.ZERO
		if away.length() < fright:
			go = away.normalized().rotated(0.5 * (i - 2)) * speed
			if not f["hit"].has(i):
				f["hit"][i] = true
				Sfx.drop(0.5 if frog else 1.7)
		elif f["state"] <= 0.0 and p.distance_to(f["home"][i]) > 0.2:
			go = ((f["home"][i] as Vector2) - p).normalized() * speed * 0.35
			f["hit"].erase(i)
		var next: Vector2 = p + go * delta
		if island.terrain.ground(next.x, next.y) > -0.1 and next.distance_to(f["home"][i]) < 7.0:
			p = next
		var hop: float = absf(sin(_t * 9.0 + i)) * (0.35 if frog else 0.03) * minf(1.0, go.length())
		n.position = Vector3(p.x, island.terrain.ground(p.x, p.y) + hop, p.y)
		if go != Vector2.ZERO:  # crabs go sideways
			n.rotation.y = lerp_angle(n.rotation.y, atan2(go.x, go.y) + (0.0 if frog else PI * 0.5), 1.0 - exp(-delta * 10.0))


func _fly(f: Dictionary, near: float, delta: float) -> void:
	var was: float = f["state"]
	if was == 0.0 and near < 6.5:
		f["state"] = 0.01
		for i in 4:
			Sfx.drop(1.5 + 0.2 * i)
	elif was > 0.0:
		f["state"] = was + delta
		if was > 24.0 and near > 16.0:
			f["state"] = 0.0
	for i in f["nodes"].size():
		var n: Node3D = f["nodes"][i]
		var home: Vector2 = f["home"][i]
		var y: float = island.terrain.ground(home.x, home.y)
		var t: float = maxf(0.0, f["state"] - i * 0.12)
		var flap: float = sin(_t * 16.0 + i) * 0.8 if t > 0.0 else 1.35
		n.get_node("left").rotation.z = -flap
		n.get_node("right").rotation.z = flap
		n.visible = t < 14.0
		var a: float = i * 0.5 + t * 0.35
		var out: Vector2 = Vector2(cos(a), sin(a) + 0.8) * t * 2.6
		n.position = Vector3(home.x + out.x, y + 0.14 + minf(t * 2.4, 16.0), home.y + out.y)
		if t > 0.0:
			n.rotation.y = -a + PI * 0.5


func _ring(f: Dictionary, delta: float) -> void:
	for i in f["nodes"].size():
		var n: Node3D = f["nodes"][i]
		var on: bool = island.pos.distance_to(f["home"][i]) < 0.62 and island._y < n.position.y + 0.7
		if on and not f["hit"].get(i, false):
			Sfx.note(i * 2 if i < 5 else 9, -5.0)
			n.set_meta("bounce", 1.0)
			f["state"] = f["state"] + 1.0 if int(f["state"]) == i else (1.0 if i == 0 else 0.0)
			if int(f["state"]) == f["nodes"].size():
				f["state"] = 0.0
				Sfx.fanfare()
				for j in f["nodes"].size():
					(f["nodes"][j] as Node3D).set_meta("bounce", 1.0 + 0.3 * j)
					island.footfall.leave("flower", (f["nodes"][j] as Node3D).position + Vector3(0.6, 0, 0.3))
		f["hit"][i] = on
		var b: float = maxf(0.0, float(n.get_meta("bounce", 0.0)) - delta * 2.2)
		n.set_meta("bounce", b)
		n.scale = Vector3(1, 1, 1) * (1.0 + 0.16 * sin(minf(b, 1.0) * PI))


func _chime(f: Dictionary, near: float, delta: float) -> void:
	var push: float = 1.0 if near < 2.6 and island.player.speed > 1.0 else 0.0
	f["state"] = maxf(push, f["state"] - delta * 0.35)
	for i in 6:
		var c: Node3D = f["nodes"][0].find_child("chime%d" % i, true, false)
		c.rotation.x = sin(_t * (5.0 - i * 0.35) + i) * (0.05 + 0.5 * f["state"])
	if f["state"] > 0.25:
		var beat: int = int(_t * 5.0)
		if beat != f["hit"].get("beat", -1):
			f["hit"]["beat"] = beat
			Sfx.note([9, 7, 5, 8, 6, 10][beat % 6], -20.0 + 8.0 * f["state"])


## Stand still by the bench and the view opens over the whole island.
func _view(near: float, delta: float, at: Vector2) -> void:
	_still = _still + delta if near < 2.4 and island.player.speed < 0.3 and island.active else 0.0
	if _still > 0.7 and not _looking:
		_looking = true
		var o := Vector3(at.x, island.terrain.ground(at.x, at.y), at.y)
		island.view(Vector3(2, 2, 12), o + Vector3(-4, 15, -11))
	elif _looking and _still == 0.0:
		_looking = false
		if island.active:
			island.release_view()

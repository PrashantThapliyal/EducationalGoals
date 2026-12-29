class_name LiftPuzzle
extends PuzzleView
## Set the turns and ride. She stands on the lift, so a wrong amount stops short of the ledge or passes it. Each try leaves
## a dot at (turns, height) on the slate, which stands level with the lift, so the straight line draws itself.

var kit: LiftSet
var lift := LiftModel.new()
var gear: int = -1
var _dots: Array[Vector2] = []
var _played: float = 0.0           # turns the wheel has made in this try
var _running := false
var _angle: float = 0.0
var _sink: Tween
var _card: Array = []
var _keeper_home := Vector3.ZERO


func _leave() -> void:
	kit.begin(false)
	island.carrier = null
	var keeper: Person = island.people.get(site["id"])
	if keeper:
		keeper.global_position = _keeper_home


func _tools() -> Array[String]:
	return ["hint"]


func _ready() -> void:
	if island.people.has(site["id"]):
		_keeper_home = (island.people[site["id"]] as Person).global_position
	super()
	for k: String in ["minus", "plus", "play"]:
		_add_button(k, _press.bind(k))
	resized.connect(_place)
	_place()


func _place() -> void:
	var o: Vector2 = _panel()
	_buttons["minus"].position = o + Vector2(-98, -27)
	_buttons["plus"].position = o + Vector2(44, -27)
	_buttons["play"].position = o + Vector2(-27, 38)


## Turns are set in the lower right corner.
func _panel() -> Vector2:
	return Vector2(size.x - 150, size.y - 128)


func _load_stage() -> void:
	kit = island.lifts[site["id"]]
	kit.begin(true)
	lift = LiftModel.new()
	lift.load_level(level())
	var o: Vector3 = kit.global_position + kit.base + Vector3(kit.slate.x * 0.5 + 1.6, 8.0 * kit.unit, 0)
	island.view(o, o + Vector3(0.3, 0.8, 32.0 * kit.unit))
	if kit.unit < 0.5:
		island.carrier = kit.car
		island.carried = Vector3(0.5, 0, 0.75)
	else:
		island.errand_pose = ""
		island.errand = kit.global_position + Vector3(-2.2, 0, 4.4)
		island.errand_look = kit.global_position + Vector3(0, 0, 4)
	gear = -1
	_dots.clear()
	for p: Array in level().get("marks", []):
		_dots.append(Vector2(p[0], p[1]))
	_played = 0.0
	_running = false
	if _buttons.has("plus"):
		_buttons["plus"].visible = not lift.turns_locked
		_buttons["minus"].visible = not lift.turns_locked


func _tool_pressed(_k: String) -> void:
	ask_hint(6.0)


func _press(k: String) -> void:
	if _running or busy:
		return
	match k:
		"plus":
			lift.turns = mini(lift.turns + 1, lift.max_turns)
			Sfx.note(mini(lift.turns, 9), -14.0)
		"minus":
			lift.turns = maxi(lift.turns - 1, 0)
			Sfx.note(mini(lift.turns, 9), -14.0)
		"play":
			run()


func choose_gear(i: int) -> void:
	gear = i
	lift.rate = FlowNetwork.cell(level()["gears"][i])
	_dots.clear()
	Sfx.drop()


func run() -> void:
	if lift.turns == 0 or (lift.turns_locked and gear < 0):
		Sfx.nope()
		return
	if _sink:
		_sink.kill()
	_running = true
	_played = 0.0
	var tw := create_tween()
	tw.tween_property(self, "_played", float(lift.turns), 0.5 + lift.turns * 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	var dot := Vector2(lift.turns, lift.height())
	if not _dots.has(dot):
		_dots.append(dot)
	if lift.is_solved():
		solved()
		return
	Sfx.nope()
	island.player.pose = "shade"
	# the lift sinks back by itself; the next try can start at once
	_running = false
	_sink = create_tween()
	_sink.tween_interval(0.8)
	_sink.tween_property(self, "_played", 0.0, 0.5).set_trans(Tween.TRANS_SINE)


func _gear_spot(i: int) -> Vector2:
	return _panel() + Vector2((i - 1) * 92 - 10, -152)


func _gui_input(e: InputEvent) -> void:
	if _running or busy or not lift.turns_locked or not (e is InputEventMouseButton) or not e.pressed:
		return
	for i in level()["gears"].size():
		if e.position.distance_to(_gear_spot(i)) < 48:
			choose_gear(i)


func _animate(delta: float) -> void:
	_angle = lerpf(_angle, _played, 1.0 - exp(-delta * 20.0))
	kit.raise(lift.height(_played))
	kit.aim(lift.target)
	kit.ledge.visible = _shows_goal()
	if kit.wheel:
		kit.wheel.rotation.z = -_angle * TAU
	var keeper: Person = island.people.get(site["id"])
	if keeper and kit.unit < 0.5:
		keeper.global_position = kit.ledge.global_position + Vector3(1.7, 0, 0.2) if _shows_goal() else _keeper_home
		keeper.pose = "cheer" if busy else ""
	for k: String in ["plus", "minus", "play"]:
		_buttons[k].modulate.a = 1.0 - _reveal
	Sfx.water_level(0.6 if _running and not busy else 0.25)


func _paint_board() -> void:
	var m := MeshPaint.new()
	var texts: Array = []
	_paint_slate(m, texts)
	if _reveal < 0.5:
		_paint_goal(m, texts)
		_paint_wheel(m, texts)
	m.flush(_board)
	for a: Array in texts:
		Pal.centered(_board, Pal.BODY, a[0], a[1], a[2], a[3])
	if not _card.is_empty():
		Tokens.draw(_board, _card[0], _card[1], _card[2])
	_card.clear()


## A goal given as a percentage has to be worked out, so its ledge is not shown until it is reached.
func _shows_goal() -> bool:
	return lift.total == 0 or busy or (show_hint > 0.0 and hint_step > 1)


func _on_slate(p: Vector2) -> Vector2:
	return px(kit.at(p.x, p.y))


func _paint_slate(m: MeshPaint, texts: Array) -> void:
	for y in 17:
		m.line(_on_slate(Vector2(0, y)), _on_slate(Vector2(10.4, y)), 1.0, Color(1, 1, 1, 0.16 if y % 5 else 0.34))
	for x in 11:
		m.line(_on_slate(Vector2(x, 0)), _on_slate(Vector2(x, 16)), 1.0, Color(1, 1, 1, 0.12))
		if x > 0:
			texts.append([str(x), _on_slate(Vector2(x, -0.4)), 16, Color(1, 1, 1, 0.8)])
	for y in [5, 10, 15]:
		texts.append([str(y), _on_slate(Vector2(-0.35, y)), 16, Color(1, 1, 1, 0.8)])
	# the ledge's height, carried across to the slate
	if _shows_goal():
		var from: Vector2 = _on_slate(Vector2(0, lift.target))
		var to: Vector2 = px(kit.ledge.global_position + Vector3(0, 0, 1.3))
		var n: int = int(from.distance_to(to) / 17.0)
		for i in n:
			m.line(from.lerp(to, float(i) / n), from.lerp(to, (i + 0.55) / n), 2.6, Pal.BRASS)
	if show_hint > 0.0 and not _dots.is_empty():
		var d: Vector2 = _dots[0]
		var far: float = minf(10.4, (16.0 - lift.start) * d.x / maxf(d.y - lift.start, 0.1))
		m.line(_on_slate(Vector2(0, lift.start)), _on_slate(Vector2(far, lift.start + (d.y - lift.start) / d.x * far)), 3, Color(1, 0.95, 0.7, 0.75))
	elif show_hint > 0.0:
		ghost_hand(m, _buttons["play"].position + Vector2(34, 34 + sin(_t * 5.0) * 6))
	if _played > 0.0:
		var now := Vector2(_played, lift.height(_played))
		m.line(_on_slate(Vector2(0, lift.start)), _on_slate(now), 4, Pal.WATER_LIGHT)
		m.ellipse(_on_slate(now), Vector2(7, 7), Color.WHITE, Pal.WATER)
		m.line(_on_slate(now), px(kit.car.global_position + Vector3(-1.6, 0, 1.4)), 1.6, Color(1, 1, 1, 0.5))
	if not lift.turns_locked and lift.turns > 0 and not _running:
		m.line(_on_slate(Vector2(lift.turns, 0)), _on_slate(Vector2(lift.turns, 16)), 2.4, Color(Pal.WATER_LIGHT, 0.5))
	for d: Vector2 in _dots:
		m.ellipse(_on_slate(d), Vector2(9, 9), Pal.BRASS_DARK)
		m.ellipse(_on_slate(d), Vector2(7, 7), Color("ffe9a0"), Pal.BRASS)


func _paint_goal(m: MeshPaint, texts: Array) -> void:
	if lift.total == 0:
		return
	var full: Vector3 = kit.global_position + kit.base + Vector3(0, lift.total * kit.unit, 1.5)
	var l: Vector2 = px(full + Vector3(-1.6, 0, 0))
	var r: Vector2 = px(full + Vector3(2.1, 0, 0))
	m.line(l, r, 4, Pal.TERRACOTTA)
	m.rounded(Rect2(r + Vector2(0, -17), Vector2(76, 34)), 10, Pal.PAPER, Pal.PAPER_LOW)
	texts.append(["100%", r + Vector2(38, 0), 24, Pal.INK])
	if not busy:
		var at: Vector2 = px(kit.global_position + kit.base + Vector3(4.0, 6.0 * kit.unit, 1.5))
		m.rounded(Rect2(at - Vector2(66, 58), Vector2(132, 112)), 16, Pal.BRASS, Pal.BRASS_DARK)
		m.rounded(Rect2(at - Vector2(62, 54), Vector2(124, 104)), 13, Pal.PAPER, Pal.PAPER_LOW)
		_card = [["c:" + MixPuzzle._percent(float(lift.target) / lift.total)], at + Vector2(0, -3), 60]


func _paint_wheel(m: MeshPaint, texts: Array) -> void:
	var c: Vector2 = _panel()
	m.rounded(Rect2(c + Vector2(-112, -72), Vector2(224, 172)), 20, Color(0.06, 0.16, 0.24, 0.66))
	if lift.turns_locked:
		var gears: Array = level()["gears"]
		for i in gears.size():
			var o: Vector2 = _gear_spot(i)
			var r: float = 19.0 + 15.0 * float(gears[i][0]) / float(gears[i][1])
			if i == gear:
				m.ellipse(o, Vector2(47, 47), Color("fff0a8"), Pal.BRASS)
			m.ellipse(o, Vector2(42, 42), Pal.PAPER, Pal.PAPER_LOW)
			Icons.gear(m, o, r * 0.74, 6 + i * 2, _t * 0.03, Pal.BRASS if i == gear else Pal.STONE_MID)
			texts.append(["%d : %d" % [gears[i][0], gears[i][1]], o + Vector2(0, 58), 22, Pal.PAPER])
			if gear < 0 and int(_t * 1.5) % gears.size() == i:
				m.arc(o, 46, 0, TAU, 3, Color("fff0a8"), 32)
	# turns to make, as beads that are used up
	var n: int = lift.max_turns if not lift.turns_locked else lift.turns
	for i in n:
		var at: Vector2 = c + Vector2((i - (n - 1) * 0.5) * 20.0, -50)
		var used: bool = i < int(_played + 0.01)
		var on: bool = i < lift.turns
		m.ellipse(at, Vector2(8, 8), Pal.INK)
		m.ellipse(at, Vector2(6, 6), (Pal.WATER_LIGHT if used else Color("ffe9a0")) if on else Color(1, 1, 1, 0.12), (Pal.WATER if used else Pal.BRASS) if on else Color(1, 1, 1, 0.08))
	m.rounded(Rect2(c + Vector2(-38, -29), Vector2(76, 58)), 14, Pal.PAPER, Pal.PAPER_LOW)
	texts.append([str(lift.turns), c, 38, Pal.INK])

class_name LiftPuzzle
extends PuzzleView
## Set the turns, pull the lever. Each try leaves a dot at (turns, height) on the slate,
## which stands level with the lift, so the straight line draws itself.

const BASE := Vector2(-150, 250)   # slate origin
const COL := 34.0                  # one turn
const TOWER_X := 430.0

var lift := LiftModel.new()
var gear: int = -1
var _dots: Array[Vector2] = []
var _played: float = 0.0           # turns the wheel has made in this try
var _running := false
var _angle: float = 0.0
var _sink: Tween
var _late: Array = []
var _card: Array = []


func _tools() -> Array[String]:
	return ["hint"]


func _ready() -> void:
	super()
	for k: String in ["minus", "plus", "play"]:
		_add_button(k, _press.bind(k))
	resized.connect(_place)
	_place()


func _place() -> void:
	var o: Vector2 = size * 0.5
	_buttons["minus"].position = o + Vector2(-545, 178)
	_buttons["plus"].position = o + Vector2(-335, 178)
	_buttons["play"].position = o + Vector2(-440, 246)


func _load_stage() -> void:
	lift = LiftModel.new()
	lift.load_level(level())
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
	# the lift sinks back by itself; the next try can start at once
	_running = false
	_sink = create_tween()
	_sink.tween_interval(0.8)
	_sink.tween_property(self, "_played", 0.0, 0.5).set_trans(Tween.TRANS_SINE)


func _step() -> float:
	return 400.0 / 16.0


func _gear_spot(i: int) -> Vector2:
	return Vector2(-520 + i * 107, 54)


func _gui_input(e: InputEvent) -> void:
	if _running or busy or not lift.turns_locked or not (e is InputEventMouseButton) or not e.pressed:
		return
	for i in level()["gears"].size():
		if (e.position - size * 0.5).distance_to(_gear_spot(i)) < 48:
			choose_gear(i)


func _animate(delta: float) -> void:
	_angle = lerpf(_angle, _played, 1.0 - exp(-delta * 20.0))
	for k: String in ["plus", "minus", "play"]:
		_buttons[k].modulate.a = 1.0 - _reveal
	Sfx.water_level(0.6 if _running and not busy else 0.25)


func _paint_board() -> void:
	var m := MeshPaint.new()
	var texts: Array = []
	# quay and water
	m.poly_grad([Vector2(-2600, 270), Vector2(2600, 270), Vector2(2600, 1500), Vector2(-2600, 1500)], [Pal.WATER_DARK, Pal.WATER_DARK.lightened(0.1), Color("10394f"), Color("10394f")])
	for i in 12:
		var x: float = -620 + i * 118 + sin(_t + i) * 8
		m.line(Vector2(x, 300 + (i * 37) % 44), Vector2(x + 34, 300 + (i * 37) % 44), 2, Color(Pal.WATER_LIGHT, 0.4))
	_paint_slate(m, texts)
	_paint_tower(m)
	_paint_wheel(m, texts)
	m.flush(_board)
	for a: Array in texts:
		Pal.centered(_board, Pal.BODY, a[0], a[1], a[2], a[3])
	for a: Array in _late:
		Pal.centered(_board, Pal.BODY, a[0], a[1], a[2], Pal.INK)
	if not _card.is_empty():
		Tokens.draw(_board, _card[0], _card[1], _card[2])
	_late.clear()
	_card.clear()


## A goal given as a percentage has to be worked out, so its height is not drawn until it is reached.
func _shows_goal() -> bool:
	return lift.total == 0 or busy or (show_hint > 0.0 and hint_step > 1)


func _on_slate(p: Vector2) -> Vector2:
	return BASE + Vector2(p.x * COL, -p.y * _step())


func _paint_slate(m: MeshPaint, texts: Array) -> void:
	var r := Rect2(BASE.x - 34, BASE.y - 16 * _step() - 14, COL * 11 + 40, 16 * _step() + 44)
	m.glow(r.get_center() + Vector2(8, 20), r.size * 0.68, Color(0.05, 0, 0.1, 0.5))
	m.rounded(r.grow(9), 14, Color("8f5b3b"), Color("5f3a30"))
	m.rounded(r, 7, Color("33434d"), Color("28343f"))
	for y in 17:
		m.line(_on_slate(Vector2(0, y)), _on_slate(Vector2(10.4, y)), 1.0, Color(1, 1, 1, 0.16 if y % 5 else 0.34))
	for x in 11:
		m.line(_on_slate(Vector2(x, 0)), _on_slate(Vector2(x, 16)), 1.0, Color(1, 1, 1, 0.12))
		if x > 0:
			texts.append([str(x), _on_slate(Vector2(x, 0)) + Vector2(0, 15), 17, Color(1, 1, 1, 0.75)])
	for y in [5, 10, 15]:
		texts.append([str(y), _on_slate(Vector2(0, y)) + Vector2(-17, 0), 17, Color(1, 1, 1, 0.75)])
	# the dock's height, carried across to the slate
	var ty: float = _on_slate(Vector2(0, lift.target)).y
	var x: float = BASE.x
	while x < TOWER_X - 62 and _shows_goal():
		m.line(Vector2(x, ty), Vector2(x + 9, ty), 2.4, Pal.BRASS)
		x += 17
	if show_hint > 0.0 and not _dots.is_empty():
		var d: Vector2 = _dots[0]
		var far: float = minf(10.4, (16.0 - lift.start) * d.x / maxf(d.y - lift.start, 0.1))
		m.line(_on_slate(Vector2(0, lift.start)), _on_slate(Vector2(far, lift.start + (d.y - lift.start) / d.x * far)), 3, Color(1, 0.95, 0.7, 0.75))
	elif show_hint > 0.0:
		ghost_hand(m, Vector2(-406, 280 + sin(_t * 5.0) * 6))
	if _played > 0.0:
		var now := Vector2(_played, lift.height(_played))
		m.line(_on_slate(Vector2(0, lift.start)), _on_slate(now), 4, Pal.WATER_LIGHT)
		m.ellipse(_on_slate(now), Vector2(7, 7), Color.WHITE, Pal.WATER)
		m.line(_on_slate(now), Vector2(TOWER_X - 60, _on_slate(now).y), 1.4, Color(1, 1, 1, 0.45))
	if not lift.turns_locked and lift.turns > 0 and not _running:
		m.line(_on_slate(Vector2(lift.turns, 0)), _on_slate(Vector2(lift.turns, 16)), 2.4, Color(Pal.WATER_LIGHT, 0.5))
	for d: Vector2 in _dots:
		m.ellipse(_on_slate(d), Vector2(9, 9), Pal.BRASS_DARK)
		m.ellipse(_on_slate(d), Vector2(7, 7), Color("ffe9a0"), Pal.BRASS)


func _paint_tower(m: MeshPaint) -> void:
	var foot := Vector2(TOWER_X, BASE.y)
	var wood := Color("9b6440")
	var top: float = 16.4 * _step()
	Iso.box(m, foot + Vector2(0, 26), 2.0, 1.6, 26, Pal.STONE_MID)
	m.quad(foot + Vector2(-46, -top), foot + Vector2(46, -top), foot + Vector2(46, 0), foot + Vector2(-46, 0), Color(0.12, 0.08, 0.2, 0.4), Color(0.12, 0.08, 0.2, 0.6))
	for i in 17:
		var y: float = -i * _step()
		m.line(foot + Vector2(-46, y), foot + Vector2(-34 if i % 5 else -22, y), 2.2, Pal.PAPER_LOW)
	for x: float in [-50.0, 50.0]:
		m.quad(foot + Vector2(x - 6, -top - 6), foot + Vector2(x + 6, -top - 6), foot + Vector2(x + 6, 6), foot + Vector2(x - 6, 6), wood.lightened(0.18), wood.darkened(0.2))
	m.quad(foot + Vector2(-66, -top - 18), foot + Vector2(66, -top - 18), foot + Vector2(66, -top - 4), foot + Vector2(-66, -top - 4), wood.lightened(0.25), wood)
	# dock with the waiting lift keeper
	var dock: Vector2 = foot + Vector2(0, -lift.target * _step())
	if _shows_goal():
		m.quad(dock + Vector2(54, 0), dock + Vector2(200, 0), dock + Vector2(200, 15), dock + Vector2(54, 15), Pal.STONE.lightened(0.15), Pal.STONE_MID)
		m.quad(dock + Vector2(150, 15), dock + Vector2(184, 15), Vector2(dock.x + 184, foot.y + 20), Vector2(dock.x + 150, foot.y + 20), Pal.STONE_MID, Pal.STONE_DARK)
	else:
		dock = foot + Vector2(0, 26)
	Figure.paint(m, dock + Vector2(120, 2), "lift", _t * 2.0, false, -1.0, 1.0 if busy else 0.4, busy, 1.35)
	if lift.total > 0:
		var full: Vector2 = foot + Vector2(0, -lift.total * _step())
		m.line(full + Vector2(-46, 0), full + Vector2(74, 0), 4, Pal.TERRACOTTA)
		m.rounded(Rect2(full + Vector2(70, -17), Vector2(76, 34)), 10, Pal.PAPER, Pal.PAPER_LOW)
		_late.append(["100%", full + Vector2(108, 0), 24])
		var sign_: Vector2 = foot + Vector2(134, -160 if not busy else -300)
		if not busy:
			m.rounded(Rect2(sign_ - Vector2(62, 54), Vector2(124, 104)), 16, Pal.BRASS, Pal.BRASS_DARK)
			m.rounded(Rect2(sign_ - Vector2(58, 50), Vector2(116, 96)), 13, Pal.PAPER, Pal.PAPER_LOW)
			_card = [["c:" + MixPuzzle._percent(float(lift.target) / lift.total)], sign_ + Vector2(0, -10), 60]
	# platform and boat
	var h: float = lift.height(_played)
	var plate: Vector2 = foot + Vector2(0, -h * _step())
	m.line(foot + Vector2(0, -top), plate + Vector2(0, -52), 2.4, Pal.INK)
	Figure.boat(m, plate + Vector2(0, -4), 1.18, Pal.TERRACOTTA)
	m.quad(plate + Vector2(-46, 0), plate + Vector2(46, 0), plate + Vector2(46, 9), plate + Vector2(-46, 9), wood.lightened(0.3), wood)
	if busy:
		m.glow(plate + Vector2(20, -20), Vector2(130, 100), Color(1, 0.9, 0.5, 0.35))


func _paint_wheel(m: MeshPaint, texts: Array) -> void:
	var c := Vector2(-413, -120)
	if lift.turns_locked:
		var gears: Array = level()["gears"]
		for i in gears.size():
			var o: Vector2 = _gear_spot(i)
			var r: float = 19.0 + 15.0 * float(gears[i][0]) / float(gears[i][1])
			if i == gear:
				m.ellipse(o, Vector2(49, 49), Color("fff0a8"), Pal.BRASS)
			m.ellipse(o, Vector2(44, 44), Pal.PAPER, Pal.PAPER_LOW)
			Icons.gear(m, o, r * 0.78, 6 + i * 2, _t * 0.03, Pal.BRASS if i == gear else Pal.STONE_MID)
			if GameState.run != "story":
				texts.append(["%d : %d" % [gears[i][0], gears[i][1]], o + Vector2(0, 60), 22, Pal.PAPER])
			if gear < 0 and int(_t * 1.5) % gears.size() == i:
				m.arc(o, 48, 0, TAU, 3, Color("fff0a8"), 32)
	var turn: float = _angle
	m.glow(c + Vector2(6, 14), Vector2(140, 135), Color(0.05, 0, 0.1, 0.5))
	Icons.gear(m, c, 88, 12, turn, Pal.BRASS)
	if lift.turns_locked and gear >= 0:
		var g: Array = level()["gears"][gear]
		Icons.gear(m, c, 14.0 + 26.0 * float(g[0]) / float(g[1]), 8, turn, Pal.TERRACOTTA)
	var h: Vector2 = c + Vector2(cos(turn * TAU - PI * 0.5), sin(turn * TAU - PI * 0.5)) * 70
	m.line(c, h, 12, Color("6b4336"))
	m.ellipse(h, Vector2(14, 14), Pal.TERRACOTTA.lightened(0.3), Pal.TERRACOTTA)
	# turns to make, as beads that are used up
	var y: float = 122.0
	var n: int = lift.max_turns if not lift.turns_locked else lift.turns
	for i in n:
		var at := Vector2(-413 + (i - (n - 1) * 0.5) * 23.0, y)
		var used: bool = i < int(_played + 0.01)
		var on: bool = i < lift.turns
		m.ellipse(at, Vector2(9, 9), Pal.INK)
		m.ellipse(at, Vector2(7, 7), (Pal.WATER_LIGHT if used else Color("ffe9a0")) if on else Color(1, 1, 1, 0.12), (Pal.WATER if used else Pal.BRASS) if on else Color(1, 1, 1, 0.08))
	m.rounded(Rect2(-451, 176, 76, 58), 14, Pal.PAPER, Pal.PAPER_LOW)
	texts.append([str(lift.turns), Vector2(-413, 205), 38, Pal.INK])

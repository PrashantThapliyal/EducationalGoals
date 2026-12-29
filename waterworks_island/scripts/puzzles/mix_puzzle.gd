class_name MixPuzzle
extends PuzzleView
## Pour scoops of hot and cold (hold to keep pouring) until the bath is exactly as warm as the sample. A comparing stage
## asks which of two covered tubs is warmer before their colours are shown.

var mix := MixModel.new()
var kit: MixSet
var _shown: float = 0.0
var _color := Pal.COLD
var _streams: Array = []           # falling scoops: [is_hot, age]
var _touched := false
var _late: Array = []              # pictures drawn over the rest: [tokens, place, size]
var _holding: int = -1             # urn held down: 0 hot, 1 cold
var _hold_wait: float = 0.0
var _pair: Array = []              # comparing: the two mixtures
var _picked: int = -1
var _lift_lid: float = 0.0


func _tools() -> Array[String]:
	return ["reset", "undo", "hint"]


func _load_stage() -> void:
	kit = island.mixes[site["id"]]
	kit.visible = true
	_pair = level().get("compare", [])
	_picked = -1
	_lift_lid = 0.0
	mix = MixModel.new()
	if _pair.is_empty():
		mix.load_level(level())
	_streams.clear()
	_touched = false
	_shown = 0.0
	kit.compare(not _pair.is_empty())
	for k: String in _tools():
		_buttons[k].visible = _pair.is_empty()
	var o: Vector3 = kit.global_position
	var big: bool = kit.tub_r > 2.0
	if not _pair.is_empty():
		var z: float = kit.samples[0].position.z
		island.view(o + Vector3(0, 0.7, z), o + Vector3(0, 4.6, z + 6.6))
		_stand(Vector3(0, 0, z - 1.6), Vector3(0, 0, z + 4))
	else:
		island.view(o + (Vector3(-0.4, 0.5, 3.2) if big else Vector3(-0.8, 0.7, 0.4)), o + (Vector3(-0.4, 6.4, 14.2) if big else Vector3(-0.8, 5.0, 8.0)))
		_beside(true)
	_paint_kit()


func _leave() -> void:
	kit.give_back()
	if kit.tub_r < 2.0:
		kit.visible = false


func _stand(at: Vector3, look: Vector3) -> void:
	island.errand_pose = ""
	island.errand = kit.global_position + at
	island.errand_look = kit.global_position + look


func _beside(is_hot: bool) -> void:
	var u: Vector3 = kit.urns[0 if is_hot else 1].position
	_stand(u + Vector3(-1.0 if is_hot else 1.0, 0, 0.1), u)


func _tool_pressed(k: String) -> void:
	if busy:
		return
	match k:
		"reset":
			mix.reset()
			Sfx.drop(0.6)
		"undo":
			if mix.undo():
				Sfx.drop(0.7)
				_check()
		"hint":
			ask_hint(6.0)


func _tally_at() -> Vector2:
	return Vector2(size.x * 0.5, size.y - 60 - 34 * _rows())


func _rows() -> int:
	return maxi(1, int(ceil(maxi(mix.hot, mix.cold) / 5.0)))


func _drop_spot(is_hot: bool, i: int) -> Vector2:
	return _tally_at() + Vector2((-1.0 if is_hot else 1.0) * (26 + (i % 5) * 29), 22 + (i / 5) * 33)


## The middle of an urn on the screen, which is where to press.
func urn_at(is_hot: bool) -> Vector2:
	return px(kit.urns[0 if is_hot else 1].global_position + Vector3(0, 0.8, 0))


func sample_at(i: int) -> Vector2:
	return px(kit.samples[i].global_position + Vector3(0, 0.6, 0))


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed:
		_holding = -1
	if busy or not (e is InputEventMouseButton) or e.button_index != MOUSE_BUTTON_LEFT or not e.pressed:
		return
	if not _pair.is_empty():
		for i in 2:
			if _picked < 0 and e.position.distance_to(sample_at(i)) < metre(kit.samples[i].global_position) * 1.6:
				_choose(i)
		return
	for is_hot: bool in [true, false]:
		var u: Vector3 = kit.urns[0 if is_hot else 1].global_position
		var d: Vector2 = e.position - urn_at(is_hot)
		var k: float = metre(u)
		if absf(d.x) < k * 0.95 and absf(d.y) < k * 1.15:
			pour(is_hot)
			_holding = 0 if is_hot else 1
			_hold_wait = 0.32
			return
		for i in (mix.hot if is_hot else mix.cold):
			if e.position.distance_to(_drop_spot(is_hot, i)) < 16:
				if mix.take(is_hot):
					Sfx.drop(0.7)
					_check()
				return


## Which tub is warmer? Both covers come off whatever the answer: seeing it is what teaches.
func _choose(i: int) -> void:
	_picked = i
	Sfx.drop()
	create_tween().tween_property(self, "_lift_lid", 1.0, 0.9)
	await get_tree().create_timer(1.8).timeout
	if is_inside_tree():
		solved()


static func share(p: Array) -> float:
	return float(p[0]) / (float(p[0]) + float(p[1]))


func pour(is_hot: bool) -> void:
	_touched = true
	_beside(is_hot)
	if not mix.pour(is_hot):
		Sfx.nope()
		return
	_streams.append([is_hot, 0.0])
	Sfx.drop(0.95 if is_hot else 1.25)
	Sfx.note(mini(mix.total() / 2, 9), -22.0)
	_check()


func _check() -> void:
	if mix.is_solved():
		solved()


func _animate(delta: float) -> void:
	if _holding >= 0 and not busy:
		_hold_wait -= delta
		if _hold_wait <= 0.0:
			_hold_wait = 0.13
			pour(_holding == 0)
			if mix.total() >= mix.capacity:
				_holding = -1
	_shown = lerpf(_shown, float(mix.total()) / mix.capacity, 1.0 - exp(-delta * 6.0))
	if mix.total() > 0:
		_color = _color.lerp(Pal.mix(mix.warmth()), 1.0 - exp(-delta * 7.0))
	for s: Array in _streams:
		s[1] += delta
	_streams = _streams.filter(func(s: Array) -> bool: return s[1] < 0.5)
	Sfx.water_level(0.2 + (0.7 if not _streams.is_empty() else 0.0))
	_paint_kit()


func _paint_kit() -> void:
	if not _pair.is_empty():
		for i in 2:
			kit.color_sample(i, Color("8d9aa3").lerp(Pal.mix(share(_pair[i])), _lift_lid))
		return
	kit.color_sample(0, Pal.mix(mix.want_warmth()))
	kit.fill(_shown, _color)
	if island.people.has(site["id"]) and site["kind"] == "mix":
		var off: float = mix.warmth() - mix.want_warmth() if mix.total() > 0 else 0.0
		var who: Person = island.people[site["id"]]
		who.mood = 1.0 if mix.same_ratio() else 0.0
		who.pose = "cheer" if busy else ("shiver" if off < -0.01 else "")


func _paint_board() -> void:
	var m := MeshPaint.new()
	if not _pair.is_empty():
		_paint_pair(m)
	elif _reveal < 0.5:
		_paint_sample_card(m)
		for s: Array in _streams:
			var from: Vector3 = kit.lip(0 if s[0] else 1)
			var to: Vector3 = kit.surface(_shown) + Vector3((-1.0 if s[0] else 1.0) * kit.tub_r * 0.45, 0, kit.tub_r * 0.4)
			var col: Color = Pal.HOT if s[0] else Pal.COLD
			for i in 10:
				var k: float = clampf(s[1] / 0.5 * 1.5 - i * 0.055, 0.0, 1.0)
				if k > 0.0 and k < 1.0:
					var p: Vector2 = px(from.lerp(to, k) + Vector3(0, 2.6 * k * (1.0 - k), 0))
					m.ellipse(p, Vector2(12 - i, 12 - i), col.lightened(0.25), col)
		_paint_urn_cards(m)
		_paint_mood(m)
		_paint_tally(m)
		if not _touched and GameState.run == "story" and not busy:
			ghost_hand(m, urn_at(fmod(_t, 3.0) < 1.0) + Vector2(0, sin(_t * 6.0) * 6.0))
		if show_hint > 0.0 and level().get("percent", false) and mix.total() > 0:
			var c2: Vector2 = px(kit.surface(1.0)) + Vector2(0, -40)
			m.rounded(Rect2(c2 - Vector2(66, 50), Vector2(132, 100)), 16, Pal.PAPER, Pal.PAPER_LOW)
			_late.append([["c:" + _percent(mix.warmth())], c2 + Vector2(0, 1), 62])
	m.flush(_board)
	for a: Array in _late:
		Tokens.draw(_board, a[0], a[1], a[2])
	_late.clear()


func _drops(m: MeshPaint, at: Vector2, hot: int, cold: int) -> void:
	for row in 2:
		var n: int = hot if row == 0 else cold
		var gap: float = minf(30.0, 176.0 / n)
		for i in n:
			Icons.draw(m, "hot" if row == 0 else "cold", at + Vector2((i - (n - 1) * 0.5) * gap, -19 + 38 * row), minf(13.0, gap * 0.48))


func _card(m: MeshPaint, at: Vector2, s: Vector2) -> void:
	m.rounded(Rect2(at - s * 0.5, s).grow(4), 16, Pal.BRASS, Pal.BRASS_DARK)
	m.rounded(Rect2(at - s * 0.5, s), 13, Pal.PAPER, Pal.PAPER_LOW)


func _paint_pair(m: MeshPaint) -> void:
	for i in 2:
		var o: Vector2 = px(kit.samples[i].global_position) + Vector2(0, 92)
		if _reveal < 0.5:
			_card(m, o, Vector2(208, 92))
			_drops(m, o, _pair[i][0], _pair[i][1])
		if _picked < 0:
			var up: Vector2 = sample_at(i) + Vector2(0, -96 + 5 * sin(_t * 4.0 + i * PI))
			m.ellipse(up, Vector2(26, 26), Pal.BRASS)
			m.ellipse(up, Vector2(22, 22), Pal.PAPER, Pal.PAPER_LOW)
			Icons.draw(m, "hot", up, 13)
		elif i == _picked and _lift_lid >= 1.0:
			var right: bool = share(_pair[i]) > share(_pair[1 - i])
			Icons.draw(m, "heart" if right else "cold", sample_at(i) + Vector2(0, -96), 20 + 2 * sin(_t * 5.0), Pal.TERRACOTTA if right else Pal.COLD)


## The small tub is already right: its scoops, or its percentage, are on show.
func _paint_sample_card(m: MeshPaint) -> void:
	var o: Vector2 = px(kit.samples[0].global_position) + Vector2(0, 86)
	_card(m, o, Vector2(160, 92))
	if level().get("percent", false):
		_late.append([["c:" + _percent(mix.want_warmth())], o + Vector2(0, 1), 56])
	else:
		_drops(m, o, mix.want.x, mix.want.y)


static func _percent(value: float) -> String:
	var p: float = value * 100.0
	return str(int(round(p))) if absf(p - round(p)) < 0.05 else "%.1f" % p


func _paint_urn_cards(m: MeshPaint) -> void:
	for i in 2:
		var o: Vector2 = px(kit.urns[i].global_position + Vector3(0, 0.62, 0.55))
		var p: Vector2i = mix.pours[i]
		var n: int = p.x + p.y
		m.rounded(Rect2(o + Vector2(-n * 9 - 6, -15), Vector2(n * 18 + 12, 30)), 10, Pal.PAPER, Pal.PAPER_LOW)
		for j in n:
			Icons.draw(m, "hot" if j < p.x else "cold", o + Vector2((j - (n - 1) * 0.5) * 18, 0), 9)


## Too cold: shivering. Too hot: a hot drop. Just right: a heart.
func _paint_mood(m: MeshPaint) -> void:
	if not island.people.has(site["id"]) or site["kind"] != "mix" or mix.total() == 0:
		return
	var h: Vector2 = px((island.people[site["id"]] as Person).global_position + Vector3(0, 2.2, 0))
	if mix.same_ratio():
		Icons.draw(m, "heart", h, 17 + 2 * sin(_t * 5.0), Pal.TERRACOTTA)
		return
	m.poly([h + Vector2(-8, 18), h + Vector2(8, 18), h + Vector2(-4, 36)], Pal.PAPER_LOW)
	m.ellipse(h, Vector2(27, 25), Pal.PAPER, Pal.PAPER_LOW)
	Icons.draw(m, "hot" if mix.warmth() > mix.want_warmth() else "cold", h, 13 + 3 * sin(_t * 5.0))


func _paint_tally(m: MeshPaint) -> void:
	var o: Vector2 = _tally_at()
	var tray := Rect2(o + Vector2(-172, 0), Vector2(344, 12 + 34 * _rows()))
	m.rounded(tray.grow(4), 15, Pal.BRASS, Pal.BRASS_DARK)
	m.rounded(tray, 12, Pal.PAPER, Pal.PAPER_LOW)
	m.line(o + Vector2(0, 8), o + Vector2(0, 4 + 34 * _rows()), 2, Pal.STONE_MID)
	for i in mix.hot:
		Icons.draw(m, "hot", _drop_spot(true, i), 13)
	for i in mix.cold:
		Icons.draw(m, "cold", _drop_spot(false, i), 13)
	if show_hint > 0.0 and not level().get("percent", false):
		# ring the scoops in batches the size of the sample
		for i in int(ceil(maxf(float(mix.hot) / mix.want.x, float(mix.cold) / mix.want.y))):
			var c: Color = [Color("8c6ad6"), Color("2f9a6d"), Color("d94f7c"), Color("b8862a"), Color("3a6fc4"), Color("55304e")][i % 6]
			for j in range(i * mix.want.x, mini((i + 1) * mix.want.x, mix.hot)):
				m.arc(_drop_spot(true, j), 15, 0, TAU, 3, c)
			for j in range(i * mix.want.y, mini((i + 1) * mix.want.y, mix.cold)):
				m.arc(_drop_spot(false, j), 15, 0, TAU, 3, c)

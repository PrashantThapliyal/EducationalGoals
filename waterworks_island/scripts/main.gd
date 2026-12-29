extends Node
## Ties the sea chart, the island, the puzzles and the ending together.

const PUZZLES: Dictionary = {"channel": preload("res://scripts/puzzles/channel_puzzle.gd"), "garden": preload("res://scripts/puzzles/channel_puzzle.gd"),
	"mix": preload("res://scripts/puzzles/mix_puzzle.gd"), "lift": preload("res://scripts/puzzles/lift_puzzle.gd")}

var chart: SeaChart
var island: Island
var puzzle: PuzzleView
var journal: Journal
var levels: LevelCard
var map: IslandMap
var tale: Tale

var _ui: Control
var _home: Control
var _hud: Control
var _signs: Control
var _enter: IconButton
var _jump: IconButton
var _banner: Label
var _veil: ColorRect
var _found: Control
var _sounds: Array[IconButton] = []
var _t: float = 0.0
var _lesson_mark := Vector2.INF     # where she was, or how far the view had turned, when a first step was asked for
var _busy := false


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_ui = _full(layer)
	_build_home()
	_build_hud()
	_banner = _text(46, Pal.TITLE)
	var plate := StyleBoxFlat.new()  # names stay readable over bright scenery
	plate.bg_color = Color(0.05, 0.17, 0.25, 0.72)
	plate.set_corner_radius_all(30)
	plate.content_margin_left = 44
	plate.content_margin_right = 44
	plate.content_margin_top = 4
	plate.content_margin_bottom = 8
	_banner.add_theme_stylebox_override("normal", plate)
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = 96
	_banner.modulate.a = 0.0
	_ui.add_child(_banner)
	_veil = ColorRect.new()
	_veil.color = Color("d9ecea")
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.modulate.a = 0.0
	layer.add_child(_veil)
	open_chart()


func _full(parent: Node) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _text(size: int, font: Font) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Pal.PAPER)
	l.add_theme_color_override("font_shadow_color", Color(0.05, 0.12, 0.2, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _corner_button(parent: Control, kind: String, from_right: float, act: Callable) -> IconButton:
	var b: IconButton = IconButton.make(kind)
	parent.add_child(b)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -from_right - b.custom_minimum_size.x
	b.offset_right = -from_right
	b.offset_top = 22
	b.offset_bottom = 22 + b.custom_minimum_size.y
	b.pressed.connect(act)
	return b


func _toggle_sound() -> void:
	Sfx.muted = not Sfx.muted
	for b in _sounds:
		b.icon = "mute" if Sfx.muted else "sound"


# --- the sea chart, which is the home screen ---------------------------------------

func _build_home() -> void:
	_home = _full(_ui)
	_home.draw.connect(_draw_home)
	_sounds.append(_corner_button(_home, "sound", 24, _toggle_sound))


func open_chart() -> void:
	if island:
		island.queue_free()
		island = null
	chart = SeaChart.new()
	add_child(chart)
	chart.chosen.connect(choose_island)
	_home.visible = true
	_hud.visible = false


func _draw_home() -> void:
	if chart == null:
		return
	var m := MeshPaint.new()
	var s: Vector2 = _home.size
	m.quad(Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, 170), Vector2(0, 170), Color(0.06, 0.2, 0.3, 0.55), Color(0.06, 0.2, 0.3, 0.0), 0.0)
	var texts: Array = []
	for i: Dictionary in GameState.islands:
		var id: String = i["id"]
		var o: Vector2 = chart.camera.unproject_position(chart.place(id) + Vector3(0, 0, 3.4))
		var open: bool = GameState.unlocked(id)
		var here: bool = open and i["ready"]
		var w: float = Pal.TITLE.get_string_size(i["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 30
		if here:
			w += 6.0 + 4.0 * sin(_t * 3.0)
		m.rounded(Rect2(o - Vector2(w * 0.5 + 2, 18), Vector2(w + 4, 36)), 14, Pal.BRASS if here else Color(Pal.STONE_MID, 0.8))
		m.rounded(Rect2(o - Vector2(w * 0.5, 16), Vector2(w, 32)), 13, Pal.PAPER if here else Color("e5e4da"), Pal.PAPER_LOW if here else Color("cfd2cb"))
		texts.append([Pal.TITLE, i["name"], o, 21, Pal.INK if here else Pal.STONE_DARK])
		texts.append([Pal.BODY, i["theme"], o + Vector2(0, 29), 19, Pal.PAPER])
		var top: Vector2 = chart.camera.unproject_position(chart.place(id) + Vector3(0, 1.9, 0))
		if not open:
			m.ellipse(top, Vector2(23, 23), Color(Pal.PAPER, 0.95), Pal.PAPER_LOW)
			Icons.draw(m, "lock", top, 13, Pal.STONE_DARK)
		elif GameState.finished(id):
			for k in 4:  # a pennant for each level completed
				var p: Vector2 = o + Vector2((k - 1.5) * 26, 56)
				var done: bool = GameState.run_done(GameState.LEVELS[k])
				m.ellipse(p, Vector2(10, 10), Color(0.05, 0.2, 0.3, 0.55))
				m.ellipse(p, Vector2(8, 8), Color(LevelCard.COLORS[GameState.LEVELS[k]] as String) if done else Color(1, 1, 1, 0.3))
	m.flush(_home)
	for a: Array in texts:
		Pal.centered(_home, a[0], a[1], a[2] + Vector2(0, 1.5), a[3], Color(0.03, 0.15, 0.22, 0.6) if a[4] == Pal.PAPER else Color(1, 1, 1, 0.0))
		Pal.centered(_home, a[0], a[1], a[2], a[3], a[4])
	Pal.centered(_home, Pal.TITLE, "The Atlas of Patterns", Vector2(s.x * 0.5, 62), 54, Pal.PAPER)


func choose_island(id: String) -> void:
	if _busy or levels:
		return
	if not GameState.unlocked(id):
		Sfx.nope()
		return
	for i: Dictionary in GameState.islands:
		if i["id"] == id:
			if not i["ready"]:
				Sfx.nope()
				say("%s is still being built" % i["name"])
			elif GameState.finished(id):
				levels = LevelCard.new()
				levels.title = i["name"]
				_ui.add_child(levels)
				levels.closed.connect(_close_levels)
				levels.picked.connect(func(which: String) -> void:
					_close_levels()
					sail(id, which))
			else:
				sail(id, "story")


func _close_levels() -> void:
	levels.queue_free()
	levels = null


func sail(id: String, which: String) -> void:
	_busy = true
	GameState.start_run(which)
	Sfx.fanfare()
	_home.visible = false
	await chart.sail(id)
	await _fade(1.0)
	chart.queue_free()
	chart = null
	island = Island.new()
	add_child(island)
	move_child(island, 0)
	island.site_entered.connect(open_site)
	island.item_found.connect(func(_i: String) -> void:
		Sfx.fanfare()
		_look_ahead())
	island.carving_found.connect(_on_carving)
	_fade(0.0)
	await island.arrive()
	_busy = false
	if not GameState.finished() and GameState.untold("intro"):
		await tell(GameState.story["intro"])
		island.face_way()
	_hud.visible = true
	island.active = true


func go_home() -> void:
	if _busy or island == null:
		return
	_busy = true
	_hud.visible = false
	island.active = false
	if island.near_site == "boat":
		await island.depart()
	await _fade(1.0)
	open_chart()
	await _fade(0.0)
	_busy = false


func _fade(to: float) -> void:
	var tw := create_tween()
	tw.tween_property(_veil, "modulate:a", to, 0.6)
	await tw.finished


# --- on the island --------------------------------------------------------------------

func _build_hud() -> void:
	_hud = _full(_ui)
	_hud.visible = false
	var book: IconButton = IconButton.make("book", 30)
	book.position = Vector2(24, 22)
	book.pressed.connect(open_journal)
	_hud.add_child(book)
	var chart_button: IconButton = IconButton.make("map", 30)
	chart_button.position = Vector2(96, 22)
	chart_button.pressed.connect(open_map)
	_hud.add_child(chart_button)
	_sounds.append(_corner_button(_hud, "sound", 24, _toggle_sound))
	_corner_button(_hud, "sail", 92, go_home)
	_signs = _full(_hud)
	_signs.draw.connect(_draw_signs)
	_enter = IconButton.make("play", 34)
	_enter.pressed.connect(func() -> void: island.enter_near())
	_hud.add_child(_enter)
	_jump = IconButton.make("jump", 40)
	_hud.add_child(_jump)
	_jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_jump.offset_left = -120
	_jump.offset_top = -120
	_jump.offset_right = -40
	_jump.offset_bottom = -40
	_jump.visible = DisplayServer.is_touchscreen_available()
	_jump.went_down.connect(func() -> void: island.jump())
	var bag := Control.new()
	bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag.draw.connect(func() -> void:
		var m := MeshPaint.new()
		for i in GameState.items.size():
			var c := Vector2(198 + i * 58, 52)
			m.glow(c + Vector2(0, 5), Vector2(32, 30), Color(0.1, 0, 0.1, 0.4))
			m.rounded(Rect2(c - Vector2(24, 24), Vector2(48, 48)), 12, Pal.PAPER, Pal.PAPER_LOW)
			Icons.draw(m, GameState.items[i], c, 15)
		m.flush(bag))
	GameState.changed.connect(bag.queue_redraw)
	_hud.add_child(bag)


func _process(delta: float) -> void:
	_t += delta
	if chart:
		_home.queue_redraw()
	if island == null:
		Sfx.water_level(0.35)
		return
	var free: bool = island.active and island.near_site != "" and (island.near_site != "boat" or GameState.restored("spring"))
	_enter.visible = free
	_signs.queue_redraw()
	if free:
		_enter.icon = "sail" if island.near_site == "boat" else ("lock" if GameState.locked_by(island.near_site) != "" else "play")
		var p: Vector2 = island.on_screen(island.player.position + Vector3(0, 2.15, 0))
		if p.is_finite():
			_enter.position = p + Vector2(-34, -76 + sin(_t * 3.0) * 4.0)
	_teach()
	island.jump_held = Input.is_physical_key_pressed(KEY_SPACE) or _jump._down
	if puzzle == null:
		var wet: float = 0.0
		for id: String in island.bloom:
			wet = maxf(wet, island.bloom[id] * clampf(1.0 - island.pos.distance_to(island.site_at[id]) / 24.0, 0.0, 1.0))
		Sfx.water_level(0.12 + wet * 0.5)


## The first steps, one at a time. Each is done by doing it.
func _teach() -> void:
	var n: int = GameState.lesson
	if n >= 6 or GameState.run != "story" or not island.active:
		return
	if _lesson_mark == Vector2.INF:
		_lesson_mark = island.pos if n == 0 else Vector2(island.turned, 0)
	var learned: bool = false
	match n:
		0: learned = island.pos.distance_to(_lesson_mark) > 3.0
		1: learned = island.turned - _lesson_mark.x > 0.4
		2: learned = island._vy > 0.0 and not island._grounded
	if n < 4 and GameState.items.has("trowel"):
		n = 3
		learned = true
	if GameState.done("spring") > 0:
		n = 5
		learned = true
	if learned:
		_learned(n)


func _learned(n: int) -> void:
	if GameState.lesson > n:
		return
	GameState.lesson = n + 1
	GameState.save()
	_lesson_mark = Vector2.INF
	Sfx.note(n + 3, -8.0)


## What to do next, where it is, and the first steps; and thought bubbles over people who are near.
func _draw_signs() -> void:
	if island == null or not island.active:
		return
	var m := MeshPaint.new()
	var view := Rect2(Vector2.ZERO, _signs.size)
	var texts: Array = []
	_draw_goal(m, texts)
	if GameState.lesson < 6 and GameState.run == "story":
		var words: String = GameState.story["lessons"][GameState.lesson][1 if DisplayServer.is_touchscreen_available() else 0]
		var c := Vector2(view.size.x * 0.5, view.size.y - 62)
		var w: float = Pal.BODY.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 64
		m.rounded(Rect2(c - Vector2(w * 0.5 + 3, 33), Vector2(w + 6, 66)), 24, Pal.BRASS, Pal.BRASS_DARK)
		m.rounded(Rect2(c - Vector2(w * 0.5, 30), Vector2(w, 60)), 22, Pal.PAPER, Pal.PAPER_LOW)
		texts.append([Pal.BODY, words, c + Vector2(0, -6), 28, Pal.INK])
		for i in 6:
			m.ellipse(c + Vector2((i - 2.5) * 16, 19), Vector2(4, 4), Pal.WATER_DARK if i < GameState.lesson else (Pal.TERRACOTTA if i == GameState.lesson else Pal.STONE_MID))
	for id: String in island.people:
		var lock: String = GameState.locked_by(id)
		var mended: bool = GameState.restored(id)
		var who: Person = island.people[id]
		var far: float = who.position.distance_to(island.player.position)
		if lock == "site" or far > 11.0 or (mended and far > 6.0):
			continue
		var at: Vector2 = island.on_screen(who.position + Vector3(0, 2.05, 0))
		if at.is_finite() and view.grow(-20).has_point(at):
			Figure.bubble(m, at + Vector2(0, -20), "heart" if mended else (GameState.sites[id]["item"] if lock == "item" else "drop"), _t)
	m.flush(_signs)
	for t: Array in texts:
		Pal.centered(_signs, t[0], t[1], t[2], t[3], t[4])


## The task at the top, and a marker over its place that waits at the edge of the screen when it is out of view.
func _draw_goal(m: MeshPaint, texts: Array) -> void:
	var goal: String = GameState.next_goal()
	var words: Array = GameState.story["goals"][goal]
	var w: float = maxf(Pal.TITLE.get_string_size(words[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x, Pal.BODY.get_string_size(words[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x) + 52
	var c := Vector2(_signs.size.x * 0.5, 54)
	m.rounded(Rect2(c - Vector2(w * 0.5, 36), Vector2(w, 72)), 22, Color(0.05, 0.17, 0.25, 0.8))
	texts.append([Pal.TITLE, words[0], c + Vector2(0, -12), 27, Pal.PAPER])
	texts.append([Pal.BODY, words[1], c + Vector2(0, 17), 21, Pal.WATER_LIGHT])
	if goal == "":
		return
	var far: float = island.pos.distance_to(island.goal_spot(goal))
	if far < 6.0:
		return
	var p: Vector3 = island.above(goal, 1.6 if island.items.has(goal) else 4.0)
	var room := Rect2(70, 130, _signs.size.x - 140, _signs.size.y - 260)
	var mid: Vector2 = room.get_center()
	var at: Vector2 = island.on_screen(p)
	var out: bool = not at.is_finite() or not room.has_point(at)
	if out:
		var v: Vector3 = island.camera.global_transform.affine_inverse() * p
		var d := Vector2(v.x, -v.y if v.z < 0.0 else absf(v.y) + 0.5 * v.z).normalized()
		at = mid + d * minf(room.size.x * 0.5 / maxf(absf(d.x), 0.001), room.size.y * 0.5 / maxf(absf(d.y), 0.001))
		var tip: Vector2 = at + d * 42
		m.poly([tip, at + d * 24 + d.orthogonal() * 15, at + d * 24 - d.orthogonal() * 15], Color("1b74b0"))
	else:
		at.y += sin(_t * 3.0) * 4.0
		m.poly([at + Vector2(-9, 22), at + Vector2(9, 22), at + Vector2(0, 38)], Color("1b74b0"))
	m.ellipse(at, Vector2(27, 27), Color("1b74b0"))
	m.ellipse(at, Vector2(23, 23), Pal.PAPER, Pal.PAPER_LOW)
	Icons.draw(m, goal if island.items.has(goal) else "drop", at, 14)
	var tag: Vector2 = at + Vector2(0, -42 if not out or at.y > mid.y else 46)
	if out and absf(at.x - mid.x) > room.size.x * 0.49:
		tag = at + Vector2(0, -42)
	m.rounded(Rect2(tag - Vector2(30, 13), Vector2(60, 26)), 12, Color(0.05, 0.17, 0.25, 0.8))
	texts.append([Pal.BODY, "%d m" % roundi(far), tag, 19, Pal.PAPER])


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if tale:
			if e.keycode == KEY_ESCAPE:
				tale.over.emit()
			elif e.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
				tale.next()
		elif e.keycode == KEY_ESCAPE:
			if journal:
				close_journal()
			elif map:
				close_map()
			elif levels:
				_close_levels()
			elif puzzle and not puzzle.busy:
				_close_puzzle()
		elif e.keycode == KEY_M and map:
			close_map()
		elif island and island.active:
			if e.keycode in [KEY_E, KEY_ENTER]:
				island.enter_near()
			elif e.keycode == KEY_M:
				open_map()
			elif e.keycode == KEY_SPACE:
				island.jump()
	elif chart and not _busy and not levels:
		chart.handle(e)
	elif island and island.active:
		island.handle(e)


func say(text: String) -> void:
	_banner.text = text
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.4)
	tw.tween_interval(1.8)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.8)


## A carved stone shows its pattern for a moment; it can be read again in the atlas.
func _on_carving(i: int) -> void:
	Sfx.fanfare()
	if _found:
		_found.queue_free()
	_found = _full(_hud)
	var line: Array = GameState.carved[i]
	_found.draw.connect(func() -> void:
		var m := MeshPaint.new()
		var w: float = Tokens.total_width(line, 60) + 70
		var c := Vector2(_found.size.x * 0.5, _found.size.y - 175)
		m.glow(c + Vector2(0, 8), Vector2(w * 0.7, 120), Color(0.05, 0.02, 0.1, 0.5))
		m.rounded(Rect2(c - Vector2(w * 0.5 + 5, 71), Vector2(w + 10, 142)), 22, Pal.STONE_MID, Pal.STONE_DARK)
		m.rounded(Rect2(c - Vector2(w * 0.5, 66), Vector2(w, 132)), 18, Pal.PAPER, Pal.PAPER_LOW)
		m.flush(_found)
		Tokens.draw(_found, line, c + Vector2(0, -4), 60))
	_found.modulate.a = 0.0
	var card: Control = _found
	var tw: Tween = card.create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.35)
	tw.tween_interval(4.5)
	tw.tween_property(card, "modulate:a", 0.0, 0.7)


func open_site(id: String) -> void:
	if id == "boat":
		go_home()
		return
	if GameState.locked_by(id) != "":
		Sfx.nope()
		say(GameState.why_locked(id))
		return
	if id == "spring":
		_learned(5)
	if GameState.story["places"].has(id) and GameState.untold(id):
		await tell(_said_by(id, GameState.story["places"][id]["ask"]))
	var data: Dictionary = GameState.sites[id]
	var list: Array = GameState.stages(id)
	_work_on(id, data, list, GameState.done(id) if GameState.done(id) < list.size() else 0, not GameState.restored(id))


func _work_on(id: String, data: Dictionary, list: Array, stage: int, first_time: bool) -> void:
	puzzle = PUZZLES[list[stage].get("kind", data["kind"]) if not list.is_empty() else data["kind"]].new()
	puzzle.island = island
	puzzle.setup(data, stage, list)
	puzzle.stage_done.connect(func(s: int) -> void: GameState.finish_stage(id, s))
	puzzle.closed.connect(_close_puzzle)
	puzzle.finished.connect(func() -> void:
		_close_puzzle()
		if first_time:
			_mend(id))
	island.active = false
	puzzle.handed_on.connect(func(next: int) -> void:
		var old: PuzzleView = puzzle
		_ui.remove_child(old)
		old.queue_free()
		_work_on(id, data, list, next, first_time))
	_hud.visible = false
	puzzle.modulate.a = 0.0
	_ui.add_child(puzzle)
	create_tween().tween_property(puzzle, "modulate:a", 1.0, 0.45)


func _close_puzzle() -> void:
	_ui.remove_child(puzzle)
	puzzle.queue_free()
	puzzle = null
	island.errand = Vector3.INF
	island.carrier = null
	_hud.visible = true
	island.player.pose = ""
	island.active = true
	island.release_view()


func _mend(id: String) -> void:
	island.active = false
	_hud.visible = false
	say(GameState.sites[id]["name"])
	await island.restore(id)
	if GameState.untold(id + " mended"):
		await tell(_said_by(id, [GameState.story["places"][id]["thanks"]]))
		island.release_view()
	if GameState.all_restored():
		await _ending()
	else:
		await island.show_goal()
	_hud.visible = true
	island.active = true


## A pause to look at what comes next.
func _look_ahead() -> void:
	island.active = false
	_hud.visible = false
	await island.show_goal()
	_hud.visible = true
	island.active = true


func _said_by(id: String, words: Array) -> Array:
	return words.map(func(w: String) -> Dictionary: return {"who": id, "name": GameState.story["places"][id]["name"], "text": w, "look": id + " keeper"})


## People tell the story, and the view goes to what they talk about.
func tell(lines: Array) -> void:
	island.active = false
	_hud.visible = false
	tale = Tale.new()
	tale.lines = lines
	tale.turned.connect(func(line: Dictionary) -> void:
		var look: String = line["look"]
		if look == "isle":
			island.view(Vector3(-6, 2, 4), Vector3(34, 42, 86))
		elif look == "guide":
			island.face(island.guide)
		elif look.ends_with(" keeper"):
			island.face(island.people[look.trim_suffix(" keeper")])
		else:
			island.focus(GameState.next_goal() if look == "goal" else look))
	_ui.add_child(tale)
	await tale.over
	tale.queue_free()
	tale = null


func open_map() -> void:
	_learned(4)
	map = IslandMap.new()
	map.island = island
	map.closed.connect(close_map)
	map.picked.connect(_go_from_map)
	map.sea_chart.connect(func() -> void:
		close_map()
		go_home())
	island.active = false
	_hud.visible = false
	_ui.add_child(map)


func close_map() -> void:
	map.queue_free()
	map = null
	_hud.visible = true
	island.active = true


func _go_from_map(id: String) -> void:
	if id != "boat" and GameState.sites.has(id) and GameState.locked_by(id) != "":
		Sfx.nope()
		return
	close_map()
	if id == "boat":
		island.walk_to(island.site_at["boat"])
	elif GameState.sites.has(id):
		island.visit(id)
	else:
		island.walk_to(island.items[id])


func _ending() -> void:
	var from := Vector3(34, 42, 86)
	island.view(Vector3(-6, 2, 4), from)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: island.dusk = k, 0.0, 1.0, 4.0)
	await tw.finished
	island.light_beam()
	Sfx.fanfare()
	say("The island is awake")
	await get_tree().create_timer(5.0).timeout
	if GameState.run == "story":
		say("Easy, normal, hard and extreme are now open")
	await get_tree().create_timer(4.0).timeout
	var day := create_tween()
	day.tween_method(func(k: float) -> void: island.dusk = k, 1.0, 0.0, 3.0)
	await day.finished
	island.yaw = atan2(island.pos.x, island.pos.y)  # look back over the island
	island.release_view()


func open_journal() -> void:
	journal = Journal.new()
	journal.closed.connect(close_journal)
	island.active = false
	_hud.visible = false
	_ui.add_child(journal)


func close_journal() -> void:
	journal.queue_free()
	journal = null
	_hud.visible = true
	island.active = true

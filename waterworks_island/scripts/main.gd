extends Node
## Ties the sea chart, the island, the puzzles and the ending together.

const PUZZLES: Dictionary = {"channel": preload("res://scripts/puzzles/channel_puzzle.gd"), "garden": preload("res://scripts/puzzles/channel_puzzle.gd"),
	"mix": preload("res://scripts/puzzles/mix_puzzle.gd"), "lift": preload("res://scripts/puzzles/lift_puzzle.gd")}

var chart: SeaChart
var island: Island
var puzzle: PuzzleView
var journal: Journal
var levels: LevelCard

var _ui: Control
var _home: Control
var _hud: Control
var _signs: Control
var _enter: IconButton
var _jump: IconButton
var _banner: Label
var _keys: Label
var _veil: ColorRect
var _found: Control
var _sounds: Array[IconButton] = []
var _t: float = 0.0
var _busy := false


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_ui = _full(layer)
	_build_home()
	_build_hud()
	_banner = _text(46, Pal.TITLE)
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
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
	var first: bool = not GameState.started or GameState.run != which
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
	island.item_found.connect(func(_i: String) -> void: Sfx.fanfare())
	island.carving_found.connect(_on_carving)
	_fade(0.0)
	await island.arrive()
	_hud.visible = true
	island.active = true
	_busy = false
	if first and which == "story":
		_show_keys()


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
	_jump.pressed.connect(func() -> void: island.jump())
	var bag := Control.new()
	bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag.draw.connect(func() -> void:
		var m := MeshPaint.new()
		for i in GameState.items.size():
			var c := Vector2(126 + i * 58, 52)
			m.glow(c + Vector2(0, 5), Vector2(32, 30), Color(0.1, 0, 0.1, 0.4))
			m.rounded(Rect2(c - Vector2(24, 24), Vector2(48, 48)), 12, Pal.PAPER, Pal.PAPER_LOW)
			Icons.draw(m, GameState.items[i], c, 15)
		m.flush(bag))
	GameState.changed.connect(bag.queue_redraw)
	_hud.add_child(bag)
	_keys = _text(25, Pal.BODY)
	_keys.text = "Click to walk, or use W A S D        Drag to look around        Space to jump"
	if DisplayServer.is_touchscreen_available():
		_keys.text = "Tap to walk        Drag to look around"
	_keys.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_keys.offset_top = -64
	_keys.modulate.a = 0.0
	_hud.add_child(_keys)


func _show_keys() -> void:
	var tw := create_tween()
	tw.tween_property(_keys, "modulate:a", 1.0, 0.5)
	tw.tween_interval(9.0)
	tw.tween_property(_keys, "modulate:a", 0.0, 1.0)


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
	if puzzle == null:
		var wet: float = 0.0
		for id: String in island.bloom:
			wet = maxf(wet, island.bloom[id] * clampf(1.0 - island.pos.distance_to(island.site_at[id]) / 24.0, 0.0, 1.0))
		Sfx.water_level(0.12 + wet * 0.5)


## Thought bubbles over people, and pointers at the screen edge toward anything to do next.
func _draw_signs() -> void:
	if island == null or not island.active:
		return
	var m := MeshPaint.new()
	var view := Rect2(Vector2.ZERO, _signs.size)
	var room: Rect2 = view.grow(-46)
	for id: String in island.people:
		var lock: String = GameState.locked_by(id)
		var mended: bool = GameState.restored(id)
		var who: Person = island.people[id]
		var far: float = who.position.distance_to(island.player.position)
		if lock == "site" or far > 26.0 or (mended and far > 6.0):
			continue
		var at: Vector2 = island.on_screen(who.position + Vector3(0, 2.05, 0))
		if at.is_finite() and view.grow(-20).has_point(at):
			Figure.bubble(m, at + Vector2(0, -20), "heart" if mended else (GameState.sites[id]["item"] if lock == "item" else "drop"), _t)
	for id: String in GameState.sites:
		var lock: String = GameState.locked_by(id)
		if lock == "site" or GameState.stages(id).is_empty() or GameState.restored(id):
			continue
		var icon: String = GameState.sites[id]["item"] if lock == "item" else "drop"
		var goal: Vector3 = island.above(icon if lock == "item" else id, 2.4)
		var p: Vector2 = island.on_screen(goal)
		var ahead: bool = p.is_finite()
		if not ahead:
			p = view.get_center() - (island.camera.unproject_position(goal) - view.get_center()).normalized() * 3000.0
			p.y = maxf(p.y, view.size.y * 0.75)
		var steps: float = Vector2(goal.x, goal.z).distance_to(island.pos)
		if ahead and view.grow(-20).has_point(p) and steps < 20.0:
			continue
		var edge: Vector2 = p.clamp(room.position, room.end)
		if edge.y < 110 and (edge.x < 330 or edge.x > view.size.x - 180):
			edge.y = 118
		var d: Vector2 = p - edge
		var shrink: float = 0.85 if d.length() < 1.0 else 1.0
		m.glow(edge + Vector2(0, 4), Vector2(34, 32) * shrink, Color(0.1, 0, 0.15, 0.4))
		var way: Vector2 = Vector2.DOWN if d.length() < 1.0 else d.normalized()
		m.poly([edge + way * 36 * shrink, edge + way.orthogonal() * 13 + way * 16, edge - way.orthogonal() * 13 + way * 16], Pal.BRASS)
		m.ellipse(edge, Vector2(23, 23) * shrink, Pal.BRASS)
		m.ellipse(edge, Vector2(20, 20) * shrink, Pal.PAPER, Pal.PAPER_LOW)
		Icons.draw(m, icon, edge, 11 * shrink)
	m.flush(_signs)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			if journal:
				close_journal()
			elif levels:
				_close_levels()
			elif puzzle and not puzzle.busy:
				_close_puzzle()
		elif island and island.active:
			if e.keycode in [KEY_E, KEY_ENTER]:
				island.enter_near()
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
		return
	var data: Dictionary = GameState.sites[id]
	var list: Array = GameState.stages(id)
	puzzle = PUZZLES[data["kind"]].new()
	puzzle.setup(data, GameState.done(id) if GameState.done(id) < list.size() else 0, list)
	var first_time: bool = not GameState.restored(id)
	puzzle.stage_done.connect(func(s: int) -> void: GameState.finish_stage(id, s))
	puzzle.closed.connect(_close_puzzle)
	puzzle.finished.connect(func() -> void:
		_close_puzzle()
		if first_time:
			_mend(id))
	island.active = false
	island.player.pose = "kneel"
	island.focus(id)
	_hud.visible = false
	puzzle.modulate.a = 0.0
	_ui.add_child(puzzle)
	create_tween().tween_property(puzzle, "modulate:a", 1.0, 0.45)


func _close_puzzle() -> void:
	puzzle.queue_free()
	puzzle = null
	_hud.visible = true
	island.player.pose = ""
	island.active = true
	island.release_view()


func _mend(id: String) -> void:
	island.active = false
	_hud.visible = false
	say(GameState.sites[id]["name"])
	await island.restore(id)
	if GameState.all_restored():
		await _ending()
	_hud.visible = true
	island.active = true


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

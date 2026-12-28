extends Node
## Ties the title, the island, the puzzles and the ending together.

const PUZZLES: Dictionary = {"channel": preload("res://scripts/puzzles/channel_puzzle.gd"), "garden": preload("res://scripts/puzzles/channel_puzzle.gd"),
	"mix": preload("res://scripts/puzzles/mix_puzzle.gd"), "lift": preload("res://scripts/puzzles/lift_puzzle.gd")}

var island: Island
var puzzle: PuzzleView
var journal: Journal
var on_title := true

var _light: ColorRect
var _ui: Control
var _hud: Control
var _title: Control
var _enter: IconButton
var _signs: Control
var _banner: Label
var _t: float = 0.0


func _ready() -> void:
	_build_island()
	var light_layer := CanvasLayer.new()
	add_child(light_layer)
	_light = ColorRect.new()
	_light.set_anchors_preset(Control.PRESET_FULL_RECT)
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/light.gdshader")
	_light.material = mat
	light_layer.add_child(_light)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	_build_hud()
	_build_title()


func _build_island() -> void:
	island = Island.new()
	add_child(island)
	move_child(island, 0)
	island.active = false
	island.site_entered.connect(open_site)
	island.item_found.connect(_on_item)


func _build_hud() -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.visible = false
	_ui.add_child(_hud)
	var book: IconButton = IconButton.make("book", 30)
	book.position = Vector2(24, 22)
	book.pressed.connect(open_journal)
	_hud.add_child(book)
	var sound: IconButton = IconButton.make("sound")
	sound.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	sound.position += Vector2(-78, 22)
	sound.pressed.connect(func() -> void:
		Sfx.muted = not Sfx.muted
		sound.icon = "mute" if Sfx.muted else "sound")
	_hud.add_child(sound)
	_signs = Control.new()
	_signs.set_anchors_preset(Control.PRESET_FULL_RECT)
	_signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_signs.draw.connect(_draw_signs)
	_hud.add_child(_signs)
	_enter = IconButton.make("play", 34)
	_enter.pressed.connect(func() -> void: island.enter_near())
	_hud.add_child(_enter)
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
	_banner = Label.new()
	_banner.add_theme_font_override("font", Pal.TITLE)
	_banner.add_theme_font_size_override("font_size", 46)
	_banner.add_theme_color_override("font_color", Pal.PAPER)
	_banner.add_theme_color_override("font_shadow_color", Color(0.1, 0.02, 0.15, 0.7))
	_banner.add_theme_constant_override("shadow_offset_y", 3)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 96
	_banner.modulate.a = 0.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_banner)


func _build_title() -> void:
	_title = Control.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_title)
	_title.draw.connect(func() -> void:
		var m := MeshPaint.new()
		var s: Vector2 = _title.size
		m.quad(Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, s.y * 0.62), Vector2(0, s.y * 0.62), Color(0.09, 0.05, 0.2, 0.72), Color(0.09, 0.05, 0.2, 0.0), 0.0)
		m.flush(_title)
		Pal.centered(_title, Pal.TITLE, "Waterworks Island", Vector2(s.x * 0.5, 150), 92, Pal.PAPER))
	_title.resized.connect(_title.queue_redraw)
	var go: IconButton = IconButton.make("play", 56)
	_title.add_child(go)
	go.pressed.connect(start_game)
	var again: IconButton = IconButton.make("reset", 27)
	_title.add_child(again)
	again.visible = GameState.has_progress()
	again.pressed.connect(func() -> void:
		GameState.reset()
		island.queue_free()
		_build_island()
		start_game())
	var place := func() -> void:
		go.position = Vector2(_title.size.x * 0.5 - 56, _title.size.y - 170)
		again.position = go.position + Vector2(136, 29)
	_title.resized.connect(place)
	place.call()


func start_game() -> void:
	on_title = false
	_title.visible = false
	_hud.visible = true
	island.active = true


func _process(delta: float) -> void:
	_t += delta
	var free: bool = island.active and island.near_site != ""
	_enter.visible = free
	_signs.queue_redraw()
	if free:
		var p: Vector2 = island.get_viewport_transform() * (island.site_position(island.near_site) + Vector2(0, 42))
		_enter.position = p + Vector2(-34, sin(_t * 3.0) * 4.0)
	if puzzle == null:
		var wet: float = 0.0
		for id: String in island.site_at:
			wet = maxf(wet, island.bloom[id] * clampf(1.0 - island.pos.distance_to(island.site_at[id]) / 9.0, 0.0, 1.0))
		Sfx.water_level(0.1 + wet * 0.5)


## Small pointers at the screen edge toward anything the player could do next.
func _draw_signs() -> void:
	var m := MeshPaint.new()
	var view := Rect2(Vector2.ZERO, _signs.size)
	var room: Rect2 = view.grow(-46)
	for id: String in island.site_at:
		var lock: String = GameState.locked_by(id)
		if lock == "site" or GameState.stages(id).is_empty() or GameState.restored(id):
			continue
		var icon: String = GameState.sites[id]["item"] if lock == "item" else "drop"
		var at: Vector2 = island._items[icon] if lock == "item" else island.site_at[id]
		var p: Vector2 = island.get_viewport_transform() * Iso.at(at.x, at.y, island.height_at(at) + 1.5)
		if view.grow(-20).has_point(p):
			continue
		var edge: Vector2 = p.clamp(room.position, room.end)
		if edge.y < 110 and (edge.x < 330 or edge.x > view.size.x - 110):
			edge.y = 118
		var d: Vector2 = (p - edge).normalized()
		m.glow(edge + Vector2(0, 4), Vector2(34, 32), Color(0.1, 0, 0.15, 0.4))
		m.poly([edge + d * 36, edge + d.orthogonal() * 13 + d * 16, edge - d.orthogonal() * 13 + d * 16], Pal.BRASS)
		m.ellipse(edge, Vector2(23, 23), Pal.BRASS)
		m.ellipse(edge, Vector2(20, 20), Pal.PAPER, Pal.PAPER_LOW)
		Icons.draw(m, icon, edge, 11)
	m.flush(_signs)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			if journal:
				close_journal()
			elif puzzle and not puzzle.busy:
				_close_puzzle()
		elif e.keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
			if on_title:
				start_game()
			elif island.active:
				island.enter_near()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and island.active:
		island.click(island.get_viewport_transform().affine_inverse() * e.position)


func say(text: String) -> void:
	_banner.text = text
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.4)
	tw.tween_interval(1.8)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.8)


func _on_item(_id: String) -> void:
	Sfx.fanfare()


func open_site(id: String) -> void:
	if GameState.locked_by(id) != "":
		Sfx.nope()
		return
	var data: Dictionary = GameState.sites[id]
	puzzle = PUZZLES[data["kind"]].new()
	var n: int = GameState.stages(id).size()
	puzzle.setup(data, GameState.done(id) if GameState.done(id) < n else 0)
	var first_time: bool = not GameState.restored(id)
	puzzle.stage_done.connect(func(s: int) -> void: GameState.finish_stage(id, s))
	puzzle.closed.connect(_close_puzzle)
	puzzle.finished.connect(func() -> void:
		_close_puzzle()
		if first_time:
			_mend(id))
	island.active = false
	_hud.visible = false
	puzzle.modulate.a = 0.0
	_ui.add_child(puzzle)
	create_tween().tween_property(puzzle, "modulate:a", 1.0, 0.3)


func _close_puzzle() -> void:
	puzzle.queue_free()
	puzzle = null
	_hud.visible = true
	island.active = true


func _mend(id: String) -> void:
	island.active = false
	_hud.visible = false
	say(GameState.sites[id]["name"])
	create_tween().tween_property(island.camera, "zoom", Vector2(0.95, 0.95), 1.4).set_trans(Tween.TRANS_SINE)
	await island.restore(id)
	if GameState.all_restored() and not GameState.ending_seen:
		await _ending()
	create_tween().tween_property(island.camera, "zoom", Vector2(1.25, 1.25), 1.0).set_trans(Tween.TRANS_SINE)
	_hud.visible = true
	island.active = true


func _ending() -> void:
	GameState.ending_seen = true
	island.whole_view = true
	GameState.save()
	create_tween().tween_property(island.camera, "zoom", Vector2(0.72, 0.72), 4.0).set_trans(Tween.TRANS_SINE)
	var tw := create_tween()
	tw.tween_method(_set_dusk, 0.0, 1.0, 4.0)
	await tw.finished
	island.light_beam()
	Sfx.fanfare()
	say("The island is awake")
	await get_tree().create_timer(9.0).timeout
	var day := create_tween()
	day.tween_method(_set_dusk, 1.0, 0.0, 3.0)
	await day.finished
	island._beam = 0.0
	island.whole_view = false


func _set_dusk(k: float) -> void:
	island.dusk = k
	(_light.material as ShaderMaterial).set_shader_parameter("dusk", k)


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

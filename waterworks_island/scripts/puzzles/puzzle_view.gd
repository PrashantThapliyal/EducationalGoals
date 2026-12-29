class_name PuzzleView
extends Control
## Shared frame for every puzzle. The puzzle itself is on the island: this only adds buttons, stage beads, hints, and the
## moment after solving when what happened is joined by its notation. Each kind of puzzle fills in the rest.

signal stage_done(stage: int)
signal finished
signal closed
signal handed_on(stage: int)      # the next stage is another kind of puzzle

const DESIGN := Vector2(1280, 720)

var island: Island
var site: Dictionary
var stages: Array = []
var hint_step: int = 0          # hints asked for in this stage: the first is gentle, later ones show more
var stage: int = 0
var busy := false
var show_hint: float = 0.0

var _board: Node2D
var _top: Node2D
var _t: float = 0.0
var _age: float = 0.0            # time on this stage
var _buttons: Dictionary = {}
var _reveal: float = 0.0
var _reveal_line: Array = []


func setup(data: Dictionary, first_stage: int, list: Array = []) -> void:
	site = data
	stages = list
	stage = first_stage


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_board = Node2D.new()
	_board.draw.connect(func() -> void: _paint_board())
	add_child(_board)
	_top = Node2D.new()
	_top.draw.connect(_paint_top)
	add_child(_top)
	_add_button("close", func() -> void: closed.emit())
	for k in _tools():
		_add_button(k, _tool_pressed.bind(k))
	_add_button("next", _advance)
	_buttons["next"].visible = false
	resized.connect(_layout)
	_layout()
	_load_stage()


func _add_button(k: String, act: Callable) -> void:
	var b: IconButton = IconButton.make(k, 34.0 if k == "next" else 27.0)
	b.pressed.connect(act)
	add_child(b)
	_buttons[k] = b


func _layout() -> void:
	var o: Vector2 = size * 0.5
	_top.position = o
	_buttons["close"].position = Vector2(24, 22)
	var x: float = size.x - 24
	for k: String in _tools():
		x -= 54
		_buttons[k].position = Vector2(x, 22)
		x -= 14
	_buttons["next"].position = o + Vector2(-34, 272)


func _process(delta: float) -> void:
	_t += delta
	show_hint = maxf(0.0, show_hint - delta)
	_reveal = move_toward(_reveal, 1.0 if not _reveal_line.is_empty() else 0.0, delta * 3.0)
	if not busy:
		_age += delta
	if _buttons.has("hint"):  # after a while the hint button makes itself seen, no more than that
		_buttons["hint"].on = not busy and _age > 40.0 and show_hint <= 0.0 and fmod(_age, 1.6) < 0.8
	_animate(delta)
	# Lift the scene while the card is up, so picture and notation are seen together.
	var back: float = smoothstep(0.0, 1.0, _reveal)
	island.camera.v_offset = -1.5 * back
	_board.queue_redraw()
	_top.queue_redraw()


func kind_of(i: int) -> String:
	return stages[i].get("kind", site["kind"])


func level() -> Dictionary:
	return stages[stage]


func solved() -> void:
	if busy:
		return
	busy = true
	stage_done.emit(stage)
	Sfx.fanfare()
	await get_tree().create_timer(1.9).timeout
	_reveal_line = level()["reveal"]
	_buttons["next"].visible = true


func _advance() -> void:
	_buttons["next"].visible = false
	_reveal_line = []
	if stage + 1 >= stages.size():
		finished.emit()
		return
	if kind_of(stage + 1) != kind_of(stage):
		handed_on.emit(stage + 1)
		return
	stage += 1
	busy = false
	show_hint = 0.0
	hint_step = 0
	_age = 0.0
	_load_stage()


func _paint_top() -> void:
	var m := MeshPaint.new()
	var n: int = stages.size()
	for i in n:
		var c := Vector2((i - (n - 1) * 0.5) * 34.0, -size.y * 0.5 + 92)
		m.ellipse(c, Vector2(10, 10), Pal.BRASS_DARK)
		var full: bool = i < stage or (i == stage and busy)
		Icons.drop(m, c, 9.0 if i == stage else 7.5, Pal.WATER_LIGHT if full else Pal.PAPER_LOW, Pal.WATER if full else Pal.STONE_MID)
	if _reveal > 0.0 and not _reveal_line.is_empty():
		var w: float = Tokens.total_width(_reveal_line, 80) + 90
		var y: float = 160.0 + (1.0 - ease(_reveal, 0.3)) * 260.0
		var r := Rect2(-w * 0.5, y - 92, w, 184)
		m.glow(Vector2(0, y + 10), Vector2(w * 0.75, 170), Color(0.08, 0.02, 0.12, 0.6))
		m.rounded(r.grow(5), 24, Pal.BRASS, Pal.BRASS_DARK)
		m.rounded(r, 20, Pal.PAPER, Pal.PAPER_LOW)
		m.flush(_top)
		Tokens.draw(_top, _reveal_line, Vector2(0, y - 10), 80)
	m.flush(_top)
	var how: String = GameState.story["how"].get(_how(), "")
	if how != "" and not busy and _reveal < 0.1:
		var w2: float = Pal.BODY.get_string_size(how, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 44
		var c := Vector2(0, -size.y * 0.5 + 134)
		m.rounded(Rect2(c - Vector2(w2 * 0.5, 20), Vector2(w2, 40)), 18, Color(0.05, 0.17, 0.25, 0.8))
		m.flush(_top)
		Pal.centered(_top, Pal.BODY, how, c, 24, Pal.PAPER)
	Pal.centered(_top, Pal.TITLE, site["name"], Vector2(0, -size.y * 0.5 + 48), 34, Pal.PAPER)


## Which line of data/story.json says what to do here.
func _how() -> String:
	if stages.is_empty():
		return "garden"
	var l: Dictionary = level()
	for k: String in ["guess", "compare", "gears"]:
		if l.has(k):
			return k
	match kind_of(stage):
		"mix": return "percent" if l.get("percent", false) else "mix"
		"lift": return "part" if l.has("total") else "lift"
	return "channel"


## A little shade behind the title and buttons; the island itself is the board.
func _draw() -> void:
	var m := MeshPaint.new()
	m.quad(Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 150), Vector2(0, 150), Color(0.05, 0.16, 0.24, 0.62), Color(0.05, 0.16, 0.24, 0.0), 0.0)
	m.flush(self)


## Where a point of the island is on the screen.
func px(p: Vector3) -> Vector2:
	return Vector2(-9999, -9999) if island.camera.is_position_behind(p) else island.camera.unproject_position(p)


## How many pixels one metre takes up there.
func metre(p: Vector3) -> float:
	return px(p).distance_to(px(p + island.camera.global_basis.x))


## What a screen point hits on a level plane.
func on_plane(at: Vector2, y: float) -> Vector3:
	var o: Vector3 = island.camera.project_ray_origin(at)
	var d: Vector3 = island.camera.project_ray_normal(at)
	return o + d * ((y - o.y) / d.y) if absf(d.y) > 0.001 else o


static func ghost_hand(m: MeshPaint, at: Vector2) -> void:
	m.glow(at + Vector2(0, 2), Vector2(24, 24), Color(1, 0.95, 0.7, 0.55))
	Icons.draw(m, "hand", at, 22)


func ask_hint(seconds: float) -> void:
	hint_step += 1
	show_hint = seconds
	_age = 0.0


func _exit_tree() -> void:
	island.camera.v_offset = 0.0
	_leave()


## The parts each puzzle supplies.
func _leave() -> void:
	pass


func _tools() -> Array[String]:
	return ["reset", "hint"]


func _tool_pressed(_k: String) -> void:
	pass


func _load_stage() -> void:
	pass


func _animate(_delta: float) -> void:
	pass


func _paint_board() -> void:
	pass

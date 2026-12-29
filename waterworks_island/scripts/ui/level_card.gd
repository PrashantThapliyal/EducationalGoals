class_name LevelCard
extends Control
## Shown over the sea chart once an island has been finished: easy, normal, hard or extreme.

signal picked(run: String)
signal closed

const NAMES: Dictionary = {"easy": "Easy", "normal": "Normal", "hard": "Hard", "extreme": "Extreme"}
const COLORS: Dictionary = {"easy": "6fae52", "normal": "2f9db8", "hard": "e08a35", "extreme": "b8455f"}

var title: String = ""
var _over: String = ""
var _t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func spot(i: int) -> Vector2:
	return size * 0.5 + Vector2((i - 1.5) * 214.0, 30)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_over = ""
		for i in 4:
			if Rect2(spot(i) - Vector2(98, 130), Vector2(196, 260)).has_point(e.position):
				_over = GameState.LEVELS[i]
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		if _over != "":
			picked.emit(_over)
		else:
			closed.emit()


func _draw() -> void:
	var m := MeshPaint.new()
	m.quad(Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y), Color(0.08, 0.05, 0.16, 0.6), Color(0.08, 0.05, 0.16, 0.72), 0.0)
	for i in 4:
		var id: String = GameState.LEVELS[i]
		var lift: float = -8.0 if _over == id else 0.0
		var o: Vector2 = spot(i) + Vector2(0, lift)
		var c := Color(COLORS[id] as String)
		var r := Rect2(o - Vector2(98, 130), Vector2(196, 260))
		m.glow(o + Vector2(0, 20 - lift), Vector2(150, 180), Color(0.05, 0, 0.1, 0.5))
		m.rounded(r.grow(5), 24, Pal.BRASS, Pal.BRASS_DARK)
		m.rounded(r, 20, Pal.PAPER, Pal.PAPER_LOW)
		# water as deep as the level is hard
		var top: float = o.y + 30 - 34 * i
		var wave := PackedVector2Array()
		for k in 13:
			wave.append(Vector2(o.x - 78 + 13 * k, top + sin(_t * 2.0 + k * 0.9 + i) * (2.0 + i * 1.6)))
		wave.append(Vector2(o.x + 78, o.y + 64))
		wave.append(Vector2(o.x - 78, o.y + 64))
		m.poly(wave, c)
		Icons.draw(m, "sail", Vector2(o.x, top - 22 + sin(_t * 2.0 + 5.4 + i) * (2.0 + i * 1.6)), 26)
		# how much of this level is done
		var share: float = GameState.run_share(id)
		m.rounded(Rect2(o + Vector2(-70, 106), Vector2(140, 12)), 6, Color(0, 0, 0, 0.14))
		if share > 0.0:
			m.rounded(Rect2(o + Vector2(-70, 106), Vector2(maxf(12.0, 140 * share), 12)), 6, c.lightened(0.15), c)
	m.flush(self)
	for i in 4:
		var id: String = GameState.LEVELS[i]
		Pal.centered(self, Pal.TITLE, NAMES[id], spot(i) + Vector2(0, 86 + (-8 if _over == id else 0)), 28, Pal.INK)
	Pal.centered(self, Pal.TITLE, title, size * 0.5 + Vector2(0, -190), 54, Pal.PAPER)

class_name Tale
extends Control
## Someone speaks: a face, a name and a line or two at the foot of the screen. A click, Space or Enter goes on; Skip or Esc ends it.

signal turned(line: Dictionary)
signal over

var lines: Array = []
var at: int = -1

var _t: float = 0.0
var _text := Label.new()
var _skip := Button.new()
var _bust := Control.new()        # the speaker, cut off at the edge of the plate


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_text.add_theme_font_override("font", Pal.BODY)
	_text.add_theme_font_size_override("font_size", 28)
	_text.add_theme_color_override("font_color", Pal.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_text)
	_bust.clip_contents = true
	_bust.mouse_filter = MOUSE_FILTER_IGNORE
	_bust.draw.connect(_paint_bust)
	add_child(_bust)
	_skip.text = "Skip"
	_skip.flat = true
	_skip.focus_mode = FOCUS_NONE
	_skip.add_theme_font_override("font", Pal.BODY)
	_skip.add_theme_font_size_override("font_size", 24)
	_skip.add_theme_constant_override("outline_size", 6)
	_skip.add_theme_color_override("font_outline_color", Color(0.05, 0.12, 0.2, 0.8))
	_skip.pressed.connect(func() -> void: over.emit())
	add_child(_skip)
	resized.connect(_layout)
	_layout()
	next()


func _plate() -> Rect2:
	var w: float = minf(940.0, size.x - 40)
	return Rect2((size.x - w) * 0.5, size.y - 188, w, 156)


func _layout() -> void:
	var r: Rect2 = _plate()
	_bust.position = r.position + Vector2(8, 0)
	_bust.size = Vector2(136, 146)
	_skip.position = Vector2(size.x - 104, 22)
	_skip.size = Vector2(80, 48)
	var left: float = 150.0 if at >= 0 and lines[at].has("who") else 40.0
	_text.position = r.position + Vector2(left, 34 if left > 100 else 12)
	_text.size = Vector2(r.size.x - left - 74, r.size.y - (44 if left > 100 else 24))


func next() -> void:
	at += 1
	if at >= lines.size():
		over.emit()
		return
	_text.text = lines[at]["text"]
	_layout()
	_text.modulate.a = 0.0
	create_tween().tween_property(_text, "modulate:a", 1.0, 0.25)
	turned.emit(lines[at])


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		accept_event()
		Sfx.drop(1.2)
		next()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	_bust.queue_redraw()


func _draw() -> void:
	if at < 0 or at >= lines.size():
		return
	var line: Dictionary = lines[at]
	var r: Rect2 = _plate()
	var m := MeshPaint.new()
	m.glow(r.get_center() + Vector2(0, 14), r.size * Vector2(0.62, 0.9), Color(0.05, 0.02, 0.1, 0.45))
	m.rounded(r.grow(4), 22, Pal.BRASS, Pal.BRASS_DARK)
	m.rounded(r, 19, Pal.PAPER, Pal.PAPER_LOW)
	if line.has("who"):
		var c: Vector2 = r.position + Vector2(76, 78)
		m.ellipse(c, Vector2(58, 58), Pal.BRASS_DARK)
		m.ellipse(c, Vector2(54, 54), Pal.WATER_LIGHT, Pal.WATER)
	var tip: Vector2 = r.end - Vector2(40, 34 + 4 * sin(_t * 4.0))
	m.poly([tip + Vector2(-11, -7), tip + Vector2(11, -7), tip + Vector2(0, 9)], Pal.TERRACOTTA)
	m.flush(self)
	if line.has("who"):
		draw_string(Pal.TITLE, r.position + Vector2(150, 36), line["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Pal.TERRACOTTA.darkened(0.2))


func _paint_bust() -> void:
	if at >= 0 and at < lines.size() and lines[at].has("who"):
		var m := MeshPaint.new()
		Figure.paint(m, Vector2(66, 206), lines[at]["who"], _t * 2.0, false, 1.0, 1.0, false, 2.5)
		m.flush(_bust)

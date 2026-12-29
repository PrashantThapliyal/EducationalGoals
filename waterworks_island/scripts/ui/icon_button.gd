class_name IconButton
extends Control
## Round picture button.

signal pressed
signal went_down

var icon: String = "close": set = _set_icon
var tint: Color = Pal.PAPER
var on := false: set = _set_on
var disabled := false: set = _set_disabled
var _hover := false
var _down := false


static func make(kind: String, r: float = 27.0) -> IconButton:
	var b := IconButton.new()
	b.icon = kind
	b.custom_minimum_size = Vector2(r, r) * 2.0
	b.size = b.custom_minimum_size
	return b


func _ready() -> void:
	mouse_entered.connect(func() -> void: _hover = true; queue_redraw())
	mouse_exited.connect(func() -> void: _hover = false; _down = false; queue_redraw())


func _set_icon(k: String) -> void:
	icon = k
	queue_redraw()


func _set_on(k: bool) -> void:
	on = k
	queue_redraw()


func _set_disabled(k: bool) -> void:
	disabled = k
	modulate.a = 0.35 if k else 1.0


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not disabled:
		accept_event()
		if e.pressed:
			_down = true
			went_down.emit()
		elif _down:
			_down = false
			Sfx.drop(1.3)
			pressed.emit()
		queue_redraw()


func _draw() -> void:
	var m := MeshPaint.new()
	var r: float = size.x * 0.5
	var c: Vector2 = size * 0.5 + Vector2(0, 2.0 if _down else 0.0)
	m.glow(size * 0.5 + Vector2(0, 6), Vector2(r, r) * 1.2, Color(0.1, 0.02, 0.12, 0.45))
	m.ellipse(c + Vector2(0, 3), Vector2(r, r) * 0.94, Pal.BRASS_DARK, Color(0, 0, 0, -1), 32)
	m.ellipse(c, Vector2(r, r) * 0.94, Pal.BRASS.lightened(0.25), Pal.BRASS, 32)
	var face: Color = Color("fff0a8") if on else tint.lightened(0.5 if _hover else 0.0)
	m.ellipse(c, Vector2(r, r) * 0.8, face, face.darkened(0.1), 32)
	Icons.draw(m, icon, c, r * 0.44)
	m.flush(self)

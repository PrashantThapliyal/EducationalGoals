class_name Figure
extends Node2D
## A person: the player and every islander share this drawing, with different looks.

const LOOKS: Dictionary = {
	"player": {"skin": "b9784f", "hair": "2c1c22", "tunic": "e0a33c", "legs": "3b4a63", "scarf": "d9503f", "style": "braid"},
	"spring": {"skin": "8a5638", "hair": "d8d2cc", "tunic": "4d7f8c", "legs": "49384a", "scarf": "e9cf8d", "style": "beard"},
	"terraces": {"skin": "a9683f", "hair": "38221d", "tunic": "7c9a45", "legs": "6b4a35", "scarf": "efe0b0", "style": "hat"},
	"orchard": {"skin": "c98d62", "hair": "6b3420", "tunic": "a8475a", "legs": "4d3b52", "scarf": "f0c86b", "style": "bun"},
	"bath": {"skin": "945c3d", "hair": "231a22", "tunic": "e8ddcb", "legs": "a98a6d", "scarf": "3f9fe0", "style": "short"},
	"lift": {"skin": "7a4a33", "hair": "1f181c", "tunic": "2f6f86", "legs": "2f3444", "scarf": "e9b04a", "style": "cap"},
	"lighthouse": {"skin": "bd7f58", "hair": "a39a96", "tunic": "7a4a75", "legs": "3c2f44", "scarf": "e6dccb", "style": "bun"},
	"guide": {"skin": "9a6140", "hair": "3a2620", "tunic": "c9b48a", "legs": "5a4a56", "scarf": "5d8f6a", "style": "hat"},
	"boy": {"skin": "a8693f", "hair": "2a1c1c", "tunic": "5b8fc0", "legs": "7a5a40", "scarf": "e9c46a", "style": "short"},
	"girl": {"skin": "c48a5f", "hair": "4a2a20", "tunic": "e07a5f", "legs": "4a4a66", "scarf": "f4efe2", "style": "bun"},
	"baker": {"skin": "7f4e35", "hair": "261a1c", "tunic": "f0e6d2", "legs": "6a5548", "scarf": "d9553c", "style": "cap"},
	"sailor": {"skin": "b27950", "hair": "c9c2ba", "tunic": "39597a", "legs": "2f3444", "scarf": "f4efe2", "style": "beard"},
}

var look: String = "player"
var walking := false
var facing: float = 1.0
var mood: float = 1.0  # 0 worried, 1 content
var wave := 0.0
var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta * (9.5 if walking else 2.0)
	wave = maxf(0.0, wave - delta)
	queue_redraw()


func _draw() -> void:
	var m := MeshPaint.new()
	Iso.shadow(m, Vector2.ZERO, 13, 0.34)
	paint(m, Vector2.ZERO, look, _t, walking, facing, mood, wave > 0.0)
	m.flush(self)


static func paint(m: MeshPaint, o: Vector2, who: String, t: float, walk: bool, face: float, happy: float, waving: bool, k: float = 1.0) -> void:
	var l: Dictionary = LOOKS.get(who, LOOKS["player"])
	var skin := Color(l["skin"] as String)
	var hair := Color(l["hair"] as String)
	var tunic := Color(l["tunic"] as String)
	var legs := Color(l["legs"] as String)
	var scarf := Color(l["scarf"] as String)
	var style: String = l["style"]
	var swing: float = sin(t) if walk else 0.0
	var bob: float = absf(cos(t)) * 1.6 if walk else sin(t) * 0.5
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x * face, y - bob) * k
	var foot := func(x: float, y: float) -> Vector2: return o + Vector2(x * face, y) * k
	# legs and boots
	for s: float in [-1.0, 1.0]:
		var step: float = swing * s
		var hip: Vector2 = p.call(2.6 * s, -23)
		var fp: Vector2 = foot.call(3.2 * s + step * 6.0, -1.5 - maxf(0.0, -step * s) * 2.0)
		var shade: Color = legs.darkened(0.2) if s < 0 else legs
		m.stroke([hip, hip.lerp(fp, 0.5) + Vector2(face * 1.4, 0) * k, fp], 5.0 * k, shade)
		m.ellipse(fp + Vector2(1.6 * face, -0.2) * k, Vector2(4.6, 2.7) * k, Color("4a2f2b"), Color("2e1d22"), 12)
	# far arm, satchel, body, near arm
	m.stroke([p.call(-4.5, -40), p.call(-7.5 + swing * 4.0, -31), p.call(-6.0 + swing * 7.0, -24)], 4.0 * k, tunic.darkened(0.32))
	m.poly_grad([p.call(-6.4, -42), p.call(5.8, -42), p.call(8.0, -20), p.call(5.5, -17.5), p.call(-6.5, -17.5), p.call(-8.6, -20)],
		[tunic.lightened(0.22), tunic, tunic.darkened(0.24), tunic.darkened(0.34), tunic.darkened(0.2), tunic])
	m.line(p.call(-7.5, -27), p.call(7.2, -27), 2.4 * k, Color("5b3828"))
	m.ellipse(p.call(1.0, -27), Vector2(1.7, 1.7) * k, Pal.BRASS, Pal.BRASS_DARK, 10)
	if who == "player":
		m.line(p.call(5.0, -41), p.call(-6.4, -26), 1.8 * k, Color("5b3828"))
		m.rounded(Rect2(p.call(-7.5, -28) - Vector2(4, 0) * k, Vector2(8, 8) * k), 2.0 * k, Color("8a5836"), Color("5b3828"))
	# neck, scarf, head
	m.line(p.call(0, -41), p.call(0.4, -47), 4.6 * k, skin.darkened(0.2))
	m.ellipse(p.call(0, -42.5), Vector2(6.4, 3.0) * k, scarf.lightened(0.12), scarf.darkened(0.2), 14)
	if who == "player":
		m.poly([p.call(-4, -42), p.call(-13 - absf(swing) * 3.0, -39 + sin(t * 0.7)), p.call(-12 - absf(swing) * 3.0, -35 + sin(t * 0.7)), p.call(-3, -39)], scarf.darkened(0.1))
	var head: Vector2 = p.call(0.8, -53)
	if style == "braid":
		m.stroke([p.call(-4, -52), p.call(-8, -46), p.call(-7 - swing, -38)], 3.6 * k, hair)
	if style == "bun":
		m.ellipse(p.call(-5.5, -59), Vector2(4.2, 4.0) * k, hair.lightened(0.08), hair, 12)
	m.ellipse(p.call(-0.8, -54.4), Vector2(7.6, 8.2) * k, hair.lightened(0.1), hair)
	m.ellipse(head, Vector2(6.3, 7.4) * k, skin.lightened(0.14), skin.darkened(0.08))
	m.ellipse(p.call(-3.6, -52.2), Vector2(1.5, 2.1) * k, skin.darkened(0.1), Color(0, 0, 0, -1), 10)
	# hairline
	m.poly([p.call(-6.6, -54), p.call(-5.6, -60), p.call(0, -62.8), p.call(5.6, -60.4), p.call(7.0, -56.4), p.call(3.4, -58.2), p.call(-1.6, -57.6), p.call(-4.2, -54)], hair)
	# face
	var blink: bool = fmod(t * 0.5, 4.0) < 0.12
	for x: float in [1.7, 5.0]:
		if blink:
			m.line(p.call(x - 0.9, -53), p.call(x + 0.9, -53), 0.9 * k, Pal.INK)
		else:
			m.ellipse(p.call(x, -53), Vector2(0.95, 1.35) * k, Pal.INK, Color(0, 0, 0, -1), 10)
		var tilt: float = (1.0 - happy) * (1.0 if x < 3.0 else -1.0)
		m.line(p.call(x - 1.2, -56 + tilt * 0.6), p.call(x + 1.2, -56 - tilt * 0.6), 0.9 * k, hair)
	var curve: float = lerpf(-1.2, 1.3, happy)
	m.stroke([p.call(1.8, -49.2), p.call(3.4, -49.2 + curve), p.call(5.0, -49.4)], 0.9 * k, skin.darkened(0.55))
	if style == "beard":
		m.poly([p.call(-3.6, -52), p.call(0.4, -49.6), p.call(3.4, -48.0), p.call(6.4, -50.6), p.call(5.4, -44.5), p.call(1.8, -42), p.call(-2.6, -46)], hair)
	if style == "hat":
		m.ellipse(p.call(0, -58.5), Vector2(12.5, 4.0) * k, Color("f1d287"), Color("c0914a"))
		m.poly_grad([p.call(-6, -59.5), p.call(-3.4, -66.5), p.call(3.4, -66.5), p.call(6, -59.5)], [Color("d9af60"), Color("f7dfa0"), Color("e6bf72"), Color("b7873f")])
	if style == "cap":
		m.poly([p.call(-7, -57), p.call(-6, -63.5), p.call(3, -65), p.call(7.4, -59.4), p.call(10.6, -57.6), p.call(3, -57.6)], scarf.darkened(0.05))
	# near arm
	if waving:
		m.stroke([p.call(5, -40), p.call(10, -47), p.call(11 + sin(t * 5.0) * 3.0, -57)], 4.2 * k, tunic.lightened(0.06))
		m.ellipse(p.call(11 + sin(t * 5.0) * 3.0, -59), Vector2(2.5, 2.6) * k, skin, Color(0, 0, 0, -1), 10)
	else:
		m.stroke([p.call(4.6, -40), p.call(7.0 - swing * 4.0, -31.5), p.call(7.0 - swing * 7.0, -25)], 4.2 * k, tunic.lightened(0.06))
		m.ellipse(p.call(7.0 - swing * 7.0, -23.4), Vector2(2.4, 2.5) * k, skin, Color(0, 0, 0, -1), 10)


## Thought bubble with one picture in it.
static func bubble(m: MeshPaint, at: Vector2, icon: String, t: float) -> void:
	var c: Vector2 = at + Vector2(0, sin(t * 2.2) * 2.0)
	m.glow(c + Vector2(2, 5), Vector2(30, 27), Color(0.1, 0.03, 0.15, 0.35))
	m.poly([c + Vector2(-6, 14), c + Vector2(6, 14), c + Vector2(0, 27)], Pal.PAPER_LOW)
	m.ellipse(c, Vector2(20, 20), Pal.PAPER, Pal.PAPER_LOW)
	Icons.draw(m, icon, c, 11, Pal.TERRACOTTA)


static func boat(m: MeshPaint, o: Vector2, s: float, c: Color) -> void:
	m.line(o + Vector2(0, -6) * s, o + Vector2(0, -48) * s, 2.6 * s, Color("6b4336"))
	m.poly_grad([o + Vector2(2, -46) * s, o + Vector2(24, -16) * s, o + Vector2(2, -13) * s], [Color("fffaf0"), Color("f1dcb8"), Color("fff3da")])
	m.poly_grad([o + Vector2(-2, -40) * s, o + Vector2(-15, -16) * s, o + Vector2(-2, -13) * s], [Color("f1dcb8"), Color("d8b98c"), Color("e6cda2")])
	m.poly_grad([o + Vector2(-26, -11) * s, o + Vector2(28, -11) * s, o + Vector2(18, 4) * s, o + Vector2(-16, 4) * s], [c.lightened(0.18), c, c.darkened(0.35), c.darkened(0.2)])
	m.line(o + Vector2(-26, -11) * s, o + Vector2(28, -11) * s, 2.6 * s, c.lightened(0.4))

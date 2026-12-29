class_name AssetSource
extends RefCounted
## Base for the scripts that build models. Each script in assets/source makes one asset (or a small
## family of variants); tools/bake_assets.gd turns the result into assets/models/<name>.glb.
##
## `k` collects the still parts. Moving parts are separate named nodes, and the game finds them by name:
## spin* turns, grow* swells as water returns, pool* fills, steam* and fountain are places for effects.

var k := MeshKit.new()
var root := Node3D.new()
var variant: int = 0
var shade: float = 0.48     # how strongly crevices darken


## Names to bake: one per variant.
func names() -> Array[String]:
	return []


func build() -> void:
	pass


func finish() -> Node3D:
	if not k.is_empty():
		k.paint(shade)
		var n: MeshInstance3D = k.node(null)
		n.name = "body"
		root.add_child(n)
	return root


func part(kit: MeshKit, called: String, at: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	kit.paint(shade)
	var n: MeshInstance3D = kit.node(null)
	n.name = called
	n.position = at
	(parent if parent else root).add_child(n)
	return n


func mark(called: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = called
	n.position = at
	root.add_child(n)
	return n


func pool(o: Vector3, r: float) -> void:
	var d := MeshKit.new()
	d.disc(Vector3.ZERO, r, Color.WHITE, 24)
	part(d, "pool", o)


## Signs cut into stone and filled with light: strokes on a square, `size` metres high, on the face that looks along +Z of `at`.
const RUNES := [
	[[0, -1, 0, 1], [0, 1, 0.7, 0.4], [0, 0.2, 0.7, -0.4]],
	[[-0.6, -1, -0.6, 1], [0.6, -1, 0.6, 1], [-0.6, 0.3, 0.6, -0.3]],
	[[-0.7, 0, 0, 1], [0, 1, 0.7, 0], [0.7, 0, 0, -1], [0, -1, -0.7, 0]],
	[[0, -1, 0, 0.2], [0, 0.2, -0.7, 1], [0, 0.2, 0.7, 1]],
	[[-0.7, 0.9, 0.7, 0.9], [-0.7, 0, 0.7, 0], [-0.2, 0.9, 0.2, 0], [0, 0, 0, -1]],
	[[-0.7, -0.8, -0.2, 0.1], [-0.2, 0.1, 0.2, -0.3], [0.2, -0.3, 0.7, 0.8]],
]
const CYAN := Color(0.35, 0.95, 1.0, 0.05)
const GOLD := Color(1.0, 0.80, 0.35, 0.05)


func rune(which: int, at: Transform3D, size: float, c: Color = CYAN) -> void:
	var was: Transform3D = k.at
	for s: Array in RUNES[which % RUNES.size()]:
		var a := Vector3(s[0], s[1], 0) * size * 0.5
		var b := Vector3(s[2], s[3], 0) * size * 0.5
		k.at = was * at * Transform3D(Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x)), (a + b) * 0.5)
		var l: float = a.distance_to(b) + size * 0.1
		k.box(Vector3(0, -size * 0.09, 0), Vector3(l + size * 0.08, size * 0.18, 0.012), Pal.STONE_DARK)
		k.box(Vector3(0, -size * 0.05, 0.004), Vector3(l, size * 0.1, 0.02), c)
	k.at = was


## Runes around a round wall of radius `r`.
func rune_ring(o: Vector3, r: float, n: int, size: float, c: Color = CYAN) -> void:
	for i in n:
		var a: float = TAU * i / n
		rune(i, Transform3D(Basis(Vector3.UP, a), o + Vector3(sin(a), 0, cos(a)) * r), size, c)


func column(o: Vector3, h: float, r: float, c: Color = Pal.STONE) -> void:
	k.box(o, Vector3(r * 3.0, 0.18, r * 3.0), c.darkened(0.1))
	k.lathe(o + Vector3(0, 0.18, 0), [Vector2(r * 1.25, 0), Vector2(r, 0.18), Vector2(r * 0.86, h - 0.5), Vector2(r * 1.2, h - 0.36)], c, 12)
	k.box(o + Vector3(0, h - 0.18, 0), Vector3(r * 3.1, 0.2, r * 3.1), c.lightened(0.05))


## Low round wall around a basin.
func ring(o: Vector3, r: float, thick: float, h: float, c: Color, seg: int = 24) -> void:
	k.lathe(o, [Vector2(r + thick, -0.6), Vector2(r + thick, h)], c.darkened(0.12), seg)
	var was: Transform3D = k.at
	var blocks: int = maxi(8, roundi(TAU * r / 0.85))
	for i in blocks:
		var a: float = TAU * i / blocks
		k.at = was * Transform3D(Basis(Vector3.UP, -a), o + Vector3(cos(a), 0, sin(a)) * (r + thick * 0.5))
		k.box(Vector3(0, h - 0.1, 0), Vector3(thick + 0.1, 0.17 + 0.012 * sin(i * 2.7), TAU * (r + thick) / blocks * 0.97), c.lightened(0.05 + 0.04 * sin(i * 1.9)))
	k.at = was
	k.lathe(o, [Vector2(r, h), Vector2(r, -0.4)], c.darkened(0.3), seg)
	k.disc(o + Vector3(0, -0.38, 0), r, Pal.EARTH_DARK.lightened(0.1), seg)


func wheel(called: String, o: Vector3, r: float, c: Color, brass: bool = false) -> MeshInstance3D:
	var w := MeshKit.new()
	var seg := 12
	for i in seg:
		var a: float = TAU * i / seg
		var b: float = TAU * (i + 1) / seg
		w.tube([Vector3(cos(a), sin(a), 0) * r, Vector3(cos(b), sin(b), 0) * r], [r * 0.09, r * 0.09], c, Color(0, 0, 0, -1), 6)
		w.at = Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * r * 1.08)
		w.box(Vector3(0, -r * 0.08, 0), Vector3(r * 0.3, r * 0.16, r * 0.36), c.darkened(0.12) if not brass else c.lightened(0.05))
		w.at = Transform3D.IDENTITY
		if i % 2 == 0:
			w.tube([Vector3.ZERO, Vector3(cos(a), sin(a), 0) * r], [r * 0.07, r * 0.05], c.lightened(0.1), Color(0, 0, 0, -1), 6)
	w.blob(Vector3.ZERO, Vector3(r * 0.2, r * 0.2, r * 0.22), Pal.BRASS, Pal.BRASS_DARK)
	return part(w, called, o)

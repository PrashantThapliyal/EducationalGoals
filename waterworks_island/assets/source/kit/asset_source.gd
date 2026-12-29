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


## Names to bake: one per variant.
func names() -> Array[String]:
	return []


func build() -> void:
	pass


func finish() -> Node3D:
	if not k.is_empty():
		var n: MeshInstance3D = k.node(null)
		n.name = "body"
		root.add_child(n)
	return root


func part(kit: MeshKit, called: String, at: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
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


func column(o: Vector3, h: float, r: float, c: Color = Pal.STONE) -> void:
	k.box(o, Vector3(r * 3.0, 0.18, r * 3.0), c.darkened(0.1))
	k.lathe(o + Vector3(0, 0.18, 0), [Vector2(r * 1.25, 0), Vector2(r, 0.18), Vector2(r * 0.86, h - 0.5), Vector2(r * 1.2, h - 0.36)], c, 12)
	k.box(o + Vector3(0, h - 0.18, 0), Vector3(r * 3.1, 0.2, r * 3.1), c.lightened(0.05))


## Low round wall around a basin.
func ring(o: Vector3, r: float, thick: float, h: float, c: Color, seg: int = 24) -> void:
	k.lathe(o, [Vector2(r + thick, -0.6), Vector2(r + thick, h)], c.darkened(0.12), seg)
	k.lathe(o, [Vector2(r + thick, h), Vector2(r, h)], c.lightened(0.04), seg, Color(0, 0, 0, -1), false)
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

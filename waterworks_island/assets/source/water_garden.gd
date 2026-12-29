extends AssetSource
## The water garden plaza.


func names() -> Array[String]:
	return ["water_garden"]


func build() -> void:
	k.lathe(Vector3.ZERO, [Vector2(6.4, -2.4), Vector2(6.4, 0.08), Vector2(5.4, 0.1), Vector2(0, 0.1)], Color("c2a780"), 32, Color(0, 0, 0, -1), false)
	ring(Vector3(0, 0.1, 0), 2.0, 0.4, 0.5, Pal.STONE)
	pool(Vector3(0, 0.45, 0), 2.02)
	rune_ring(Vector3(0, 0.35, 0), 2.41, 16, 0.3)
	k.lathe(Vector3.ZERO, [Vector2(0.5, 0), Vector2(0.3, 0.4), Vector2(0.24, 1.2), Vector2(0.85, 1.55), Vector2(0.7, 1.5)], Pal.STONE.lightened(0.06), 14)
	mark("fountain", Vector3(0, 0.1, 0))
	for i in 4:
		var a: float = TAU * (i + 0.5) / 4.0
		k.move(cos(a) * 4.4, 0.1, sin(a) * 4.4, -a)
		k.box(Vector3.ZERO, Vector3(1.1, 0.35, 2.6), Pal.STONE_MID)
		k.box(Vector3(0, 0.35, 0), Vector3(0.9, 0.05, 2.4), Color("6d4632"))
		k.at = Transform3D.IDENTITY
		var f := MeshKit.new()
		for j in 12:
			var o := Vector3(-0.25 + 0.5 * (j % 2), 0, -1.05 + 0.19 * j)
			var c: Color = [Color("ef5f8f"), Color("ffc94a"), Color("8f72de"), Color("fff3e0")][(j + i) % 4]
			f.tube([o, o + Vector3(0, 0.5, 0)], [0.02, 0.015], Color("4f9a48"), Color(0, 0, 0, -1), 4)
			f.blob(o + Vector3(0, 0.55, 0), Vector3(0.15, 0.1, 0.15), c.lightened(0.1), c, 0.0, 0, 8, 5)
			f.blob(o + Vector3(0, 0.62, 0), Vector3(0.06, 0.05, 0.06), Color("ffe28a"), Color(0, 0, 0, -1), 0.0, 0, 6, 4)
		part(f, "grow%d" % i, Vector3(cos(a) * 4.4, 0.5, sin(a) * 4.4)).rotation.y = -a

extends AssetSource
## Small finds along the paths, and things that appear in the village as the water returns.


func names() -> Array[String]:
	return ["crab", "note_stone", "chimes", "frog", "bench", "bunting", "market_stall", "lantern_post", "glint"]


func build() -> void:
	var w := Color("9b6440")
	match variant:
		0:
			k.blob(Vector3(0, 0.13, 0), Vector3(0.2, 0.1, 0.14), Color("d9553c"), Color("b03a30"), 0.0, 0, 10, 6)
			for s: float in [-1.0, 1.0]:
				for i in 3:
					k.tube([Vector3(s * 0.14, 0.12, (i - 1) * 0.08), Vector3(s * 0.26, 0.16, (i - 1) * 0.11), Vector3(s * 0.33, 0.0, (i - 1) * 0.14)], [0.018, 0.016, 0.008], Color("c4472f"), Color(0, 0, 0, -1), 4)
				k.tube([Vector3(s * 0.12, 0.14, 0.1), Vector3(s * 0.22, 0.18, 0.22)], [0.022, 0.02], Color("c4472f"), Color(0, 0, 0, -1), 4)
				k.blob(Vector3(s * 0.22, 0.2, 0.28), Vector3(0.06, 0.04, 0.08), Color("e8694c"), Color(0, 0, 0, -1), 0.0, 0, 7, 4)
				k.blob(Vector3(s * 0.05, 0.26, 0.1), Vector3(0.022, 0.03, 0.022), Pal.INK, Color(0, 0, 0, -1), 0.0, 0, 6, 4)
		1:
			k.lathe(Vector3.ZERO, [Vector2(0.52, -0.3), Vector2(0.56, 0.08), Vector2(0.48, 0.14), Vector2(0, 0.14)], Color("b9b2ad"), 9, Color(0, 0, 0, -1), false)
			k.lathe(Vector3(0, 0.145, 0), [Vector2(0.22, 0), Vector2(0.3, 0.012), Vector2(0.22, 0.02)], CYAN, 14)
		2:
			for x: float in [-1.0, 1.0]:
				k.box(Vector3(x, 0, 0), Vector3(0.14, 2.7, 0.14), w)
			k.box(Vector3(0, 2.6, 0), Vector3(2.5, 0.14, 0.18), w.lightened(0.1))
			for i in 6:
				var one := MeshKit.new()
				one.tube([Vector3.ZERO, Vector3(0, -0.35, 0)], [0.008, 0.008], Pal.INK, Color(0, 0, 0, -1), 4)
				one.tube([Vector3(0, -0.35, 0), Vector3(0, -0.75 - 0.13 * i, 0)], [0.05, 0.05], Color("cdd9de"), Color(0, 0, 0, -1), 7)
				part(one, "chime%d" % i, Vector3(-0.75 + i * 0.3, 2.6, 0))
		3:
			k.blob(Vector3(0, 0.11, 0), Vector3(0.12, 0.09, 0.15), Color("6faa3f"), Color("c9d98a"), 0.0, 0, 9, 6)
			for s: float in [-1.0, 1.0]:
				k.blob(Vector3(s * 0.06, 0.2, 0.08), Vector3(0.036, 0.036, 0.036), Pal.INK, Color("86bf50"), 0.0, 0, 6, 4)
				k.blob(Vector3(s * 0.12, 0.05, -0.05), Vector3(0.05, 0.05, 0.1), Color("5c9434"), Color(0, 0, 0, -1), 0.0, 0, 6, 4)
		4:
			k.planks(Vector3(0, 0.42, 0), Vector3(1.8, 0.1, 0.5), 3, w.lightened(0.12), true)
			k.box(Vector3(0, 0.8, -0.24), Vector3(1.8, 0.24, 0.07), w.lightened(0.1))
			for x: float in [-0.75, 0.75]:
				k.box(Vector3(x, 0, 0), Vector3(0.12, 0.42, 0.42), Pal.STONE_MID)
				k.box(Vector3(x, 0.42, -0.24), Vector3(0.09, 0.6, 0.07), w)
		5:  # flags on a sagging line, 6 metres long
			var line := PackedVector3Array()
			for i in 13:
				var u: float = i / 12.0
				line.append(Vector3((u - 0.5) * 6.0, -1.0 * 4.0 * u * (1.0 - u) * 0.7, 0))
			for i in 12:
				k.tube([line[i], line[i + 1]], [0.014, 0.014], Pal.INK, Color(0, 0, 0, -1), 4)
				var c: Color = [Color("e2574c"), Color("f2b23d"), Color("f4efe2"), Color("8c6ad6")][i % 4]
				var a: Vector3 = line[i].lerp(line[i + 1], 0.12)
				var b: Vector3 = line[i].lerp(line[i + 1], 0.88)
				k.tri(a, b, (a + b) * 0.5 + Vector3(0, -0.42, 0), c, Vector3.BACK)
		6:
			k.planks(Vector3(0, 0, 0), Vector3(2.4, 0.9, 1.0), 8, w.lightened(0.08))
			for x: float in [-1.15, 1.15]:
				for z: float in [-0.45, 0.45]:
					k.box(Vector3(x, 0, z), Vector3(0.1, 2.3 if z < 0 else 2.0, 0.1), w)
			for i in 6:
				var c: Color = Color("d9553c") if i % 2 == 0 else Color("f6ead4")
				var x0: float = -1.32 + i * 0.44
				k.face(Vector3(x0, 2.36, -0.6), Vector3(x0 + 0.44, 2.36, -0.6), Vector3(x0 + 0.44, 1.96, 0.8), Vector3(x0, 1.96, 0.8), c)
			for i in 14:
				k.blob(Vector3(-0.95 + (i % 7) * 0.31, 0.98 + 0.05 * (i / 7), -0.2 + 0.4 * (i / 7)), Vector3.ONE * 0.13, [Color("f28c28"), Color("8fb63e"), Color("c8405a")][i % 3], Color(0, 0, 0, -1), 0.0, 0, 7, 5)
		7:
			k.box(Vector3.ZERO, Vector3(0.36, 0.2, 0.36), Pal.STONE_MID)
			k.box(Vector3(0, 0.2, 0), Vector3(0.12, 2.2, 0.12), Color("5b4a52"))
			k.box(Vector3(0, 2.4, 0), Vector3(0.34, 0.42, 0.34), Color(1.0, 0.86, 0.5, 0.0), 0.85)
			k.lathe(Vector3(0, 2.82, 0), [Vector2(0.32, 0), Vector2(0.0, 0.26)], Color("5b4a52"), 4)
		8:  # four thin points, turned to face the view by the game
			for i in 4:
				var d := Vector3(0, 1, 0).rotated(Vector3.BACK, i * PI * 0.5)
				var s := Vector3(1, 0, 0).rotated(Vector3.BACK, i * PI * 0.5)
				k.tri(s * 0.07 + d * 0.07, -s * 0.07 + d * 0.07, d * (0.62 if i % 2 == 0 else 0.42), Color(1, 0.97, 0.8, 0), Vector3.BACK)
				k.tri(Vector3.ZERO, s * 0.07 + d * 0.07, -s * 0.07 + d * 0.07, Color(1, 1, 0.95, 0), Vector3.BACK)

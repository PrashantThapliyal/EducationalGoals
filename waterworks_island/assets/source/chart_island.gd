extends AssetSource
## The small islands on the sea chart, one for each maths theme.

const KINDS: Array[String] = ["fountain", "field", "peak", "scales", "bridge", "house", "obelisk", "tower", "dice"]


func names() -> Array[String]:
	var r: Array[String] = []
	for s in KINDS:
		r.append("chart_" + s)
	return r


func build() -> void:
	var v: int = variant
	var grass := Color("7fb450")
	var rock := Color("a9785c")
	var r: float = [3.4, 3.0, 2.6, 2.8, 3.0, 3.1, 2.7, 2.5, 2.8][v]
	k.blob(Vector3(0, -0.35, 0), Vector3(r * 1.12, 0.62, r * 1.02), Color("f1d9a4"), Color("d8b77c"), 0.1, v, 22, 9)
	k.blob(Vector3(-0.1, 0.0, -0.1), Vector3(r * 0.86, 0.72, r * 0.8), grass.lightened(0.05), rock, 0.12, v + 3, 20, 9)
	for i in 7:
		var a: float = i * 2.4 + v
		var o := Vector3(cos(a) * r * 0.66, 0.42, sin(a) * r * 0.6)
		if o.z > 0.7 and absf(o.x) < 1.0:
			continue
		if i % 2 == 0:
			k.tube([o, o + Vector3(0, 0.3, 0)], [0.05, 0.04], Color("7a5039"), Color(0, 0, 0, -1), 5)
			k.blob(o + Vector3(0, 0.5, 0), Vector3(0.3, 0.28, 0.3), Color("86bf52"), Color("3f8240"), 0.1, i, 8, 6)
		else:
			k.lathe(o, [Vector2(0.24, 0.05), Vector2(0.13, 0.4), Vector2(0, 0.85)], Color("2f7350"), 7, Color("6fae62"))
	var s := Pal.STONE
	var t := Vector3(0, 0.62, 0)
	match KINDS[v]:
		"fountain":
			k.lathe(Vector3(-0.7, 0.4, -1.0), [Vector2(1.1, 0), Vector2(0.8, 0.8), Vector2(0.35, 1.7), Vector2(0, 2.0)], rock.lightened(0.1), 10, Color("cfe0c0"))
			ring(t + Vector3(0.5, 0, 0.3), 0.62, 0.16, 0.2, s, 16)
			k.disc(t + Vector3(0.5, 0.13, 0.3), 0.62, Pal.WATER_LIGHT, 16)
			k.lathe(t + Vector3(0.5, 0, 0.3), [Vector2(0.12, 0), Vector2(0.09, 0.5), Vector2(0.32, 0.62), Vector2(0.1, 0.6)], s, 10)
			for i in 8:
				k.blob(t + Vector3(0.5 + cos(i * 0.8) * 0.2, 0.78 + 0.05 * (i % 3), 0.3 + sin(i * 0.8) * 0.2), Vector3(0.05, 0.07, 0.05), Pal.WATER_LIGHT, Pal.WATER, 0.0, 0, 5, 4)
			k.lathe(Vector3(-1.9, 0.35, 1.0), [Vector2(0.27, 0), Vector2(0.18, 1.3)], Color("f6ead4"), 12)
			k.lathe(Vector3(-1.9, 0.75, 1.0), [Vector2(0.245, 0), Vector2(0.215, 0.4)], Color("cf5a40"), 12)
			k.lathe(Vector3(-1.9, 1.65, 1.0), [Vector2(0.28, 0), Vector2(0.17, 0.05), Vector2(0.15, 0.25), Vector2(0.22, 0.27), Vector2(0, 0.5)], Color("2f7484"), 12)
			for o: Vector3 in [Vector3(1.7, 0.45, 1.0), Vector3(1.9, 0.45, -0.4)]:
				k.box(o, Vector3(0.6, 0.45, 0.5), Color("f8ecd6"))
				k.gable(o + Vector3(0, 0.45, 0), Vector3(0.75, 0.32, 0.72), Pal.TERRACOTTA, Color("f8ecd6"))
		"field":
			for i in 4:
				k.box(t + Vector3(-0.9 + i * 0.6, -0.12, 0), Vector3(0.52, 0.22, 2.0), [Color("e3b94a"), Color("8fc256"), Color("d98a4a"), Color("b7cf5a")][i])
			k.lathe(t + Vector3(0, -0.1, -1.4), [Vector2(0.4, 0), Vector2(0.4, 0.9), Vector2(0.48, 0.9), Vector2(0, 1.4)], Color("d9774f"), 12)
		"peak":
			k.lathe(Vector3(0, 0.3, 0), [Vector2(1.5, 0), Vector2(0.95, 1.1), Vector2(0.45, 2.2), Vector2(0, 2.7)], rock.darkened(0.05), 9, Color.WHITE)
		"scales":
			k.box(t, Vector3(0.9, 0.2, 0.6), s)
			k.lathe(t, [Vector2(0.14, 0), Vector2(0.09, 1.7)], Pal.BRASS, 8)
			k.tube([t + Vector3(-1.1, 1.85, 0), t + Vector3(0, 1.7, 0), t + Vector3(1.1, 1.55, 0)], [0.05, 0.08, 0.05], Pal.BRASS, Color(0, 0, 0, -1), 7)
			for x: float in [-1.1, 1.1]:
				var y: float = 1.7 - x * 0.14
				k.tube([t + Vector3(x, y, 0), t + Vector3(x, y - 0.8, 0)], [0.015, 0.015], Pal.INK, Color(0, 0, 0, -1), 4)
				k.lathe(t + Vector3(x, y - 0.95, 0), [Vector2(0.1, 0), Vector2(0.42, 0.14), Vector2(0, 0.1)], Pal.BRASS_DARK, 12)
		"bridge":
			var arch := PackedVector3Array()
			var w := PackedFloat32Array()
			for i in 13:
				var a: float = PI * i / 12.0
				arch.append(t + Vector3(-cos(a) * 1.3, sin(a) * 1.35 - 0.1, 0))
				w.append(0.2)
			k.tube(arch, w, Color("e7dcf0"), Color(0, 0, 0, -1), 8)
			k.blob(t + Vector3(0, 0.55, 0), Vector3(0.42, 0.42, 0.42), Color("9fdff0"), Color("6a77c8"), 0.0, 0, 6, 4)
		"house":
			for i in 3:
				k.box(t + Vector3(-0.8 + i * 0.8, -0.1, -0.2), Vector3(0.7, 0.8 + 0.4 * i, 0.9), [Color("f1d9ae"), Color("e9c9b0"), Color("dfe6d8")][i])
				k.gable(t + Vector3(-0.8 + i * 0.8, 0.7 + 0.4 * i, -0.2), Vector3(0.82, 0.35, 1.1), [Pal.TERRACOTTA, Color("3f8790"), Color("b84f45")][i], Pal.PAPER)
			for i in 3:
				k.box(t + Vector3(-0.4 + i * 0.42, -0.12, 0.8), Vector3(0.36, 0.36, 0.36), Color("b98350"))
		"obelisk":
			k.box(t, Vector3(1.3, 0.25, 1.3), s.darkened(0.1))
			k.box(t + Vector3(0, 0.25, 0), Vector3(0.5, 2.0, 0.5), s, 0.6)
			k.box(t + Vector3(0, 2.25, 0), Vector3(0.3, 0.3, 0.3), Pal.BRASS, 0.05)
			for a in 4:
				k.at = Transform3D(Basis(Vector3.UP, a * PI * 0.5), t)
				k.box(Vector3(0, 0.02, 1.05), Vector3(0.24, 0.12, 0.8), Pal.TERRACOTTA if a == 0 else Pal.BRASS, 0.3)
			k.at = Transform3D.IDENTITY
		"tower":
			k.lathe(t, [Vector2(0.5, 0), Vector2(0.38, 1.7), Vector2(0.6, 1.85), Vector2(0.6, 2.0), Vector2(0, 2.0)], Color("dfe6d8"), 14)
			k.lathe(t + Vector3(0, 2.0, 0), [Vector2(0.45, 0), Vector2(0.38, 0.3), Vector2(0.18, 0.5), Vector2(0, 0.55)], Color("4b7f92"), 14)
			for i in 4:
				k.blob(t + Vector3(-0.7 + i * 0.42, 2.9 + 0.1 * (i % 2), 0.3), Vector3(0.36, 0.26, 0.28), Color.WHITE, Color("d6e6ea"), 0.0, 0, 9, 6)
		"dice":
			for d: Array in [[Vector3(-0.55, 0, 0), 0.5, 1.0], [Vector3(0.65, 0, 0.3), 1.1, 0.8]]:
				k.at = Transform3D(Basis(Vector3.UP, d[1]), t + d[0])
				var z: float = d[2]
				k.box(Vector3.ZERO, Vector3(z, z, z), Color("fff6e6"))
				for p: Vector3 in [Vector3(0, z, 0), Vector3(0.25 * z, z, 0.25 * z), Vector3(-0.25 * z, z, -0.25 * z), Vector3(0.25 * z, 0.25 * z, z * 0.5), Vector3(-0.25 * z, 0.75 * z, z * 0.5), Vector3(z * 0.5, 0.5 * z, 0)]:
					k.blob(p, Vector3(0.09, 0.09, 0.09) * z, Color("cf5a40"), Color(0, 0, 0, -1), 0.0, 0, 7, 5)
			k.at = Transform3D.IDENTITY

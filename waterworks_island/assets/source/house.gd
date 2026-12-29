extends AssetSource
## Village houses, six colourings.


func names() -> Array[String]:
	return ["house_0", "house_1", "house_2", "house_3", "house_4", "house_5"]


func build() -> void:
	var v: int = variant
	var wall: Color = [Color("f8ecd6"), Color("f1d9ae"), Color("e9c9b0"), Color("dfe6d8"), Color("f5dcc0"), Color("efe3cf")][v]
	var roof: Color = [Pal.TERRACOTTA, Color("c4553c"), Color("3f8790"), Color("d07a42"), Color("b84f45"), Color("4b7f92")][v]
	var w: float = 4.2 + 0.4 * (v % 3)
	var trim := Color("7a4a32")
	k.box(Vector3(0, -1.2, 0), Vector3(w + 0.3, 1.45, 3.9), Pal.STONE_MID)
	k.box(Vector3(0, 0.25, 0), Vector3(w, 2.5, 3.6), wall)
	for x: float in [-1.0, 1.0]:  # rough corner stones under timber posts
		for z: float in [-1.0, 1.0]:
			for i in 3:
				k.box(Vector3(x * (w * 0.5 - 0.1), 0.2 + i * 0.36, z * 1.7), Vector3(0.5 - 0.14 * (i % 2), 0.36, 0.36 + 0.14 * (i % 2)), Pal.STONE_MID.lightened(0.10 + 0.05 * sin(i * 2.0 + x)))
			k.box(Vector3(x * (w * 0.5 - 0.02), 1.28, z * 1.78), Vector3(0.2, 1.47, 0.2), trim)
	for z: float in [-1.0, 1.0]:
		k.box(Vector3(0, 2.5, z * 1.8), Vector3(w + 0.5, 0.24, 0.24), trim.lightened(0.05))
		for x: float in [-0.4, 0.0, 0.4]:  # beam ends below the eaves
			k.box(Vector3(x * w, 2.62, z * 2.02), Vector3(0.18, 0.18, 0.4), trim.darkened(0.1))
	k.gable(Vector3(0, 2.7, 0), Vector3(w + 0.7, 1.7, 4.6), roof, wall)
	k.planks(Vector3(0.5, 0.25, 1.79), Vector3(1.0, 1.85, 0.14), 4, trim.lightened(0.06))
	for y: float in [0.6, 1.6]:
		k.box(Vector3(0.42, y, 1.87), Vector3(0.75, 0.08, 0.04), Pal.INK.lightened(0.2))
	k.blob(Vector3(0.86, 1.15, 1.89), Vector3.ONE * 0.05, Pal.BRASS)
	k.box(Vector3(0.5, 2.1, 1.82), Vector3(1.4, 0.22, 0.26), trim.lightened(0.1))
	k.box(Vector3(0.5, 0.05, 2.25), Vector3(1.5, 0.2, 0.8), Pal.STONE)
	for o: Array in [[Vector3(-1.2, 1.15, 1.8), 0.0], [Vector3(w * 0.5, 1.15, 0.6), PI * 0.5], [Vector3(-w * 0.5, 1.15, -0.4), -PI * 0.5]]:
		k.at = Transform3D(Basis(Vector3.UP, o[1]), o[0])
		k.box(Vector3(0, -0.06, 0.0), Vector3(0.95, 1.05, 0.1), trim)
		k.box(Vector3(0, 0.03, 0.03), Vector3(0.75, 0.86, 0.1), Color(0.99, 0.83, 0.45, 0.25))
		k.box(Vector3(0, 0.42, 0.06), Vector3(0.8, 0.06, 0.1), trim)
		k.box(Vector3(0, -0.2, 0.18), Vector3(1.05, 0.2, 0.32), trim.lightened(0.12))
		for j in 4:
			k.blob(Vector3(-0.36 + j * 0.24, 0.05, 0.18), Vector3(0.13, 0.12, 0.13), [Color("ef6a93"), Color("ffd15c")][(j + v) % 2], Color("4f9a48"), 0.0, 0, 6, 4)
	k.at = Transform3D.IDENTITY
	k.box(Vector3(-w * 0.28, 3.4, -0.7), Vector3(0.6, 1.5, 0.6), wall.darkened(0.08))
	k.box(Vector3(-w * 0.28, 4.85, -0.7), Vector3(0.8, 0.16, 0.8), roof.darkened(0.1))
	if v % 2 == 0:  # cloth awning on poles
		k.face(Vector3(-0.3, 2.25, 1.85), Vector3(1.6, 2.25, 1.85), Vector3(1.6, 1.85, 3.1), Vector3(-0.3, 1.85, 3.1), Color("f3c562"), Color("e59a45"))
		for x: float in [-0.25, 1.55]:
			k.box(Vector3(x, 0, 3.05), Vector3(0.08, 1.88, 0.08), trim)
	k.lathe(Vector3(-w * 0.5 - 0.4, 0, 1.7), [Vector2(0.2, 0), Vector2(0.38, 0.35), Vector2(0.26, 0.75), Vector2(0.32, 0.85)], Color("c06a44"), 10)

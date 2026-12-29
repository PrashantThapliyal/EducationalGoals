extends AssetSource
## The boat lift tower, its wheel and platform. The platform rests at height 0.5 and one step of the lift is 0.45,
## so the marks up the front post run to 7.7. `ledge` is a separate asset that stands at the height to reach.


func names() -> Array[String]:
	return ["boat_lift", "ledge", "lens"]


func build() -> void:
	var w := Color("9b6440")
	if variant == 1:
		k.planks(Vector3(1.5, -0.24, 0), Vector3(3.0, 0.24, 2.6), 7, w.lightened(0.18))
		for x: float in [1.9, 2.7]:
			k.box(Vector3(x, -9.0, 0.9), Vector3(0.24, 8.8, 0.24), w.darkened(0.1))
			k.box(Vector3(x, -9.0, -0.9), Vector3(0.24, 8.8, 0.24), w.darkened(0.1))
		k.box(Vector3(0.05, -0.2, 0), Vector3(0.12, 0.24, 2.6), Pal.BRASS)
		return
	if variant == 2:  # the lighthouse lens in its cradle
		k.box(Vector3.ZERO, Vector3(1.9, 0.16, 1.5), w.lightened(0.15))
		k.lathe(Vector3(0, 0.16, 0), [Vector2(0.3, 0), Vector2(0.34, 0.12), Vector2(0.62, 0.4), Vector2(0.74, 0.8), Vector2(0.62, 1.2), Vector2(0.3, 1.46), Vector2(0, 1.5)], Color(0.80, 0.95, 0.96, 0.75), 10, Color(0, 0, 0, -1), false)
		for y: float in [0.5, 1.12]:
			k.lathe(Vector3(0, 0.16 + y, 0), [Vector2(0.66, -0.04), Vector2(0.78, -0.04), Vector2(0.78, 0.04), Vector2(0.66, 0.04)], Pal.BRASS, 16, Color(0, 0, 0, -1), false)
		return
	k.box(Vector3(0, -1.0, 0), Vector3(5.4, 1.2, 5.0), Pal.STONE_MID)
	for i in 5:
		rune(i, Transform3D(Basis.IDENTITY, Vector3(-1.8 + i * 0.9, -0.14, 2.5)), 0.42)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(x * 1.9, 0, z * 1.7), Vector3(0.42, 10.4, 0.42), w)
			k.box(Vector3(x * 1.9, 0, z * 1.7), Vector3(0.6, 0.5, 0.6), Pal.STONE, 0.9)
		for i in 4:
			k.at = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(x * 1.9, 0.5 + i * 2.4, -1.7))
			k.box(Vector3.ZERO, Vector3(0.14, 4.2, 0.14), w.darkened(0.12))
			k.at = Transform3D.IDENTITY
	for y: float in [10.2]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(0, y, z * 1.7), Vector3(4.2, 0.26, 0.26), w.lightened(0.06))
	for y: float in [3.3, 6.7, 10.2]:
		k.box(Vector3(0, y, -1.7), Vector3(4.2, 0.26, 0.26), w.lightened(0.06))
		k.box(Vector3(-1.9, y, 0), Vector3(0.26, 0.26, 3.6), w.lightened(0.06))
	k.gable(Vector3(0, 10.4, 0), Vector3(5.2, 1.5, 4.8), Pal.TERRACOTTA, w.lightened(0.15))
	for i in 17:  # steps to read the height by
		k.box(Vector3(-1.9 + 0.36, 0.46 + i * 0.45, 1.86), Vector3(0.7 if i % 5 == 0 else 0.4, 0.07, 0.06), Pal.PAPER)
	var turning: MeshInstance3D = wheel("spin", Vector3(-2.6, 2.4, 0.6), 1.3, Pal.BRASS, true)
	turning.rotation.y = PI * 0.5
	var p := MeshKit.new()
	p.planks(Vector3(0, -0.22, 0), Vector3(3.2, 0.22, 3.0), 7, w.lightened(0.16))
	for x: float in [-1.0, 1.0]:
		p.tube([Vector3(x * 1.5, 0, -1.3), Vector3(x * 1.5, 1.0, -1.3)], [0.05, 0.05], w, Color(0, 0, 0, -1), 5)
	p.tube([Vector3(-1.5, 1.0, -1.3), Vector3(1.5, 1.0, -1.3)], [0.05, 0.05], w, Color(0, 0, 0, -1), 5)
	part(p, "platform", Vector3(0, 0.5, 0))

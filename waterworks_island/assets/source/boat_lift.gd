extends AssetSource
## The boat lift tower, its wheel and platform.


func names() -> Array[String]:
	return ["boat_lift"]


func build() -> void:
	var w := Color("9b6440")
	k.box(Vector3(0, -1.0, 0), Vector3(5.4, 1.2, 5.0), Pal.STONE_MID)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(x * 1.9, 0, z * 1.7), Vector3(0.36, 8.2, 0.36), w)
		for i in 3:
			k.at = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(x * 1.9, 0.5 + i * 2.5, -1.7))
			k.box(Vector3.ZERO, Vector3(0.14, 4.2, 0.14), w.darkened(0.12))
			k.at = Transform3D.IDENTITY
	for y: float in [2.7, 5.4, 8.1]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(0, y, z * 1.7), Vector3(4.2, 0.26, 0.26), w.lightened(0.06))
		for x: float in [-1.0, 1.0]:
			k.box(Vector3(x * 1.9, y, 0), Vector3(0.26, 0.26, 3.6), w.lightened(0.06))
	k.gable(Vector3(0, 8.3, 0), Vector3(5.2, 1.5, 4.8), Pal.TERRACOTTA, w.lightened(0.15))
	for i in 11:  # steps to read the height by
		k.box(Vector3(2.12, 0.6 + i * 0.7, 1.7), Vector3(0.1, 0.09, 0.5 if i % 5 == 0 else 0.3), Pal.PAPER)
	var turning: MeshInstance3D = wheel("spin", Vector3(-2.6, 3.0, 0.0), 1.5, Pal.BRASS, true)
	turning.rotation.y = PI * 0.5
	var p := MeshKit.new()
	p.box(Vector3(0, 0, 0), Vector3(3.2, 0.22, 3.0), w.lightened(0.2))
	for x: float in [-1.0, 1.0]:
		p.tube([Vector3(x * 1.4, 0.2, 0), Vector3(0, 3.0, 0)], [0.03, 0.03], Pal.INK, Color(0, 0, 0, -1), 5)
	part(p, "platform", Vector3(0, 0.3, 0))

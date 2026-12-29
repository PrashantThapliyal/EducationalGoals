extends AssetSource
## The orchard well and fruit crates.


func names() -> Array[String]:
	return ["orchard_well"]


func build() -> void:
	ring(Vector3(1, 0, 0), 1.1, 0.35, 0.85, Pal.STONE, 18)
	pool(Vector3(1, 0.7, 0), 1.12)
	rune_ring(Vector3(1, 0.45, 0), 1.455, 10, 0.34, GOLD)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(1 + 1.25 * side, 0, 0), Vector3(0.26, 2.6, 0.26), Color("8a5836"))
	k.gable(Vector3(1, 2.5, 0), Vector3(3.4, 0.8, 1.9), Pal.TERRACOTTA, Color("8a5836"))
	k.tube([Vector3(-0.3, 2.2, 0), Vector3(2.3, 2.2, 0)], [0.09, 0.09], Color("a9713f"))
	k.tube([Vector3(1, 2.2, 0), Vector3(1, 1.5, 0)], [0.02, 0.02], Pal.INK, Color(0, 0, 0, -1), 5)
	k.cylinder(Vector3(1, 1.15, 0), 0.17, 0.36, Color("a9713f"), 0.21)
	for i in 3:
		k.move(3.3, 0, -1.6 + i * 1.1, i * 0.5)
		k.box(Vector3.ZERO, Vector3(0.95, 0.5, 0.7), Color("b98350"), 1.08)
		for j in 6:
			k.blob(Vector3(-0.28 + 0.28 * (j % 3), 0.52, -0.14 + 0.28 * (j / 3)), Vector3(0.14, 0.14, 0.14), Color("ffa642"), Color("e06a2c"), 0.0, 0, 7, 5)
	k.at = Transform3D.IDENTITY

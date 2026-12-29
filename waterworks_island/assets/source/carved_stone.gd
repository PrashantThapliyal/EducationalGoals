extends AssetSource
## A standing stone with a carved pattern, hidden around the island.


func names() -> Array[String]:
	return ["carved_stone"]


func build() -> void:
	k.box(Vector3(0, -0.3, 0), Vector3(1.6, 0.5, 1.0), Pal.STONE_MID, 0.9)
	k.boulder(Vector3(0.75, 0.05, 0.35), Vector3(0.34, 0.24, 0.3), Pal.STONE_MID, 4)
	k.boulder(Vector3(-0.8, 0.0, -0.2), Vector3(0.3, 0.3, 0.3), Pal.STONE_MID, 7)
	k.box(Vector3(0, 0.2, 0), Vector3(1.15, 1.6, 0.42), Pal.STONE, 0.86)
	k.box(Vector3(0, 1.76, 0), Vector3(1.16, 0.2, 0.54), Pal.STONE.lightened(0.05), 0.8)
	for s: float in [0.0, PI]:
		rune(int(s), Transform3D(Basis(Vector3.UP, s), Vector3(0, 1.52, 0.185 * cos(s))), 0.26)
	rune(2, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.95, -0.2)), 0.7)
	for i in 16:
		k.box(Vector3(-0.3 + 0.2 * (i % 4), 0.55 + 0.2 * (i / 4), 0.19), Vector3(0.15, 0.15, 0.06), GOLD if i % 4 < 2 else Pal.STONE_DARK)

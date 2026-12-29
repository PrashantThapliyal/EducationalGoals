extends AssetSource
## A standing stone with a carved pattern, hidden around the island.


func names() -> Array[String]:
	return ["carved_stone"]


func build() -> void:
	k.box(Vector3(0, -0.3, 0), Vector3(1.5, 0.5, 0.9), Pal.STONE_MID)
	k.box(Vector3(0, 0.2, 0), Vector3(1.1, 1.5, 0.36), Pal.STONE, 0.86)
	k.lathe(Vector3(0, 1.7, 0), [Vector2(0.3, 0), Vector2(0.24, 0.2), Vector2(0, 0.3)], Pal.STONE.lightened(0.05), 8)
	for i in 16:
		k.box(Vector3(-0.3 + 0.2 * (i % 4), 0.55 + 0.2 * (i / 4), 0.16), Vector3(0.15, 0.15, 0.06), Pal.BRASS if i % 4 < 2 else Pal.STONE_DARK)

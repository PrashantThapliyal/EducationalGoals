extends AssetSource
## The brass ladle for the baths.


func names() -> Array[String]:
	return ["ladle"]


func build() -> void:
	k.tube([Vector3(0, 0, 0), Vector3(0.2, 0.7, 0), Vector3(0.12, 0.85, 0)], [0.045, 0.035, 0.035], Pal.BRASS_DARK)
	k.lathe(Vector3(-0.16, -0.2, 0), [Vector2(0.0, -0.12), Vector2(0.2, -0.05), Vector2(0.27, 0.14), Vector2(0.23, 0.14), Vector2(0.0, 0.02)], Pal.BRASS, 14)

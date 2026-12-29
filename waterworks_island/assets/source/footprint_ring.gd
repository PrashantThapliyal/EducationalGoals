extends AssetSource
## The ring that shows where she was sent.


func names() -> Array[String]:
	return ["footprint_ring"]


func build() -> void:
	k.lathe(Vector3.ZERO, [Vector2(0.42, 0.02), Vector2(0.55, 0.05), Vector2(0.62, 0.02)], Color("fff6c8"), 24)

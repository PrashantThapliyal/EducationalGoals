extends AssetSource
## The domed bath house.


func names() -> Array[String]:
	return ["bath_house"]


func build() -> void:
	var s := Color("ead9bd")
	k.lathe(Vector3.ZERO, [Vector2(6.2, -0.8), Vector2(6.2, 0.14), Vector2(5.9, 0.2), Vector2(0, 0.2)], Color("d7b48a"), 28, Color(0, 0, 0, -1), false)
	ring(Vector3(0, 0.2, 0), 3.0, 0.45, 0.4, Color("5aa9a4"))
	pool(Vector3(0, 0.45, 0), 3.02)
	for i in 8:
		var a: float = TAU * (i + 0.5) / 8.0
		column(Vector3(cos(a) * 4.9, 0.2, sin(a) * 4.9), 3.5, 0.24, s)
	k.lathe(Vector3(0, 3.8, 0), [Vector2(4.3, 0), Vector2(5.5, 0), Vector2(5.5, 0.4), Vector2(4.8, 0.45)], s.lightened(0.03), 28, Color(0, 0, 0, -1), false)
	var dome := PackedVector2Array()
	for i in 7:  # open at the top, so the steam gets out
		var a: float = i / 6.0 * 1.15
		dome.append(Vector2(cos(a) * 4.8, 0.45 + sin(a) * 2.6))
	k.lathe(Vector3(0, 3.8, 0), dome, Color("3f8f98"), 28, Color("67bdb6"))
	for side: float in [-1.0, 1.0]:
		k.at = Transform3D(Basis(Vector3.UP, 0.0), Vector3(side * 1.6, 0.2, 4.0))
		k.lathe(Vector3.ZERO, [Vector2(0.25, 0), Vector2(0.55, 0.5), Vector2(0.45, 1.0), Vector2(0.25, 1.2), Vector2(0.36, 1.35)], Pal.HOT if side < 0 else Pal.COLD, 14)
	k.at = Transform3D.IDENTITY
	for i in 6:
		mark("steam%d" % i, Vector3(cos(i * 2.1) * 1.6, 1, sin(i * 2.1) * 1.6))

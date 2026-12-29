extends AssetSource
## The gear missing from the boat lift.


func names() -> Array[String]:
	return ["gear"]


func build() -> void:
	for i in 10:
		var a: float = TAU * i / 10.0
		k.at = Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * 0.42)
		k.box(Vector3(0, -0.07, 0), Vector3(0.18, 0.14, 0.16), Pal.BRASS_DARK)
	k.at = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.07))
	k.lathe(Vector3.ZERO, [Vector2(0.16, 0), Vector2(0.42, 0), Vector2(0.42, 0.14), Vector2(0.16, 0.14), Vector2(0.16, 0)], Pal.BRASS, 20, Color(0, 0, 0, -1), false)

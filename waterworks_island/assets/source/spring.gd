extends AssetSource
## The spring: a fountain bowl under a stone arch.


func names() -> Array[String]:
	return ["spring"]


func build() -> void:
	var s := Pal.STONE
	ring(Vector3.ZERO, 2.3, 0.5, 0.45, s)
	pool(Vector3(0, 0.3, 0), 2.32)
	k.lathe(Vector3(0, -0.4, 0), [Vector2(0.7, 0), Vector2(0.45, 0.5), Vector2(0.36, 1.2), Vector2(0.95, 1.5), Vector2(1.0, 1.62), Vector2(0.8, 1.6), Vector2(0.2, 1.45)], s.lightened(0.05), 16)
	mark("fountain", Vector3(0, 0.0, 0))
	for side: float in [-1.0, 1.0]:  # an arch over the spring
		column(Vector3(2.9 * side, 0, -2.4), 4.6, 0.36)
	k.box(Vector3(0, 4.6, -2.4), Vector3(7.6, 0.55, 1.0), s.lightened(0.04))
	k.box(Vector3(0, 5.15, -2.4), Vector3(6.4, 0.3, 0.8), s.darkened(0.06))
	k.lathe(Vector3(0, 5.45, -2.4), [Vector2(0.5, 0), Vector2(0.32, 0.4), Vector2(0.0, 1.2)], Pal.WATER, 10)
	k.box(Vector3(4.6, 0, -1.2), Vector3(0.9, 1.6, 0.9), s.darkened(0.1), 0.9)  # a broken column
	k.move(5.6, 0.3, 0.8, 0.7)
	k.at = k.at.rotated_local(Vector3.BACK, 1.45)
	k.lathe(Vector3.ZERO, [Vector2(0.4, 0), Vector2(0.36, 2.0)], s.darkened(0.05), 10)
	k.at = Transform3D.IDENTITY

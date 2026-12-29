extends AssetSource
## The lighthouse.


func names() -> Array[String]:
	return ["lighthouse"]


func build() -> void:
	k.lathe(Vector3.ZERO, [Vector2(4.2, -1.0), Vector2(3.9, 0.3), Vector2(3.6, 0.35), Vector2(0, 0.35)], Pal.STONE_MID, 20, Color(0, 0, 0, -1), false)
	for i in 9:
		var a: float = TAU * (i + 0.5) / 9.0
		k.boulder(Vector3(cos(a) * 3.9, 0.0, sin(a) * 3.9), Vector3(0.75, 0.6, 0.6), Pal.STONE_MID.darkened(0.05), i)
	rune_ring(Vector3(0, 1.1, 0), 2.27, 10, 0.5)
	var r: float = 2.3
	for i in 6:
		var r2: float = r - 0.17
		var c: Color = Color("f6ead4") if i % 2 == 0 else Color("cf5a40")
		k.lathe(Vector3(0, 0.35 + i * 1.75, 0), [Vector2(r, 0), Vector2(r2, 1.75)], c, 22)
		r = r2
	k.lathe(Vector3(0, 10.85, 0), [Vector2(1.3, 0), Vector2(1.95, 0.25), Vector2(1.95, 0.45), Vector2(0, 0.45)], Pal.STONE, 22, Color(0, 0, 0, -1), false)
	for i in 14:
		var a: float = TAU * i / 14.0
		k.box(Vector3(cos(a) * 1.82, 11.3, sin(a) * 1.82), Vector3(0.07, 0.6, 0.07), Pal.INK.lightened(0.2))
	k.lathe(Vector3(0, 11.9, 0), [Vector2(1.76, -0.04), Vector2(1.86, 0), Vector2(1.76, 0.04)], Pal.INK.lightened(0.2), 22)
	k.lathe(Vector3(0, 11.3, 0), [Vector2(0.95, 0), Vector2(0.95, 1.5)], Color(1.0, 0.9, 0.55, 0.0), 14)
	for i in 7:
		var a: float = TAU * i / 7.0
		k.box(Vector3(cos(a) * 0.98, 11.3, sin(a) * 0.98), Vector3(0.09, 1.5, 0.09), Pal.INK.lightened(0.15))
	k.lathe(Vector3(0, 12.8, 0), [Vector2(1.35, 0), Vector2(1.1, 0.3), Vector2(0.5, 0.95), Vector2(0.12, 1.2), Vector2(0.1, 1.7), Vector2(0, 1.8)], Color("2f7484"), 18)
	k.box(Vector3(0, 0.35, 2.12), Vector3(1.0, 1.9, 0.3), Color("6b4030"))
	for i in 3:
		k.box(Vector3(0, 3.6 + i * 2.5, 2.05 - i * 0.24), Vector3(0.5, 0.85, 0.2), Color(1.0, 0.84, 0.45, 0.2))
	mark("lamp", Vector3(0, 12.05, 0))

extends AssetSource
## The two urns that pour into a bath, and the round tub used for samples and lamp oil.
## The tub's inside is radius 0.95, from height 0.1 to 0.8.


func names() -> Array[String]:
	return ["urn_hot", "urn_cold", "tub"]


func build() -> void:
	if variant == 2:
		k.lathe(Vector3.ZERO, [Vector2(1.0, -0.4), Vector2(1.18, 0.1), Vector2(1.2, 0.72), Vector2(1.24, 0.86), Vector2(0.98, 0.86), Vector2(0.95, 0.1), Vector2(0, 0.1)], Color("cfc2ad"), 24, Color(0, 0, 0, -1), false)
		for i in 12:
			var a: float = TAU * i / 12.0
			k.box(Vector3(cos(a) * 1.19, 0.34, sin(a) * 1.19), Vector3(0.12, 0.16, 0.12), Color("4f93a8"))
		pool(Vector3(0, 0.72, 0), 0.97)
		return
	var c: Color = Pal.HOT if variant == 0 else Pal.COLD
	k.lathe(Vector3.ZERO, [Vector2(0.5, 0), Vector2(0.52, 0.14), Vector2(0, 0.14)], Pal.STONE_MID, 16, Color(0, 0, 0, -1), false)
	k.lathe(Vector3(0, 0.14, 0), [Vector2(0.28, 0), Vector2(0.62, 0.55), Vector2(0.6, 0.85), Vector2(0.3, 1.2), Vector2(0.28, 1.34), Vector2(0.42, 1.5), Vector2(0.32, 1.5), Vector2(0.2, 1.3)], c, 18)
	k.lathe(Vector3(0, 0.14, 0), [Vector2(0.625, 0.62), Vector2(0.64, 0.68), Vector2(0.625, 0.74)], Pal.PAPER, 18)
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.32, 1.36, 0), Vector3(s * 0.66, 1.42, 0), Vector3(s * 0.72, 1.1, 0), Vector3(s * 0.56, 0.86, 0)], [0.055, 0.055, 0.055, 0.055], c.darkened(0.2), Color(0, 0, 0, -1), 6)

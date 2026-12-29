extends AssetSource
## A glass-sided cistern for a channel puzzle, the brass ring that marks how much it needs, and the spout that feeds a bed.
## The game adds the glass and the water. The inside runs from height 0.16 to 1.56, radius 0.36.


func names() -> Array[String]:
	return ["cistern", "level_ring", "spout"]


func build() -> void:
	match variant:
		0:
			k.lathe(Vector3.ZERO, [Vector2(0.50, -0.3), Vector2(0.50, 0.1), Vector2(0.44, 0.16), Vector2(0, 0.16)], Pal.STONE_MID, 20, Color(0, 0, 0, -1), false)
			k.lathe(Vector3(0, 1.56, 0), [Vector2(0.36, 0), Vector2(0.46, 0.0), Vector2(0.46, 0.1), Vector2(0, 0.1)], Pal.STONE, 20, Color(0, 0, 0, -1), false)
			for i in 4:
				var a: float = TAU * (i + 0.5) / 4.0
				k.box(Vector3(cos(a) * 0.4, 0.1, sin(a) * 0.4), Vector3(0.05, 1.5, 0.05), Pal.STONE_DARK)
		1:
			k.lathe(Vector3.ZERO, [Vector2(0.38, -0.045), Vector2(0.47, -0.045), Vector2(0.47, 0.045), Vector2(0.38, 0.045)], Pal.BRASS, 24, Color(0, 0, 0, -1), false)
			for s: float in [-1.0, 1.0]:
				k.at = Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(s * 0.47, 0, 0))
				k.lathe(Vector3.ZERO, [Vector2(0.11, 0), Vector2(0.0, 0.2)], Pal.BRASS.lightened(0.2), 8)
		2:
			ring(Vector3.ZERO, 0.38, 0.12, 0.3, Pal.STONE, 18)
			pool(Vector3(0, 0.24, 0), 0.39)
			k.lathe(Vector3.ZERO, [Vector2(0.16, 0), Vector2(0.1, 0.42), Vector2(0.2, 0.55), Vector2(0.05, 0.55)], Pal.STONE.lightened(0.05), 12)
			mark("fountain", Vector3(0, 0.2, 0))

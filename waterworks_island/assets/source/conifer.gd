extends AssetSource
## Mountain pines and garden cypress.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["pine_0", "pine_1", "cypress"]


func build() -> void:
	var v: int = variant
	var bark := Color(Color("7a5039"), 0.0)
	var tall: bool = v == 2
	var h: float = [4.4, 3.4, 4.6][v]
	k.tube([Vector3(0, -0.4, 0), Vector3(0, h * 0.5, 0)], [0.2, 0.12], bark)
	if tall:
		k.lathe(Vector3.ZERO, [Vector2(0.05, 0.35), Vector2(0.5, 0.9), Vector2(0.62, 1.7), Vector2(0.52, 2.9), Vector2(0.27, 4.0), Vector2(0, 4.8)], Color("2f6f4a"), 9, Color("7db35a"))
	else:
		for i in 4:
			var t: float = i / 4.0
			var y: float = 0.8 + (h - 0.8) * t
			var r: float = 1.25 * (1.0 - t * 0.72)
			k.lathe(Vector3(0, y, 0), [Vector2(0.1, 0.02), Vector2(r, -0.16), Vector2(r * 0.55, 0.42), Vector2(0.0, 1.15)], Color("2e6b50"), 9, Color("6fae62"))

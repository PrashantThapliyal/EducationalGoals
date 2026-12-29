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
		k.canopy([[0.0, 1.35, 0.0, 0.6, 1.0], [0.05, 2.5, 0.03, 0.52, 1.05], [-0.02, 3.65, 0.0, 0.34, 1.05]], Color("86bb5c"), Color("245f4a"), 2, 0.3)
		return
	for i in 5:  # layered boughs with drooping points
		var t: float = i / 5.0
		var y: float = 0.75 + (h - 0.7) * t
		var r: float = 1.4 * (1.0 - t * 0.74)
		var from: int = k._v.size()
		k.lathe(Vector3(0, y, 0), [Vector2(0.1, 0.1), Vector2(r, -0.2), Vector2(r * 0.5, 0.42), Vector2(0.0, 1.15)], Color("22594b"), 16, Color("79b765"))
		for q in range(from, k._v.size()):
			var p: Vector3 = k._v[q]
			var out: float = Vector2(p.x, p.z).length() / r
			var tooth: float = 0.5 + 0.5 * cos(atan2(p.z, p.x) * 8.0 + i * PI)
			var pull: float = 1.0 - 0.26 * tooth * smoothstep(0.55, 1.0, out)
			k._v[q] = Vector3(p.x * pull, p.y + 0.16 * tooth * smoothstep(0.55, 1.0, out), p.z * pull)

extends AssetSource
## One tuft of grass.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["grass"]


func build() -> void:
	for i in 5:  # curved blades, two pieces each; every normal points up so a tuft is lit like the ground it stands on
		var a: float = i * 1.35
		var d := Vector3(cos(a), 0, sin(a))
		var s: Vector3 = d.cross(Vector3.UP) * 0.045
		var h: float = 0.56 - 0.06 * i
		var mid: Vector3 = d * 0.1 + Vector3(0, h * 0.6, 0)
		var n: int = k._v.size()
		for p: Array in [[d * 0.03 - s, 0.0], [d * 0.03 + s, 0.0], [mid + s * 0.75, 0.6], [mid - s * 0.75, 0.6], [d * 0.27 + Vector3(0, h, 0), 1.0]]:
			k.vertex(p[0], Vector3.UP, Color("4f9447").lerp(Color("b9d766"), p[1]))
		k._i.append_array([n, n + 1, n + 2, n, n + 2, n + 3, n + 3, n + 2, n + 4])

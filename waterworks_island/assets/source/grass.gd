extends AssetSource
## One tuft of grass.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["grass"]


func build() -> void:
	for i in 4:
		var a: float = i * 1.7
		var d := Vector3(cos(a), 0, sin(a))
		var s: Vector3 = d.cross(Vector3.UP) * 0.05
		var tip: Vector3 = d * 0.22 + Vector3(0, 0.5 - 0.06 * i, 0)
		k.tri(d * 0.04 - s, d * 0.04 + s, tip, Color("86b653"), Vector3.UP)
		for j in 3:
			var n: int = k._n.size() - 3 + j
			k._n[n] = Vector3(0, 1, 0)
			k._c[n] = Color("9dc75c") if j == 2 else Color("5fa045")

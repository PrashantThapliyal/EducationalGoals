extends AssetSource
## Shrubs of the dry island: lavender for the terraces, silver agave for the rest.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 keeps its own colour.


func names() -> Array[String]:
	return ["lavender", "agave"]


func build() -> void:
	if variant == 0:
		k.blob(Vector3(0, 0.12, 0), Vector3(0.42, 0.22, 0.42), Color("7fa06a"), Color(0, 0, 0, -1), 0.2, 3, 8, 5)
		for i in 13:
			var a: float = i * 2.4
			var r: float = 0.08 + 0.028 * i
			var top := Vector3(cos(a) * r * 1.4, 0.62 - r * 0.35, sin(a) * r * 1.4)
			k.tube([Vector3(cos(a) * r * 0.6, 0.1, sin(a) * r * 0.6), top], [0.014, 0.012], Color("7fa06a"), Color(0, 0, 0, -1), 3)
			var c := Color("9a7fd0") if i % 3 else Color("b79be0")
			c.a = 0.0
			k.blob(top + Vector3(0, 0.07, 0), Vector3(0.042, 0.13, 0.042), c, Color(0, 0, 0, -1), 0.0, 0, 5, 4)
		return
	for i in 15:
		var a: float = i * 2.4
		var up: float = 0.35 + 0.05 * i
		var d := Vector3(cos(a), up, sin(a)).normalized()
		var side := Vector3(-sin(a), 0, cos(a)) * 0.09
		var c := Color("8fb3a0") if i % 2 else Color("a4c2ab")
		c.a = 0.35
		var mid: Vector3 = d * 0.42
		k.face(side * 0.6, -side * 0.6, mid - side, mid + side, c.darkened(0.15), c)
		k.tri(mid + side, mid - side, d * 0.95 + Vector3(0, -0.06, 0), c.lightened(0.1), Vector3.UP + d)

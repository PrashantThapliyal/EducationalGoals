extends AssetSource
## Orchard tree, without its fruit.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["fruit_tree"]


func build() -> void:
	var bark := Color(Color("7a5039"), 0.0)
	k.tube([Vector3(0, -0.4, 0), Vector3(0, 0.1, 0), Vector3(0.08, 1.2, 0), Vector3(0, 1.7, 0)], [0.27, 0.19, 0.14, 0.1], bark)
	var balls: Array = [[0.0, 2.5, 0.0, 0.95, 0.75]]
	for i in 5:
		var a: float = TAU * i / 5.0
		balls.append([cos(a) * 0.72, 1.95 + 0.15 * (i % 2), sin(a) * 0.72, 0.78, 0.68])
	k.canopy(balls, Color("aed75c"), Color("3a7c48"), 3, 0.34)

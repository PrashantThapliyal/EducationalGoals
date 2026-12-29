extends AssetSource
## Broad village trees.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["tree_0", "tree_1", "tree_2"]


func build() -> void:
	var v: int = variant
	var bark := Color(Color("7a5039"), 0.0)
	var h: float = [2.1, 2.7, 1.7][v]
	var bend: float = [0.25, -0.2, 0.35][v]
	k.tube([Vector3(0, -0.4, 0), Vector3(0, 0.15, 0), Vector3(bend * 0.4, h * 0.6, 0.05), Vector3(bend, h + 0.5, 0)], [0.34, 0.23, 0.17, 0.12], bark, bark.lightened(0.08))
	k.tube([Vector3(bend * 0.4, h * 0.6, 0), Vector3(bend * 0.4 + 0.7, h + 0.3, 0.3)], [0.11, 0.06], bark)
	k.tube([Vector3(bend * 0.4, h * 0.7, 0), Vector3(bend * 0.4 - 0.6, h + 0.4, -0.3)], [0.1, 0.06], bark)
	var hi := Color("82b354")
	var lo := Color("3c7a42")
	for b: Array in [[0.0, 0.9, 0.0, 1.35], [0.95, 0.45, 0.4, 0.95], [-0.9, 0.55, -0.35, 1.0], [0.1, 0.4, -0.95, 0.9], [-0.25, 0.35, 0.95, 0.9], [0.3, 1.75, 0.1, 0.85]]:
		k.blob(Vector3(bend + b[0], h + b[1], b[2]), Vector3(b[3], b[3] * 0.8, b[3]), hi, lo, 0.13, v * 3 + int(b[3] * 10), 9, 6)

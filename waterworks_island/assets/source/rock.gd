extends AssetSource
## Boulders.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["rock_0", "rock_1", "rock_2"]


func build() -> void:
	var v: int = variant
	var c := Color(Color("a98c7c"), 0.0)
	for b: Array in [[0.0, 0.2, 0.0, 0.95, 0.72], [0.75, 0.05, 0.35, 0.55, 0.42], [-0.55, 0.0, 0.6, 0.45, 0.35]].slice(0, 1 + v):
		k.blob(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[3] * 0.85), c.lightened(0.22), c.darkened(0.32), 0.3, v * 5 + int(b[3] * 9), 7, 5)

extends AssetSource
## A wild flower.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["wildflower"]


func build() -> void:
	k.tube([Vector3.ZERO, Vector3(0.03, 0.4, 0)], [0.013, 0.01], Color("4f9a48"), Color(0, 0, 0, -1), 4)
	for i in 5:
		var a: float = TAU * i / 5.0
		k.blob(Vector3(0.03 + cos(a) * 0.075, 0.42, sin(a) * 0.075), Vector3(0.062, 0.024, 0.062), Color.WHITE, Color("f0dcea"), 0.0, 0, 6, 3)
	k.blob(Vector3(0.03, 0.435, 0), Vector3(0.04, 0.03, 0.04), Color("ffc93f"), Color(0, 0, 0, -1), 0.0, 0, 6, 3)

extends AssetSource
## Flowering bushes.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["bush_0", "bush_1"]


func build() -> void:
	var v: int = variant
	for i in 4:
		var a: float = i * 1.9 + v
		k.blob(Vector3(cos(a) * 0.42, 0.28 + 0.07 * i, sin(a) * 0.42), Vector3(0.52, 0.44, 0.52), Color("8fc256"), Color("3d7d45"), 0.12, i + v * 4, 8, 5)
	var bloom: Color = [Color("ef6a93"), Color("ffd15c")][v]
	for i in 11:
		var a: float = i * 2.4
		var y: float = 0.35 + 0.05 * i
		var r: float = sqrt(maxf(0.05, 1.0 - pow((y - 0.35) / 0.62, 2.0))) * 0.86
		k.blob(Vector3(cos(a) * r, y, sin(a) * r), Vector3(0.085, 0.085, 0.085), bloom, bloom.darkened(0.15), 0.0, 0, 6, 4)

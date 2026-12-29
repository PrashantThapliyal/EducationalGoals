extends AssetSource
## The fruit for one orchard tree, which appears when the orchard is mended.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["oranges"]


func build() -> void:
	for i in 11:
		var a: float = i * 2.399
		var y: float = 1.45 + 0.13 * i
		var r: float = 1.4 - pow(absf(y - 1.95), 1.5) * 0.75
		k.blob(Vector3(cos(a) * r, y, sin(a) * r), Vector3(0.14, 0.14, 0.14), Color(1.0, 0.69, 0.29, 0.04), Color(0.91, 0.41, 0.18, 0.04), 0.0, 0, 7, 5)

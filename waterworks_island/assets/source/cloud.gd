extends AssetSource
## The bank of mist that hides an island that cannot be reached yet.


func names() -> Array[String]:
	return ["mist"]


func build() -> void:
	for i in 15:
		var a: float = i * 2.399
		var r: float = 0.62 * sqrt(i)
		k.blob(Vector3(cos(a) * r, 0.5 + 0.5 * sin(i * 1.7), sin(a) * r), Vector3(1.25, 0.8, 1.1), Color("fbfdf8"), Color("b9d5d8"), 0.0, 0, 11, 7)

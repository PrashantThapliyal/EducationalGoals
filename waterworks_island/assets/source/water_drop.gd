extends AssetSource
## One drop of fountain spray.


func names() -> Array[String]:
	return ["water_drop"]


func build() -> void:
	k.blob(Vector3.ZERO, Vector3(0.06, 0.09, 0.06), Color("d9fbff"), Color("7fdcee"), 0.0, 0, 6, 4)

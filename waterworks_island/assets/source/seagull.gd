extends AssetSource
## A gull: two wings that flap (named left and right).


func names() -> Array[String]:
	return ["seagull"]


func build() -> void:
	k.blob(Vector3.ZERO, Vector3(0.08, 0.08, 0.27), Color("fffdf6"), Color("cfd8d8"), 0.0, 0, 7, 5)
	k.tube([Vector3(0, 0.02, 0.25), Vector3(0, 0.0, 0.36)], [0.03, 0.005], Color("f0a53c"), Color(0, 0, 0, -1), 5)
	for s: float in [-1.0, 1.0]:
		var w := MeshKit.new()
		w.face(Vector3(0, 0, 0.14), Vector3(0.45 * s, 0.06, 0.12), Vector3(0.45 * s, 0.06, -0.08), Vector3(0, 0, -0.13), Color("fffdf6"))
		w.face(Vector3(0.45 * s, 0.06, 0.12), Vector3(0.9 * s, 0.0, -0.08), Vector3(0.9 * s, 0.0, -0.1), Vector3(0.45 * s, 0.06, -0.08), Color("c3ced2"))
		part(w, "left" if s < 0 else "right")

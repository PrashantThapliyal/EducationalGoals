extends AssetSource
## Butterflies in three colours, with wings named left and right.


func names() -> Array[String]:
	return ["butterfly_0", "butterfly_1", "butterfly_2"]


func build() -> void:
	var c: Color = [Color("ffb43d"), Color("f2709c"), Color("7fc7f0")][variant]
	k.blob(Vector3.ZERO, Vector3(0.012, 0.012, 0.07), Pal.INK, Pal.INK, 0.0, 0, 5, 4)
	for s: float in [-1.0, 1.0]:
		var w := MeshKit.new()
		w.face(Vector3(0, 0, 0.05), Vector3(0.12 * s, 0, 0.14), Vector3(0.16 * s, 0, 0.05), Vector3(0, 0, -0.01), c)
		w.face(Vector3(0, 0, 0.0), Vector3(0.12 * s, 0, 0.02), Vector3(0.09 * s, 0, -0.1), Vector3(0, 0, -0.05), c.darkened(0.12))
		part(w, "left" if s < 0 else "right")

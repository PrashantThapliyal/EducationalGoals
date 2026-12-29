extends AssetSource
## The trowel found on the beach.


func names() -> Array[String]:
	return ["trowel"]


func build() -> void:
	k.tube([Vector3(0, 0.15, 0), Vector3(0, 0.62, 0)], [0.07, 0.06], Color("b0523a"))
	k.box(Vector3(0, -0.05, 0), Vector3(0.06, 0.25, 0.06), Color("8d9aa6"))
	k.at = Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO)
	k.lathe(Vector3.ZERO, [Vector2(0.24, 0), Vector2(0.26, 0.12), Vector2(0.17, 0.38), Vector2(0, 0.6)], Color("dfe8ec"), 6)
	for i in k._v.size():
		if k._v[i].y < 0.0:
			k._v[i].z *= 0.25

extends AssetSource
## Three stepped fields and a water wheel.


func names() -> Array[String]:
	return ["terraces"]


func build() -> void:
	for i in 3:
		var y: float = 0.15 + 0.62 * (2 - i)
		var z: float = (i - 1) * 2.7
		k.box(Vector3(-0.6, -0.5, z), Vector3(8.4, y + 0.5, 2.7), Pal.STONE_MID.lightened(0.06 * i))
		k.box(Vector3(-0.6, y, z + 0.05), Vector3(7.9, 0.1, 2.15), Color("7b5138"))
		for row in 3:
			var crop := MeshKit.new()
			for c in 9:
				var o := Vector3(-3.6 + c * 0.9, 0, 0)
				match i:
					0:
						for b in 4:
							crop.tube([o, o + Vector3(cos(b * 1.6) * 0.18, 0.62, sin(b * 1.6) * 0.18)], [0.03, 0.008], Color("d8b23c"), Color("ffe07a"), 4)
					1:
						for b in 5:
							var a: float = b * 1.26
							crop.blob(o + Vector3(cos(a) * 0.13, 0.16, sin(a) * 0.13), Vector3(0.15, 0.17, 0.15), Color("9bd05a"), Color("4c9a4b"), 0.0, 0, 6, 4)
					2:
						crop.tube([o, o + Vector3(0, 0.55, 0)], [0.03, 0.02], Color("5b9a45"), Color(0, 0, 0, -1), 4)
						for b in 3:
							crop.blob(o + Vector3(cos(b * 2.1) * 0.13, 0.3 + b * 0.1, sin(b * 2.1) * 0.13), Vector3(0.085, 0.085, 0.085), Color("ea5b45"), Color("b7352f"), 0.0, 0, 6, 4)
			part(crop, "grow%d%d" % [i, row], Vector3(-0.6, y + 0.1, z - 0.65 + row * 0.68))
	k.move(4.7, 0, -2.2)
	k.box(Vector3.ZERO, Vector3(1.5, 2.0, 1.5), Pal.STONE, 0.94)
	rune(3, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.735, 1.0, 0)), 0.8)
	k.box(Vector3(0, 2.0, 0), Vector3(1.7, 0.25, 1.7), Pal.STONE.lightened(0.05))
	k.at = Transform3D.IDENTITY
	wheel("spin", Vector3(4.7, 1.5, -1.3), 1.15, Color("9b6440"))

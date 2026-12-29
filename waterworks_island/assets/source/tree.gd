extends AssetSource
## Broad village trees.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["tree_0", "tree_1", "tree_2"]


func build() -> void:
	var v: int = variant
	var bark := Color(Color("7a5039"), 0.0)
	var h: float = [2.1, 2.7, 1.7][v]
	var bend: float = [0.25, -0.2, 0.35][v]
	k.tube([Vector3(0, -0.4, 0), Vector3(0, 0.15, 0), Vector3(bend * 0.4, h * 0.6, 0.05), Vector3(bend, h + 0.5, 0)], [0.46, 0.27, 0.20, 0.13], bark, bark.lightened(0.08))
	k.tube([Vector3(bend * 0.4, h * 0.6, 0), Vector3(bend * 0.4 + 0.7, h + 0.3, 0.3)], [0.11, 0.06], bark)
	k.tube([Vector3(bend * 0.4, h * 0.7, 0), Vector3(bend * 0.4 - 0.6, h + 0.4, -0.3)], [0.1, 0.06], bark)
	k.canopy([[bend, h + 0.8, 0.0, 1.35, 1.1], [bend + 0.95, h + 0.4, 0.4, 0.95], [bend - 0.9, h + 0.5, -0.35, 1.0], [bend + 0.1, h + 0.35, -0.95, 0.9], [bend - 0.25, h + 0.3, 0.95, 0.9], [bend + 0.3, h + 1.6, 0.1, 0.9]], Color("a5cf56"), Color("2f7350"), v * 3)

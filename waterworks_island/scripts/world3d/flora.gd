class_name Flora
extends RefCounted
## How plants and stones are placed: how many shapes each kind has, how wide its trunk is for walking round.

const VARIANTS: Dictionary = {"tree": 3, "palm": 2, "pine": 2, "cypress": 1, "bush": 2, "rock": 3, "fruit_tree": 1, "shell": 1, "lavender": 1, "agave": 1}
const TRUNK_RADIUS: Dictionary = {"tree": 0.45, "palm": 0.35, "pine": 0.4, "cypress": 0.5, "rock": 0.95, "fruit_tree": 0.4}


## Draws one mesh in many places with a single call.
static func swarm(mesh: Mesh, material: Material, places: Array[Transform3D], shadow: bool = true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


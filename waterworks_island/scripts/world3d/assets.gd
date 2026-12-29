class_name Assets
extends RefCounted
## Gets models by name from assets/models. Every model is its own .glb file: replace a file with a
## better one of the same name and part names, and the game uses it. See assets/README.md.

const FOLDER := "res://assets/models/%s.glb"


static func scene(called: String, material: Material) -> Node3D:
	var n: Node3D = (load(FOLDER % called) as PackedScene).instantiate()
	dress(n, material)
	return n


static func dress(n: Node, material: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = material
	for c in n.get_children():
		dress(c, material)


static func mesh(called: String) -> Mesh:
	var n: Node = (load(FOLDER % called) as PackedScene).instantiate()
	var found: Array[Node] = n.find_children("*", "MeshInstance3D", true, false)
	var m: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else (found[0] as MeshInstance3D).mesh
	n.free()
	return m

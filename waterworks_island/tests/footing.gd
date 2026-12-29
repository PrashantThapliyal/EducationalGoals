extends Node
## Looks for anywhere she can stand and be sunk into something: godot --headless --path . res://tests/footing.tscn
## At every half metre she can reach, nothing solid may be drawn between her shins and her chest.
## Thin rails and posts along the jetty and the bridge are left out.

const HIGH := 0.3


func _ready() -> void:
	GameState.persist = false
	GameState.reset()
	GameState.items = ["trowel", "ladle", "gear"]
	var island := Island.new()
	add_child(island)
	await get_tree().process_frame
	var solids: Array = []
	for n: MeshInstance3D in island.find_children("*", "MeshInstance3D", true, false):
		if n.is_visible_in_tree() and _counts(n, island):
			var t: TriangleMesh = n.mesh.generate_triangle_mesh()
			if t:
				solids.append([t, n.global_transform.affine_inverse(), n.global_transform * n.mesh.get_aabb()])
	var tried: int = 0
	var sunk: int = 0
	for a in range(-172, 173):
		for b in range(-172, 173):
			var p := Vector2(a, b) * 0.5
			if not island.terrain.can_stand(p) or island.terrain.push_out(p, 0.32).distance_to(p) > 0.02:
				continue
			tried += 1
			var y: float = island.terrain.floor_at(p)
			for s: Array in solids:
				var box: AABB = s[2]
				if box.end.y < y + HIGH or box.position.y > y + 1.2 or not Rect2(box.position.x, box.position.z, box.size.x, box.size.z).has_point(p):
					continue
				if not (s[0] as TriangleMesh).intersect_segment(s[1] * Vector3(p.x, y + 1.2, p.y), s[1] * Vector3(p.x, y + HIGH, p.y)).is_empty():
					sunk += 1
					print("FAIL  she sinks into something at %s" % p)
					break
	print("%d places to stand, %d sunk" % [tried, sunk])
	get_tree().quit(1 if sunk or tried < 1000 or solids.size() < 100 else 0)


func _counts(n: MeshInstance3D, island: Island) -> bool:
	if n.mesh == null or n == island._sea or n.material_override == island._mats["ground"] or island._streams.any(func(s: Dictionary) -> bool: return s["node"] == n):
		return false
	var p: Node = n
	while p != island:
		if p is Person or p is Footfall or p is Boat or p is Trail or p is Wonders or p.name in ["jetty", "bridge"]:
			return false
		p = p.get_parent()
	return true

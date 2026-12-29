extends SceneTree
## godot --headless --path . -s res://tools/bake_assets.gd -- [name ...]
## Builds models from assets/source and writes assets/models/<name>.glb plus assets/catalog.json.
## With names, only those sources are built, so one asset can be worked on alone.

func _init() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	var file := "res://assets/catalog.json"
	var catalog: Dictionary = {}
	if FileAccess.file_exists(file) and not only.is_empty():
		catalog = JSON.parse_string(FileAccess.get_file_as_string(file))
	for f in DirAccess.get_files_at("res://assets/source"):
		if not f.ends_with(".gd") or (not only.is_empty() and not only.has(f.get_basename())):
			continue
		var script: GDScript = load("res://assets/source/" + f)
		var count: int = script.new().names().size()
		for v in count:
			var a: AssetSource = script.new()
			a.variant = v
			a.build()
			var called: String = a.names()[v]
			var node: Node3D = a.finish()
			node.name = called
			var tris: int = 0
			var mat := StandardMaterial3D.new()  # so that Blender and other viewers show the colours
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 1.0
			for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				tris += m.mesh.surface_get_array_index_len(0) / 3
				m.mesh.surface_set_material(0, mat)
			_own(node, node)
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			if doc.append_from_scene(node, state) != OK or doc.write_to_filesystem(state, ProjectSettings.globalize_path("res://assets/models/%s.glb" % called)) != OK:
				printerr("could not write ", called)
				quit(1)
				return
			catalog[called] = {"source": f, "triangles": tris, "parts": node.find_children("*", "", true, false).size()}
			node.free()
	var out := FileAccess.open(file, FileAccess.WRITE)
	out.store_string(JSON.stringify(catalog, " ", true) + "\n")
	print("%d assets in the catalogue" % catalog.size())
	quit()


func _own(n: Node, owner_: Node) -> void:
	for c in n.get_children():
		c.owner = owner_
		_own(c, owner_)

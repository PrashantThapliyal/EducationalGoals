extends Node
## Walks the whole path without drawing: she must reach the gate, never sink, and the camera must stay above ground
## and out of the houses. Usage: godot --headless --fixed-fps 60 --path . tests/route.tscn
func _ready() -> void:
	var w: Node3D = load("res://main.tscn").instantiate()
	add_child(w)
	var bad := 0
	var walked := [0]
	for old in [false, true]:
		w.her.position = w._on(Vector2(-1, 30))
		if old: w._switch()
		var steps := [0]
		w.her.stepped.connect(func() -> void: steps[0] += 1)
		var k := 1
		var t := 0.0
		var close := 9.0
		var slide: Array[float] = []
		while k < w.land.path.size() and t < 60.0:
			var here: Vector2 = w._flat(w.her)
			if here.distance_to(w.land.path[k]) < 1.0:
				k += 1
				continue
			var d: Vector2 = (w.land.path[k] - here).normalized()
			w.script_move = Vector3(d.x, d.y, 1.0)
			await get_tree().process_frame
			t += 1.0 / 60.0
			var cam: Vector3 = w._cam.position
			var ground: float = w.land.at(Vector2(cam.x, cam.z))
			close = minf(close, cam.distance_to(w.her.position + Vector3(0, 1.35, 0)))
			if cam.y < ground + 0.2: bad += 1
			if absf(w.her.position.y - w.land.at(here)) > 0.45: bad += 1
			for s: Vector3 in w.solids:
				if s.z > 1.4 and Vector2(cam.x - s.x, cam.z - s.y).length() < s.z: bad += 1
		w.script_move = Vector3(0, 0, 1)
		for i in 60: await get_tree().process_frame
		print("current" if old else "new", " reached ", k, "/", w.land.path.size(), " in ", snappedf(t, 0.1), " s, steps heard ", steps[0], ", nearest camera ", snappedf(close, 0.01), ", gate offered ", w._act.visible)
		if k < w.land.path.size() or steps[0] < 20: bad += 1
	if w.her.kit == false: w._switch()
	# a slow walk and a sprint must be heard too
	for pace: Array in [[0.0, "walk"], [2.0, "sprint"]]:
		w.her.position = w._on(Vector2(-1, 30))
		walked[0] = 0
		var count := func() -> void: walked[0] += 1
		w.her.stepped.connect(count)
		for i in 240:
			w.script_move = Vector3(-0.1, -1, pace[0])
			await get_tree().process_frame
		w.her.stepped.disconnect(count)
		print(pace[1], " steps in 4 s: ", walked[0])
		if walked[0] < 5: bad += 1
	w.script_move = Vector3(0, 0, 1)
	w._open_gate()
	for i in 60 * 10: await get_tree().process_frame
	print("fields watered ", w._hill.get_shader_parameter("watered"), ", crops ", w._crops.size(), " dry ", w._crops[0].get_shader_parameter("dry"))
	w._jump_now()
	for i in 90: await get_tree().process_frame
	print("landed ", w.her.grounded, "  problems ", bad)
	get_tree().quit(1 if bad else 0)

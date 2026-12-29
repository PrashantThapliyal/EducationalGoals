extends Node
## Walks her through the place by script and saves pictures. Usage: godot --path . tests/shots.tscn -- <folder> <part>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var w: Node3D = load("res://main.tscn").instantiate()
	add_child(w)
	var snap := func(n: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [a[0], n], 0.9)
	var go := func(x: float, z: float, turn: float) -> void:
		w.her.position = w._on(Vector2(x, z)); w._facing = turn; w.her.rotation.y = turn; w._yaw = turn - PI; w._vel = Vector2.ZERO; w._camera(10.0)
	match a[1]:
		"places":
			for p: Array in [["start", -1.0, 30.0, PI], ["bend", 3.0, 13.0, PI], ["house", -6.0, 6.0, -2.0], ["tree", 1.0, 1.0, PI + 0.5], ["fields", 0.0, -9.0, PI], ["back", 0.0, -12.0, 0.3]]:
				go.call(p[1], p[2], p[3])
				for i in 12: await get_tree().process_frame
				await snap.call(p[0])
		"gate":
			go.call(0.0, -19.8, PI)
			for i in 5: await get_tree().process_frame
			w._open_gate()
			for i in 6:
				await get_tree().create_timer(1.6).timeout
				await snap.call("gate%d" % i)
		"old":
			go.call(1.0, 0.0, PI)
			w._switch()
			w.script_move = Vector3(-0.2, -1.0, 1.0)
			for i in 40: await get_tree().process_frame
			await snap.call("old")
			print("triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		"moves":
			w._cam.queue_free(); var c := Camera3D.new(); w._cam = c; w.add_child(c); c.current = true; w.set_process(false)
			c.fov = 30
			for p: Array in [["idle", "", 0.0], ["walk", "", 1.5], ["jog", "", 4.0], ["sprint", "", 6.6], ["kneel", "Fixing_Kneeling", 0.0], ["dance", "Dance", 0.0]]:
				go.call(2.0, 20.0, 0.9)
				if p[1] != "": w.her.act(p[1])
				w.her.speed = p[2]
				w.her.look_at_point = Vector3.INF
				c.position = w.her.position + Vector3(0.6, 1.1, 5.2); c.look_at(w.her.position + Vector3(0, 0.85, 0))
				w.her.set_process(false)
				for i in 30: w.her._process(0.033)
				for k in 5:
					for i in 4: w.her._process(0.033)
					await get_tree().process_frame
					await snap.call("%s%d" % [p[0], k])
	get_tree().quit()

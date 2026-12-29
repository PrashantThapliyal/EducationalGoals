extends Node3D
func _ready() -> void:
	GameState.persist = false
	GameState.reset()
	Sfx.muted = true
	RenderingServer.render_loop_enabled = false
	var t0 := Time.get_ticks_msec()
	var i := Island.new(); add_child(i); i.dusk = 0.0
	print("built in ", Time.get_ticks_msec() - t0, " ms")
	var a := OS.get_cmdline_user_args()
	if a.has("wet"):
		for id in i.bloom: i.bloom[id] = 1.0
		i.refresh.call(); i.bloom["garden"]=1.0
	for v in [["start",Vector3.ZERO,Vector3.ZERO],["over",Vector3(0,2,0),Vector3(40,55,85)],["village",Vector3(6,4,22),Vector3(24,12,46)],["spring",Vector3(-6,13,-30),Vector3(4,18,-14)],["terr",Vector3(-34,8,-8),Vector3(-26,13,8)],["bath",Vector3(27,10,-17),Vector3(20,13,-1)],["lift",Vector3(42,6,9),Vector3(30,9,24)],["light",Vector3(-46,9,50),Vector3(-24,9,42)],["garden",Vector3(1,5,7),Vector3(10,10,20)],["orch",Vector3(-27,6,21),Vector3(-16,10,34)]]:
		if a.size() > 1 and not a.has(v[0]): continue
		if v[0] != "start": i.view(v[1], v[2])
		for q in 40: await get_tree().process_frame
		i._camera(100.0); 
		RenderingServer.render_loop_enabled = true
		for q in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/look/i_%s.png" % v[0])
		if v[0]=="over": print("tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		RenderingServer.render_loop_enabled = false
	get_tree().quit()

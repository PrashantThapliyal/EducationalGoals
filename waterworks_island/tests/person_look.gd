extends Node3D
func _ready() -> void:
	var mat := ShaderMaterial.new(); mat.shader = preload("res://shaders/solid.gdshader")
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 0.7, 0); l.light_energy=1.3; l.shadow_enabled=true; add_child(l)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color("7fb0a8"); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color("9ab0d0"); e.environment.ambient_light_energy=0.55; add_child(e)
	var f := MeshInstance3D.new(); f.mesh=PlaneMesh.new(); f.mesh.size=Vector2(20,20); add_child(f)
	var c := Camera3D.new(); add_child(c); c.fov=30; c.position=Vector3(0,1.3,9.5); c.look_at(Vector3(0,0.9,0))
	var set := [["player",0.0,"",0.0],["player",1.6,"",1.2],["player",6.0,"",1.4],["player",6.0,"",3.6],["player",0.0,"kneel",0.6],["player",0.0,"cheer",0.0],["spring",0,"",0.4],["terraces",0,"wave",-0.3]]
	for i in set.size():
		var p := Person.make(set[i][0], mat); add_child(p); p.position=Vector3((i-3.5)*0.95,0,0); p.speed=set[i][1]; p.pose=set[i][2]; p.rotation.y=set[i][3]
	await get_tree().create_timer(1.13).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/look/p1.png")
	c.position=Vector3(-3.3,1.5,1.6); c.look_at(Vector3(-3.3,1.42,0))
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/look/p2.png")
	get_tree().quit()

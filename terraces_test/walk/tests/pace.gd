extends SceneTree
## Measures how fast the planted foot travels backwards in each loop, which is the speed she must move for no sliding.
func _initialize() -> void:
	_measure()

func _measure() -> void:
	var r: Node = load("res://assets/anim/moves.glb").instantiate()
	root.add_child(r)
	var s: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]
	var a: AnimationPlayer = r.find_children("*", "AnimationPlayer", true, false)[0]
	await process_frame
	for n in ["Walk", "Jog_Fwd", "Sprint"]:
		a.play(n)
		var len_: float = a.get_animation(n).length
		var v: Array[float] = []
		var low := 9.0
		for side in ["L", "R"]:
			var last := Vector3.INF
			for i in 121:
				a.seek(len_ * i / 120.0, true)
				a.advance(0.0)
				s.force_update_all_bone_transforms()
				var p: Vector3 = s.get_bone_global_pose(s.find_bone("DEF-toe." + side)).origin
				low = minf(low, s.get_bone_global_pose(s.find_bone("DEF-foot." + side)).origin.y)
				if last.is_finite() and p.y < 0.035:
					v.append((last.z - p.z) / (len_ / 120.0))
				last = p
		v.sort()
		print(n, " length ", len_, " planted ", v.size(), " median ", v[v.size() / 2] if v.size() else 0.0, " lowest ankle ", low)
	quit()

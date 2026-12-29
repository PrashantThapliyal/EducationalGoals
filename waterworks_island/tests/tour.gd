extends Node
## Pictures from around the island, for checking looks: godot --path . --fixed-fps 60 res://tests/tour.tscn -- --shots=/folder [--mended=3] [--set=paths|walk|moves]

const SETS := {
	"paths": [["trowel", 14.5, 45.5, -1.0, 0.0], ["guide", 11.5, 45.5, 0.9, 0.0], ["crabs", 22, 47, -1.8, 0.2], ["gulls", -8, 47, 0.3, 0.0], ["stones", -33.5, 8, 1.0, 0.0], ["chimes", 41.6, -4, 0.9, 0.0], ["view", -29.5, -31, 0.0, 3.0], ["frogs", 34.5, 16, 0.3, 0.1]],
	"walk": [["village", 9, 38, 0.1, 0.0], ["fork", 6, 16, 0.2, 0.0], ["gorge", -4, -11, 0.0, 0.0], ["terraces", -20, -1, 0.9, 0.0], ["orchard", -19, 37, 0.3, 0.0], ["baths", 28, -6, 0.1, 0.0], ["lift", 40, 18, -0.2, 0.0], ["lighthouse", -46, 64, 0.9, 0.0], ["idle", 11, 41, 0.6, 7.0]],
}



## Close pictures of how she moves.
func _moves(island: Island, shots: String) -> void:
	island.active = true
	island.zoom = 4.2
	island.pitch = 0.2
	island.place_player(Vector2(9, 40), 0.0)
	island.yaw = 0.0
	await get_tree().create_timer(6.5).timeout
	var to: Vector3 = island.above(GameState.next_goal(), 0.0)
	island.yaw = atan2(to.x - island.pos.x, to.z - island.pos.y)
	await _picture(island, shots + "/shade.png")
	island.zoom = 6.0
	island.yaw = 1.4
	island.place_player(Vector2(-14, 45.5), PI * 0.5)
	for key in [KEY_W, KEY_SHIFT]:
		_key(key, true)
	await get_tree().create_timer(1.0).timeout
	await _picture(island, shots + "/sprint.png")
	for key in [KEY_W, KEY_SHIFT]:
		_key(key, false)
	await get_tree().create_timer(0.12).timeout
	await _picture(island, shots + "/skid.png")
	island.jump_held = true
	island.jump()
	await get_tree().create_timer(0.35).timeout
	await _picture(island, shots + "/jump.png")
	await get_tree().create_timer(0.5).timeout
	await _picture(island, shots + "/land.png")


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _picture(island: Island, path: String) -> void:
	island.snap_camera()
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false


func _ready() -> void:
	var shots: String = "/tmp"
	var mended: int = 0
	var which: String = "paths"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		elif a.begins_with("--mended="):
			mended = int(a.trim_prefix("--mended="))
		elif a.begins_with("--set="):
			which = a.trim_prefix("--set=")
	RenderingServer.render_loop_enabled = false  # drawing only for pictures; needs --fixed-fps
	GameState.persist = false
	GameState.reset()
	GameState.runs["story"] = {}
	for id: String in ["spring", "terraces", "orchard", "bath", "lift", "lighthouse"].slice(0, mended):
		GameState.runs["story"][id] = GameState.stages_in(id, "story").size()
	if mended > 0:
		GameState.items = ["trowel", "ladle", "gear"]
	var island := Island.new()
	add_child(island)
	await get_tree().create_timer(1.2).timeout
	if which == "moves":
		await _moves(island, shots)
		get_tree().quit()
		return
	for s: Array in SETS[which]:
		var yaw: float = s[3]
		island.active = true
		island.place_player(Vector2(s[1], s[2]), yaw + PI)
		island.yaw = yaw
		island.release_view()
		island.snap_camera()
		await get_tree().create_timer(0.6 + s[4]).timeout
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, s[0]])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()

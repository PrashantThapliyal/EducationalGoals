extends Node
## Frame times in the heaviest scene, the fully mended island, drawing every frame. It needs a window and nothing else running:
## godot --path . --resolution 1920x1080 res://tests/speed.tscn [-- --limit=16.6]   (limit: slowest median allowed, in ms)

const SPOTS := {"village": Vector2(9, 40), "viewpoint": Vector2(-29.5, -31), "baths": Vector2(28, -6)}


func _ready() -> void:
	var limit: float = 16.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--limit="):
			limit = float(a.trim_prefix("--limit="))
	GameState.persist = false
	GameState.reset()
	GameState.runs["story"] = {}
	for id: String in GameState.sites:
		GameState.runs["story"][id] = GameState.stages_in(id, "story").size()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var island := Island.new()
	add_child(island)
	island.active = true
	var slow: bool = false
	for spot: String in SPOTS:
		island.place_player(SPOTS[spot], 0.0)
		await get_tree().create_timer(1.5).timeout
		var ms: Array[float] = []
		var last: int = Time.get_ticks_usec()
		var end: int = last + 3000000
		while last < end:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			ms.append((now - last) / 1000.0)
			last = now
		ms.sort()
		var mid: float = ms[ms.size() / 2]
		slow = slow or mid > limit
		print("%s %s: median %.1f ms, 99th %.1f ms, worst %.1f ms" % ["ok   " if mid <= limit else "FAIL ", spot, mid, ms[int(ms.size() * 0.99)], ms[-1]])
	get_tree().quit(1 if slow else 0)

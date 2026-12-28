extends Node
## Plays the whole demo with real mouse events and saves pictures along the way.
## godot --path . --fixed-fps 60 res://tests/playthrough.tscn -- --shots=/some/folder
## Drawing is switched off between pictures to save time, which needs --fixed-fps.

var main: Node
var shots: String = ""
var problems: int = 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
	RenderingServer.render_loop_enabled = false
	GameState.persist = false
	GameState.reset()
	Sfx.muted = true
	main = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(1.0)
	await shot("title")
	await click(Vector2(vs().x * 0.5, vs().y - 114))
	expect(main.island.active, "play button starts the game")
	await wait(0.6)
	await shot("start")
	# A real click on the ground walks there.
	var before: Vector2 = main.island.pos
	await click(vs() * 0.5 + Vector2(-90, 10))
	await wait(1.0)
	expect(main.island.pos != before, "clicking the ground walks")
	main.island._enter("spring")
	expect(main.puzzle == null, "the spring stays shut without the trowel")
	await go(main.island._items["trowel"])
	await wait(0.4)
	expect(GameState.items.has("trowel"), "walking over the trowel picks it up")
	await shot("trowel")
	for id: String in ["spring", "terraces", "orchard", "bath", "lift", "lighthouse"]:
		var item: String = GameState.sites[id].get("item", "")
		if item != "" and not GameState.items.has(item):
			await go(main.island._items[item])
			await wait(0.3)
		await visit(id)
		await solve(id)
		await wait(2.2)
		await shot(id + "_bloom")
		if id != "lighthouse":
			await until(func() -> bool: return main.island.active, 12.0)
	await wait(6.5)
	await shot("ending")
	await until(func() -> bool: return main.island.active, 20.0)
	await wait(1.2)
	await shot("restored")
	main.open_journal()
	await wait(0.4)
	await shot("journal")
	main.close_journal()
	await visit("garden")
	await wait(0.5)
	for p: Array in [[[0, 2], [1, 2], [2, 2], [3, 2], [4, 2], [5, 2], [6, 2]], [[2, 2], [2, 1], [2, 0], [3, 0], [4, 0]], [[2, 2], [2, 3], [2, 4], [3, 4], [4, 4]]]:
		await drag(p)
	await wait(1.6)
	await shot("garden")
	expect(main.puzzle.net.flow_at(Vector2i(6, 2)) == Vector2i(1, 3), "garden splits into thirds")
	await click(Vector2(51, 49))
	await wait(0.2)
	expect(main.puzzle == null and not GameState.garden.is_empty(), "garden closes and is kept")
	print("playthrough finished, %d problems" % problems)
	get_tree().quit(1 if problems else 0)


func vs() -> Vector2:
	return get_viewport().get_visible_rect().size


func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	problems += int(not ok)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func until(test: Callable, limit: float) -> void:
	var t: float = 0.0
	while not test.call() and t < limit:
		await get_tree().process_frame
		t += get_process_delta_time()
	if t >= limit:
		expect(false, "timed out")


func shot(name_: String) -> void:
	if shots == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, name_])
	RenderingServer.render_loop_enabled = false


func button(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


func move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


func click(at: Vector2) -> void:
	move(at)
	button(at, true)
	await get_tree().process_frame
	button(at, false)
	await get_tree().process_frame


func go(to: Vector2) -> void:
	expect(main.island.walk_to(to), "there is a path to %s" % to)
	await until(func() -> bool: return main.island._route.is_empty(), 15.0)


func visit(id: String) -> void:
	main.island.walk_to(main.island.site_at[id] + Vector2(0.6, 1.4), id)
	await until(func() -> bool: return main.puzzle != null, 15.0)
	await wait(0.5)


func drag(path: Array) -> void:
	var at := func(p: Array) -> Vector2: return main.puzzle.spot(Vector2(p[0], p[1])) + main.puzzle.size * 0.5
	move(at.call(path[0]))
	button(at.call(path[0]), true)
	for i in range(1, path.size()):
		move(at.call(path[i - 1]).lerp(at.call(path[i]), 0.6))
		await get_tree().process_frame
		move(at.call(path[i]))
		await get_tree().process_frame
	button(at.call(path[-1]), false)
	await get_tree().process_frame


func solve(id: String) -> void:
	var p: PuzzleView = main.puzzle
	for i in GameState.stages(id).size():
		var level: Dictionary = p.level()
		var o: Vector2 = p.size * 0.5
		await wait(0.3)
		match GameState.sites[id]["kind"]:
			"channel":
				for j in level["solution"].size():
					await drag(level["solution"][j])
					if j == 0 and level["solution"].size() > 1:
						if p._buttons.has("lens") and not p.lens:
							await click(p._buttons["lens"].position + Vector2(27, 27))
						await wait(0.9)
						await shot("%s_%d_part" % [id, i + 1])
			"mix":
				if i == 1:
					for k in 3:
						await click(o + p._urn(true) + Vector2(0, -20))
					await wait(0.8)
					await shot("bath_too_hot")
					p.show_hint = 3.0
				while p.mix.hot < int(level["solution"][0]):
					await click(o + p._urn(true) + Vector2(0, -20))
				while p.mix.cold < int(level["solution"][1]):
					await click(o + p._urn(false) + Vector2(0, -20))
			"lift":
				if p.lift.turns_locked:
					await shot("lift_gears")
					await click(o + p._gear_spot(int(level["solution"])))
				else:
					if i == 1:
						for t in 4:
							await click(p._buttons["plus"].position + Vector2(27, 27))
						await click(p._buttons["play"].position + Vector2(27, 27))
						await wait(1.9)
						await shot("lift_miss")
						await until(func() -> bool: return not p._running, 6.0)
						expect(not p.busy, "a wrong try is not accepted")
					while p.lift.turns < int(level["solution"]):
						await click(p._buttons["plus"].position + Vector2(27, 27))
				await click(p._buttons["play"].position + Vector2(27, 27))
		await until(func() -> bool: return p.busy, 6.0)
		expect(p.busy, "%s stage %d is solved by playing" % [id, i + 1])
		await wait(0.9)
		await shot("%s_%d" % [id, i + 1])
		await until(func() -> bool: return p._buttons["next"].visible, 4.0)
		await wait(0.5)
		if i == GameState.stages(id).size() - 1 or i == 0:
			await shot("%s_%d_reveal" % [id, i + 1])
		await click(p._buttons["next"].position + Vector2(34, 34))

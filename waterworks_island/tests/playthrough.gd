extends Node
## Plays the game with real mouse events and saves pictures along the way.
## godot --path . --fixed-fps 60 res://tests/playthrough.tscn -- --part=story --shots=/some/folder
## Parts: story and story2 (the first playthrough in two halves), or easy, normal, hard, extreme. They can run side by side.
## Drawing is switched off between pictures to save time, which needs --fixed-fps.

const ORDER: Array[String] = ["spring", "terraces", "orchard", "bath", "lift", "lighthouse"]

var main: Node
var shots: String = ""
var part: String = "story"
var problems: int = 0
var quick := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		elif a.begins_with("--part="):
			part = a.trim_prefix("--part=")
	RenderingServer.render_loop_enabled = false
	GameState.persist = false
	GameState.reset()
	Sfx.muted = true
	quick = part != "story"
	if part == "story2":
		GameState.runs["story"] = {}
		for id: String in ["spring", "terraces", "orchard"]:
			GameState.runs["story"][id] = GameState.stages_in(id, "story").size()
		GameState.items = ["trowel"]
	elif part != "story":
		GameState.runs["story"] = {}
		for id: String in ORDER:
			GameState.runs["story"][id] = GameState.stages_in(id, "story").size()
		GameState.items = ["trowel", "ladle", "gear"]
	main = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(1.0)
	await shot("chart")
	var isle: Vector2 = main.chart.camera.unproject_position(main.chart.place("waterworks") + Vector3(0, 0.8, 0))
	if part == "story":
		await _story(isle)
	elif part == "story2":
		await _second_half(isle)
	else:
		await _replay(isle)
	print("playthrough %s finished, %d problems" % [part, problems])
	get_tree().quit(1 if problems else 0)


func _story(isle: Vector2) -> void:
	expect(GameState.unlocked("waterworks") and not GameState.unlocked("harvest"), "only the first island is open")
	await click(main.chart.camera.unproject_position(main.chart.place("harvest") + Vector3(0, 0.8, 0)))
	await wait(0.5)
	expect(main.chart != null and main.chart.active, "a misty island stays shut")
	await click(isle)
	await wait(1.8)
	await shot("sailing")
	await until(func() -> bool: return main.island != null, 8.0)
	await wait(3.2)
	await shot("arriving")
	await until(func() -> bool: return main.tale != null, 15.0)
	for i in GameState.story["intro"].size():
		expect(main.tale != null and main.tale.at == i, "the opening reaches line %d" % (i + 1))
		await wait(2.6)
		await shot("intro_%d" % (i + 1))
		await click(vs() * 0.5)
	quick = true
	expect(main.tale == null and main.island.active, "the opening ends and play begins")
	await wait(1.6)
	await shot("jetty")
	# a real click on the ground walks there
	var before: Vector2 = main.island.pos
	await click(vs() * 0.5 + Vector2(0, -40))
	await wait(1.2)
	expect(main.island.pos.distance_to(before) > 1.0, "clicking the ground walks")
	await shot("running")
	main.island.jump()
	await wait(0.17)
	expect(main.island._y > main.island.terrain.floor_at(main.island.pos) + 0.25, "she can jump")
	await shot("jumping")
	await wait(0.8)
	var turned: float = main.island.yaw
	button(vs() * 0.5, true)
	for i in 12:
		move(vs() * 0.5 + Vector2(20 * i, 0), Vector2(20, 0))
		await get_tree().process_frame
	button(vs() * 0.5 + Vector2(220, 0), false)
	expect(absf(main.island.yaw - turned) > 0.5, "dragging turns the view")
	await wait(0.2)
	main.island.jump()
	await wait(0.3)
	expect(GameState.lesson == 3, "walking, looking and jumping are learned by doing them")
	await wait(0.8)
	await click(Vector2(126, 52))
	expect(main.map != null, "the map opens")
	await wait(0.3)
	await shot("map")
	await click(main.map.row(3).get_center())
	expect(main.map != null, "a place that is still shut cannot be picked")
	await click(main.map.spot(main.island.items["trowel"]))
	expect(main.map == null and main.island.walking(), "picking the trowel on the map sends her there")
	main.island._enter("spring")
	expect(main.puzzle == null, "the spring stays shut without the trowel")
	main.island.release_view()
	await go(main.island.items["trowel"])
	await wait(0.4)
	expect(GameState.items.has("trowel"), "walking over the trowel picks it up")
	await wait(1.6)
	await shot("look_ahead")
	await until(func() -> bool: return main.island.active, 10.0)
	await wait(0.6)
	await shot("on_the_way")
	await _mend_places(["spring", "terraces", "orchard"])


func _mend_places(places: Array) -> void:
	for id: String in places:
		var item: String = GameState.sites[id].get("item", "")
		if item != "" and not GameState.items.has(item):
			await go(main.island.items[item])
			await wait(0.3)
		await visit(id)
		await shot(id + "_place")
		await solve(id)
		await wait(2.2)
		await shot(id + "_bloom")
		if id != "lighthouse":
			await until(func() -> bool: return main.island.active, 30.0)


func _second_half(isle: Vector2) -> void:
	await click(isle)
	await until(func() -> bool: return main.island != null and main.island.active, 30.0)
	await _mend_places(["bath", "lift", "lighthouse"])
	await until(func() -> bool: return main.island.dusk > 0.99, 20.0)
	await wait(2.0)
	await shot("ending")
	await until(func() -> bool: return main.island.active, 30.0)
	await wait(1.2)
	await shot("restored")
	var stone: Vector2 = main.island._carvings[7]
	await go(stone)
	await wait(0.6)
	expect(GameState.carvings.has(7), "a carved stone is found by walking up to it")
	await shot("carving")
	await wait(1.0)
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
	await visit("boat", false)
	await until(func() -> bool: return main.chart != null and not main._busy, 20.0)
	await wait(0.6)
	expect(GameState.unlocked("harvest"), "every island is open after the first playthrough")
	await shot("chart_after")
	await click(isle)
	await wait(0.6)
	expect(main.levels != null, "a finished island offers four levels")
	await shot("levels")


func _replay(isle: Vector2) -> void:
	await click(isle)
	await wait(0.4)
	await click(main.levels.spot(GameState.LEVELS.find(part)))
	await until(func() -> bool: return main.island != null and main.island.active, 30.0)
	expect(GameState.run == part and not GameState.restored("spring"), "the island is dry again")
	for id in ORDER:
		var i: Island = main.island
		i.place_player(i.site_at[id] + (Landmark.STAND[id] as Vector2), 0.0)
		await wait(0.2)
		main.open_site(id)
		await wait(0.5)
		await solve(id)
		await until(func() -> bool: return main.island.active, 40.0)
		expect(GameState.restored(id), id + " is mended")
	expect(GameState.run_done(part), "the level is recorded as finished")


## Once the opening has been read by clicking, later talk is clicked away as it comes.
func _process(_delta: float) -> void:
	if quick and main and main.tale:
		main.tale.next()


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


func move(at: Vector2, by: Vector2 = Vector2.ZERO) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = by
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
	await until(func() -> bool: return not main.island.walking(), 40.0)
	expect(main.island.pos.distance_to(to) < 2.6, "she gets there")


func visit(id: String, puzzle: bool = true) -> void:
	expect(main.island.visit(id), "there is a path to " + id)
	await until(func() -> bool: return main.puzzle != null if puzzle else not main.island.active, 40.0)
	await wait(0.9)


func drag(path: Array) -> void:
	var at := func(p: Array) -> Vector2: return main.puzzle.over(Vector2(p[0], p[1]))
	move(at.call(path[0]))
	button(at.call(path[0]), true)
	for i in range(1, path.size()):
		move(at.call(path[i - 1]).lerp(at.call(path[i]), 0.6))
		await get_tree().process_frame
		move(at.call(path[i]))
		await get_tree().process_frame
	button(at.call(path[-1]), false)
	await get_tree().process_frame


func level_count(id: String) -> int:
	return GameState.stages(id).size()


func solve(id: String) -> void:
	for i in GameState.stages(id).size():
		var p: PuzzleView = main.puzzle
		var level: Dictionary = p.level()
		await wait(1.6)
		if level.has("guess"):
			await _solve_guess(p, id, i)
		elif level.has("compare"):
			await shot("%s_%d_compare" % [id, i + 1])
			await click(p.sample_at(0))
		else:
			match p.kind_of(i):
				"channel": await _solve_dig(p, level, id, i)
				"mix": await _solve_mix(p, level, id, i)
				"lift": await _solve_lift(p, level, id, i)
		await until(func() -> bool: return p.busy, 9.0)
		expect(p.busy, "%s stage %d is solved by playing" % [id, i + 1])
		await wait(1.0)
		await shot("%s_%d" % [id, i + 1])
		await until(func() -> bool: return p._buttons["next"].visible, 4.0)
		await wait(0.6)
		if i == GameState.stages(id).size() - 1 or i == 0 or level.has("compare") or level.has("guess"):
			await shot("%s_%d_reveal" % [id, i + 1])
		await click(p._buttons["next"].position + Vector2(34, 34))


func _solve_guess(p: PuzzleView, id: String, i: int) -> void:
	await shot("%s_%d_ask" % [id, i + 1])
	var c := Vector2(p._asked)
	button(p.over(c, 0.3), true)
	for k in 8:
		move(p.over(c, 0.16 + ChannelBed.GLASS * 0.0625 * (k + 1)))
		await get_tree().process_frame
	button(p.over(c, 0.16 + ChannelBed.GLASS * 0.5), false)
	expect(is_equal_approx(p.bed.guess.get(p._asked, 0.0), 0.5), "a guess can be dragged to half")
	expect(p.bed.levels.get(p._asked, 0.0) < 0.05, "no water before the guess is made")
	await wait(0.2)
	await shot("%s_%d_guess" % [id, i + 1])
	await click(p._play.position + Vector2(34, 34))


func _solve_dig(p: PuzzleView, level: Dictionary, id: String, i: int) -> void:
	for j in level["solution"].size():
		await drag(level["solution"][j])
		if j == 0 and level["solution"].size() > 1 and i == level_count(id) - 1:
			if p._buttons.has("lens") and not p.lens:
				await click(p._buttons["lens"].position + Vector2(27, 27))
			await wait(1.2)
			await shot("%s_%d_part" % [id, i + 1])


func _solve_mix(p: PuzzleView, level: Dictionary, id: String, i: int) -> void:
	var hot: int = int(level["solution"][0]) - (p.mix.fixed_hot if not p.mix.blended() else 0)
	if i == 2 and part == "story2":  # hold the urn down, then take it back
		button(p.urn_at(true), true)
		await wait(1.2)
		button(p.urn_at(true), false)
		expect(p.mix.hot > 3, "holding an urn keeps pouring")
		await click(p._buttons["reset"].position + Vector2(27, 27))
	var turns: int = 0
	while p.mix.made[0] < hot and turns < 60:
		turns += 1
		await click(p.urn_at(true))
	await click(p._buttons["hint"].position + Vector2(27, 27))
	await wait(0.8)
	await shot("%s_%d_hint" % [id, i + 1])
	while p.mix.made[1] < int(level["solution"][1]) and turns < 60:
		turns += 1
		await click(p.urn_at(false))


func _solve_lift(p: PuzzleView, level: Dictionary, id: String, i: int) -> void:
	if p.lift.turns_locked:
		await shot("%s_%d_gears" % [id, i + 1])
		await click(p._gear_spot(int(level["solution"])))
	else:
		if i == 1 and part == "story2":
			for t in 4:
				await click(p._buttons["plus"].position + Vector2(27, 27))
			await click(p._buttons["play"].position + Vector2(27, 27))
			await until(func() -> bool: return not p._running, 6.0)
			await wait(0.2)
			await shot("lift_miss")
			expect(not p.busy, "a wrong try is not accepted")
		for t in int(level["solution"]) - p.lift.turns:
			await click(p._buttons["plus"].position + Vector2(27, 27))
	await click(p._buttons["play"].position + Vector2(27, 27))

extends Node
## Plays the terraces through: walks up, enters, tries wrong and right cuts, comes back. Pictures if a folder is given.
## Usage: godot --fixed-fps 30 --path . tests/play.tscn -- [folder]
var w: Node3D
var bad := 0
var n := 0
var folder := ""

func snap(called: String) -> void:
	n += 1
	if folder == "": return
	RenderingServer.render_loop_enabled = true  # drawing is off while waiting; needs --fixed-fps
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/play%02d_%s.jpg" % [folder, n, called], 0.9)
	RenderingServer.render_loop_enabled = false

func wait(s: float) -> void:
	for i in int(s * 30): await get_tree().process_frame

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "BAD  ", what)
	if not ok: bad += 1

func cut(want: Array) -> void:
	for i in want.size():
		for j in w.puzzle.cut[i].size():
			if w.puzzle.cut[i][j] != (j < int(want[i])):
				# through the camera, as a tap would
				var at: Vector2 = w.puzzle._cam.unproject_position(Vector3(w.puzzle._side_x(i) + (j + 0.5) * SharePuzzle.NOTCH, 1.4, SharePuzzle.LOG_Z))
				var s: Vector2i = w.puzzle._spot(at)
				w.puzzle.toggle(s.x, s.y)

func press_until(word: String) -> void:
	for i in 300:
		if w.puzzle._go.visible and w.puzzle._go.text == word: return
		await get_tree().process_frame
	check(false, "waited for " + word)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	folder = a[0] if a.size() else ""
	w = load("res://main.tscn").instantiate()
	add_child(w)
	if folder != "": RenderingServer.render_loop_enabled = false
	w.her.position = w._on(Vector2(0, -9.2)); w._facing = PI; w._yaw = 0.0; w._camera(10.0)
	await wait(1.0)
	await snap("arrive")
	check(w._act.visible, "she is asked to help at the fields")
	w.enter()
	await wait(1.0)
	await snap("glide")
	await wait(3.0)
	check(w.puzzle != null and not w.world.visible, "the close-up is open")
	var p: SharePuzzle = w.puzzle
	await snap("intro1")
	p._press()
	await wait(0.5)
	cut([3, 2])
	check(p.opened() == [3, 2], "taps land on the right notches")
	await snap("cut1")
	p._press()
	await press_until("Change the log")
	await snap("wrong1")
	check(p.done == 0, "3 and 2 is not accepted")
	p._press(); cut([2, 3]); p._press()
	await wait(2.4)
	await snap("night")
	await press_until("Next")
	await wait(0.8)
	await snap("win1")
	check(p.done == 1, "2 and 3 is accepted")
	p._leave()
	await wait(3.0)
	await snap("island1")
	check(w.done == 1 and w.world.visible, "the island remembers")
	await wait(4.0)
	check(w.fields[1].lush == 1.0 and w.fields[4].lush == 1.0 and w.fields[0].lush < 0.5, "Ines's and Rosa's fields are green, Bram's is not")
	check(not w._film, "she can walk again")
	await snap("back1")
	w.enter()
	await wait(4.0)
	p = w.puzzle
	check(p.now == 1, "it opens at the next sub-level")
	await snap("intro2")
	p._press(); cut([2, 3])
	await snap("need2")
	p._press()
	await press_until("Change the log")
	await snap("spill2")
	check(p.done == 1 and p._words.text.contains("is a fair share"), "2 and 3 is called fair but spills")
	p._press(); cut([4, 6]); p._press()
	await press_until("Next"); p._press()
	await wait(0.3); p._press(); await wait(0.3); p._press()
	await press_until("Next")
	check(p.done == 3, "the log can be left alone in the dry spell")
	await snap("win3")
	p._press()
	await wait(0.5)
	await snap("intro4")
	p._press(); cut([2, 4, 6]); p._press()
	await press_until("Back to the island")
	await wait(0.6)
	await snap("win4")
	check(p.done == 4, "2, 4 and 6 is accepted")
	p._press()
	await wait(4.2)
	await snap("island4")
	await wait(3.0)
	check(w.fields.all(func(f: Field) -> bool: return f.lush == 1.0), "every field is green")
	w.enter()
	await wait(4.0)
	check(w.puzzle.now == 0 and w.puzzle.done == 4, "all four can be played again")
	w.puzzle._leave()
	await wait(3.0)
	check(w.done == 4 and not w._film, "leaving early keeps the progress")
	print("problems ", bad)
	RenderingServer.render_loop_enabled = true
	get_tree().quit(1 if bad else 0)

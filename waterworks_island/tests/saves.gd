extends Node
## Saving and loading, on a file of its own: godot --headless --path . res://tests/saves.tscn
## The player's real save is never touched.

const FILE := "user://test_save.json"

var problems: int = 0


func _ready() -> void:
	GameState.persist = true
	GameState.path = FILE
	_fresh()
	GameState.start_run("story")
	GameState.add_item("trowel")
	GameState.finish_stage("spring", 1)
	GameState.find_carving(3)
	GameState.untold("intro")
	GameState.lesson = 4
	GameState.save()
	_forget()
	GameState._load()
	expect(GameState.started and GameState.run == "story" and GameState.done("spring") == 2, "progress comes back")
	expect(GameState.items == ["trowel"] and GameState.carvings == [3], "finds come back")
	expect(GameState.lesson == 4 and not GameState.untold("intro"), "the story is not told twice")
	_write('{"run":"story","runs":{"story":{"spring":3}},"items":["trowel"],"started":true}')
	expect(GameState.restored("spring") and GameState.lesson == 0 and GameState.told.is_empty(), "a save from before the story still loads")
	for broken: String in ["", "{", "[]", "null", '{"run":"story","runs":']:
		_write(broken)
		expect(GameState.run == "story" and not GameState.started and GameState.next_goal() == "trowel", "a broken save starts afresh: '%s'" % broken)
	_fresh()
	expect(not GameState.finished() and not GameState.unlocked("harvest"), "a new game starts with one island")
	GameState.persist = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	print("saves finished, %d problems" % problems)
	get_tree().quit(1 if problems else 0)


func _fresh() -> void:
	GameState.reset()


## Empties what is in memory and leaves the file alone.
func _forget() -> void:
	GameState.persist = false
	GameState.reset()
	GameState.persist = true


func _write(text: String) -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	_forget()
	GameState._load()


func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	problems += int(not ok)

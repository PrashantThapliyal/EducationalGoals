extends Node
## Progress, saved after every change. The first playthrough is the "story" run; finishing it opens
## four difficulty runs, each with its own puzzles and its own record.

signal changed

const SAVE_PATH := "user://waterworks_save_3.json"
const LEVELS: Array[String] = ["easy", "normal", "hard", "extreme"]

var run: String = "story"        # story, easy, normal, hard or extreme
var runs: Dictionary = {}        # run -> {site id -> stages finished}
var items: Array = []
var carvings: Array = []         # indexes of carved stones found
var garden: Dictionary = {}
var started := false
var told: Array = []             # parts of the story already heard
var lesson: int = 0              # how far the first steps have been learned
var story: Dictionary = {}
var sites: Dictionary = {}
var island: Dictionary = {}
var islands: Array = []
var carved: Array = []
var persist := true
var path: String = SAVE_PATH     # tests save elsewhere


func _ready() -> void:
	island = read_json("res://data/island.json")
	islands = read_json("res://data/islands.json")["islands"]
	story = read_json("res://data/story.json")
	var data: Dictionary = read_json("res://data/sites.json")
	carved = data["carvings"]
	for s: Dictionary in data["sites"]:
		sites[s["id"]] = s
	_load()


static func read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


# --- islands and difficulty ----------------------------------------------------

## True once the first playthrough of the island is over.
func finished(id: String = "waterworks") -> bool:
	return id == "waterworks" and run_done("story")


## Every island that can be played yet has been finished once.
func game_finished() -> bool:
	return islands.all(func(i: Dictionary) -> bool: return not i["ready"] or finished(i["id"]))


## During the first playthrough islands open one after another; afterwards all of them are open.
func unlocked(id: String) -> bool:
	if game_finished():
		return true
	for i: Dictionary in islands:
		if i["id"] == id:
			return true
		if not finished(i["id"]):
			return false
	return false


func run_done(which: String) -> bool:
	for id: String in sites:
		var n: int = stages_in(id, which).size()
		if n > 0 and int((runs.get(which, {}) as Dictionary).get(id, 0)) < n:
			return false
	return true


func run_share(which: String) -> float:
	var all: int = 0
	var got: int = 0
	for id: String in sites:
		var n: int = stages_in(id, which).size()
		all += n
		got += mini(n, int((runs.get(which, {}) as Dictionary).get(id, 0)))
	return float(got) / maxi(all, 1)


## Begins or continues a run. A finished run starts again from a dry island.
func start_run(which: String) -> void:
	run = which
	if which != "story" and run_done(which):
		runs[which] = {}
	started = true
	save()


# --- places ----------------------------------------------------------------------

func stages_in(id: String, which: String) -> Array:
	return (sites[id].get("runs", {}) as Dictionary).get(which, [])


func stages(id: String) -> Array:
	return stages_in(id, run)


func done(id: String) -> int:
	return int((runs.get(run, {}) as Dictionary).get(id, 0))


func restored(id: String) -> bool:
	return not stages(id).is_empty() and done(id) >= stages(id).size()


## What still stands in the way of a site: "" (open), "item" or "site".
## In the difficulty runs every place is open from the start.
func locked_by(id: String) -> String:
	if run != "story":
		return ""
	for s: String in sites[id].get("after", []):
		if not restored(s):
			return "site"
	var need: String = sites[id].get("item", "")
	return "item" if need != "" and not items.has(need) else ""


## The same in a few words, for the player.
func why_locked(id: String) -> String:
	match locked_by(id):
		"item": return "Find the %s first" % sites[id]["item"]
		"site":
			for s: String in sites[id]["after"]:
				if not restored(s):
					return "Mend %s first" % (sites[s]["name"] as String).replace("The ", "the ")
	return ""


## True the first time it is asked about a part of the story during the first playthrough.
func untold(what: String) -> bool:
	if run != "story" or told.has(what):
		return false
	told.append(what)
	save()
	return true


func finish_stage(id: String, stage: int) -> void:
	var r: Dictionary = runs.get_or_add(run, {})
	r[id] = maxi(done(id), stage + 1)
	save()


func add_item(id: String) -> void:
	if not items.has(id):
		items.append(id)
	save()


func find_carving(i: int) -> void:
	if not carvings.has(i):
		carvings.append(i)
	save()


## The magnifying lens (numbers on channels) arrives once shares have been felt.
func has_lens() -> bool:
	return run != "story" or done("terraces") >= 1


## The next thing to see to: an item to find or a place to mend, "" when nothing is left.
func next_goal() -> String:
	for id: String in sites:
		if stages(id).is_empty() or restored(id):
			continue
		match locked_by(id):
			"": return id
			"item": return sites[id]["item"]
	return ""


func all_restored() -> bool:
	return run_done(run)


func has_progress() -> bool:
	return started


func reset() -> void:
	run = "story"
	runs = {}
	items = []
	carvings = []
	garden = {}
	started = false
	told = []
	lesson = 0
	save()


func save() -> void:
	changed.emit()
	if not persist:
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"run": run, "runs": runs, "items": items, "carvings": carvings, "garden": garden, "started": started, "told": told, "lesson": lesson}))


func _load() -> void:
	if not FileAccess.file_exists(path):
		return
	var d: Dictionary = read_json(path)
	run = d.get("run", "story")
	runs = d.get("runs", {})
	items = d.get("items", [])
	carvings = (d.get("carvings", []) as Array).map(func(i: float) -> int: return int(i))
	garden = d.get("garden", {})
	started = d.get("started", false)
	told = d.get("told", [])
	lesson = int(d.get("lesson", 0))

extends Node
## Progress, saved after every change.

signal changed

const SAVE_PATH := "user://waterworks_save.json"

var items: Array = []
var progress: Dictionary = {}  # site id -> stages finished
var garden: Dictionary = {}
var ending_seen := false
var sites: Dictionary = {}
var island: Dictionary = {}
var persist := true


func _ready() -> void:
	island = read_json("res://data/island.json")
	for s: Dictionary in read_json("res://data/sites.json")["sites"]:
		sites[s["id"]] = s
	_load()


static func read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func stages(id: String) -> Array:
	return sites[id].get("stages", [])


func done(id: String) -> int:
	return int(progress.get(id, 0))


func restored(id: String) -> bool:
	return not stages(id).is_empty() and done(id) >= stages(id).size()


## What still stands in the way of a site: "" (open), "item" or "site".
func locked_by(id: String) -> String:
	for s: String in sites[id].get("after", []):
		if not restored(s):
			return "site"
	var need: String = sites[id].get("item", "")
	return "item" if need != "" and not items.has(need) else ""


func finish_stage(id: String, stage: int) -> void:
	progress[id] = maxi(done(id), stage + 1)
	save()


func add_item(id: String) -> void:
	if not items.has(id):
		items.append(id)
	save()


## The magnifying lens (numbers on channels) arrives once fractions have been felt.
func has_lens() -> bool:
	return done("terraces") >= 1


func all_restored() -> bool:
	for id: String in sites:
		if not stages(id).is_empty() and not restored(id):
			return false
	return true


func has_progress() -> bool:
	return not items.is_empty() or not progress.is_empty()


func reset() -> void:
	items = []
	progress = {}
	garden = {}
	ending_seen = false
	save()


func save() -> void:
	changed.emit()
	if not persist:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"items": items, "progress": progress, "garden": garden, "ending_seen": ending_seen}))


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var d: Dictionary = read_json(SAVE_PATH)
	items = d.get("items", [])
	progress = d.get("progress", {})
	garden = d.get("garden", {})
	ending_seen = d.get("ending_seen", false)

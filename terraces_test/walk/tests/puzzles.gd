extends SceneTree
## Checks data/sublevels.json without drawing: every entry must have an answer, not too many, and texts for every state.
func _init() -> void:
	var bad := 0
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sublevels.json"))
	for place: String in all:
		if place == "help":
			continue
		var ids: Array = []
		for l: Dictionary in all[place]:
			var sides: Array = l["sides"]
			var top := int(l["log"])
			var good: Array = []
			var count: int = int(pow(top + 1, sides.size()))
			for k in count:
				var o: Array = []
				var q: int = k
				for s in sides:
					o.append(q % (top + 1))
					q /= top + 1
				if SharePuzzle.fair(o, sides) and SharePuzzle.total(o) >= int(l["stream"]):
					good.append(o)
				elif SharePuzzle.total(o) > 0 and SharePuzzle.verdict(o, int(l["stream"]), sides).is_empty():
					bad += 1
			var known: bool = sides.all(func(s: Array) -> bool: return SharePuzzle.FACES.has(s[0])) and ([l["thanks"]] + l["intro"]).all(func(t: Array) -> bool: return SharePuzzle.FACES.has(t[0]))
			var ok: bool = not good.is_empty() and known and not l["id"] in ids
			ids.append(l["id"])
			bad += 0 if ok else 1
			print("%s  %s: %d of %d cuts work %s" % ["ok " if ok else "BAD", l["id"], good.size(), count, good])
	print("problems ", bad)
	quit(1 if bad else 0)

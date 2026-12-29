class_name LiftModel
extends RefCounted
## A lift that rises in proportion to the turns of its wheel. It may start part of the way up, and
## its goal may be a share of a whole height (total).

var rate := Vector2i(1, 1)  # steps gained : turns made
var start: int = 0
var target: int = 6
var total: int = 0          # the full height when the goal is given as a percentage
var turns: int = 0
var max_turns: int = 10
var turns_locked := false


func load_level(level: Dictionary) -> void:
	rate = FlowNetwork.cell(level["rate"]) if level.has("rate") else Vector2i(0, 1)
	start = int(level.get("start", 0))
	target = int(level["target"])
	total = int(level.get("total", 0))
	max_turns = int(level.get("max_turns", 10))
	turns_locked = level.has("fixed_turns")
	turns = int(level.get("fixed_turns", 0))


func height(t: float = -1.0) -> float:
	var used: float = float(turns) if t < 0.0 else t
	return start + used * float(rate.x) / float(rate.y)


func is_solved() -> bool:
	return turns > 0 and turns * rate.x == (target - start) * rate.y

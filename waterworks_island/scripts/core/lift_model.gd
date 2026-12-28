class_name LiftModel
extends RefCounted
## A lift that rises in proportion to the turns of its wheel.

var rate := Vector2i(1, 1)  # steps gained : turns made
var target: int = 6
var turns: int = 0
var max_turns: int = 10
var turns_locked := false


func load_level(level: Dictionary) -> void:
	rate = FlowNetwork.cell(level["rate"]) if level.has("rate") else Vector2i(0, 1)
	target = int(level["target"])
	max_turns = int(level.get("max_turns", 10))
	turns_locked = level.has("fixed_turns")
	turns = int(level.get("fixed_turns", 0))


func height(t: float = -1.0) -> float:
	var used: float = float(turns) if t < 0.0 else t
	return used * float(rate.x) / float(rate.y)


func is_solved() -> bool:
	return turns > 0 and turns * rate.x == target * rate.y

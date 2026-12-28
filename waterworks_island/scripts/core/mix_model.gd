class_name MixModel
extends RefCounted
## Scoops of hot and cold in one tub, judged by their ratio.

var want := Vector2i(1, 1)  # hot : cold
var capacity: int = 3
var must_fill := true
var fixed_hot: int = 0
var hot: int = 0
var cold: int = 0


func load_level(level: Dictionary) -> void:
	want = FlowNetwork.cell(level["want"])
	capacity = int(level["capacity"])
	must_fill = level.get("must_fill", true)
	fixed_hot = int(level.get("start_hot", 0))
	reset()


func reset() -> void:
	hot = fixed_hot
	cold = 0


func total() -> int:
	return hot + cold


func pour(is_hot: bool) -> bool:
	if total() >= capacity:
		return false
	if is_hot:
		hot += 1
	else:
		cold += 1
	return true


func take(is_hot: bool) -> bool:
	if is_hot and hot > fixed_hot:
		hot -= 1
		return true
	if not is_hot and cold > 0:
		cold -= 1
		return true
	return false


func warmth() -> float:
	return float(hot) / float(total()) if total() > 0 else 0.0


func want_warmth() -> float:
	return float(want.x) / float(want.x + want.y)


func same_ratio() -> bool:
	return total() > 0 and hot * want.y == cold * want.x


func is_solved() -> bool:
	return same_ratio() and (total() == capacity or not must_fill)

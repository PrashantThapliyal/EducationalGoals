class_name MixModel
extends RefCounted
## Pours of hot and cold in one tub, judged by their ratio. An urn usually pours one scoop of its own
## kind, but it can hold a mixture: pours = [[hot, cold] from the first urn, [hot, cold] from the second].

var want := Vector2i(1, 1)  # hot : cold
var capacity: int = 3
var must_fill := true
var fixed_hot: int = 0
var pours: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]
var made: Array[int] = [0, 0]  # pours from each urn
var hot: int = 0
var cold: int = 0
var _order: Array[int] = []


func load_level(level: Dictionary) -> void:
	want = FlowNetwork.cell(level["want"])
	capacity = int(level["capacity"])
	must_fill = level.get("must_fill", true)
	fixed_hot = int(level.get("start_hot", 0))
	if level.has("pours"):
		pours = [FlowNetwork.cell(level["pours"][0]), FlowNetwork.cell(level["pours"][1])]
	reset()


func reset() -> void:
	made = [0, 0]
	_order.clear()
	_count()


func _count() -> void:
	hot = fixed_hot + made[0] * pours[0].x + made[1] * pours[1].x
	cold = made[0] * pours[0].y + made[1] * pours[1].y


func blended() -> bool:
	return pours[0].y > 0 or pours[1].x > 0


func total() -> int:
	return hot + cold


func pour(from_hot: bool) -> bool:
	var i: int = 0 if from_hot else 1
	if total() + pours[i].x + pours[i].y > capacity:
		return false
	made[i] += 1
	_order.append(i)
	_count()
	return true


func take(from_hot: bool) -> bool:
	var i: int = 0 if from_hot else 1
	if made[i] == 0:
		return false
	made[i] -= 1
	_order.remove_at(_order.rfind(i))
	_count()
	return true


func undo() -> bool:
	return not _order.is_empty() and take(_order[-1] == 0)


func warmth() -> float:
	return float(hot) / float(total()) if total() > 0 else 0.0


func want_warmth() -> float:
	return float(want.x) / float(want.x + want.y)


func same_ratio() -> bool:
	return total() > 0 and hot * want.y == cold * want.x


func is_solved() -> bool:
	return same_ratio() and (total() == capacity or not must_fill)

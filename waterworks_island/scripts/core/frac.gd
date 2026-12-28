class_name Frac
extends RefCounted
## Exact fractions stored as Vector2i(numerator, denominator), always reduced.


static func make(n: int, d: int) -> Vector2i:
	if n == 0:
		return Vector2i(0, 1)
	var g: int = gcd(absi(n), absi(d))
	return Vector2i(n / g, d / g)


static func gcd(a: int, b: int) -> int:
	while b != 0:
		var t: int = a % b
		a = b
		b = t
	return a


static func add(a: Vector2i, b: Vector2i) -> Vector2i:
	return make(a.x * b.y + b.x * a.y, a.y * b.y)


static func div_int(a: Vector2i, k: int) -> Vector2i:
	return make(a.x, a.y * k)


static func to_f(a: Vector2i) -> float:
	return float(a.x) / float(a.y)


static func parse(s: String) -> Vector2i:
	var p: PackedStringArray = s.split("/")
	return make(int(p[0]), int(p[1]) if p.size() > 1 else 1)


static func text(a: Vector2i) -> String:
	return str(a.x) if a.y == 1 else "%d/%d" % [a.x, a.y]

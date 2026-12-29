extends AssetSource
## Her boat with its lateen sail, and the small cargo boat carried by the lift.


func names() -> Array[String]:
	return ["boat", "cargo_boat"]


func build() -> void:
	var c: Color = [Color("cf5a40"), Pal.TERRACOTTA][variant]
	var mast: bool = variant == 0
	var rows: Array = []
	const N := 11
	for i in N:
		var t: float = i / float(N - 1)
		var z: float = lerpf(-1.9, 2.25, t)
		var w: float = 0.86 * pow(sin(clampf(0.16 + t * 0.84, 0.0, 1.0) * PI), 0.62) if i < N - 1 else 0.02
		var top: float = 0.52 + 0.55 * pow(maxf(0.0, t - 0.5) * 2.0, 2.0) + 0.16 * pow(maxf(0.0, 0.35 - t) * 2.8, 2.0)
		var row: Array[Vector3] = []
		for s: Array in [[-1.0, 0.0], [-0.86, 0.45], [-0.5, 0.85], [0.0, 1.0], [0.5, 0.85], [0.86, 0.45], [1.0, 0.0]]:
			row.append(Vector3(w * s[0], lerpf(top, -0.32 + 0.3 * pow(absf(t - 0.42) * 1.7, 3.0), s[1]), z))
		rows.append(row)
	for i in N - 1:
		for j in 6:
			var band: Color = c if j in [0, 5] else (Pal.PAPER if j in [1, 4] else c.darkened(0.25))
			k.face(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], band)
			var a: Array = []
			for q: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				var p: Vector3 = rows[q[0]][q[1]]
				a.append(Vector3(p.x * 0.9, p.y + 0.03, p.z * 0.97))
			k.face(a[0], a[1], a[2], a[3], Color("b07a4c"))
		for s in [0, 6]:
			k.tube([rows[i][s], rows[i + 1][s]], [0.055, 0.055], Color("6b4030"), Color(0, 0, 0, -1), 6)
	for j in 6:
		k.face(rows[0][j], rows[0][j + 1], Vector3(0, 0.2, -1.9), Vector3(0, 0.2, -1.9), c.darkened(0.1))
	for z: float in [-0.95, 0.75]:
		k.box(Vector3(0, 0.3, z), Vector3(1.45, 0.08, 0.36), Color("c99762"))
	if mast:
		k.tube([Vector3(0, -0.1, 0.55), Vector3(0, 3.9, 0.45)], [0.075, 0.05], Color("8a5836"))
		k.tube([Vector3(0, 0.55, -1.85), Vector3(0, 0.75, -1.1)], [0.035, 0.03], Color("6b4030"))
		k.box(Vector3(0, -0.25, -2.0), Vector3(0.07, 0.85, 0.32), Color("6b4030"))
	if mast:
		_sail()


func _sail() -> void:
	var s := MeshKit.new()
	# the long yard and a curved lateen sail
	var foot := Vector3(0, 0.95, 1.75)
	var peak := Vector3(0, 5.0, -1.0)
	var clew := Vector3(0, 0.95, -1.35)
	s.tube([foot + Vector3(0, -0.2, 0.12), peak + Vector3(0, 0.15, -0.1)], [0.045, 0.03], Color("8a5836"))
	const S := 8
	for i in S:
		for j in S:
			var q: Array[Vector3] = []
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u: float = float(i + d.x) / S
				var v: float = float(j + d.y) / S
				var p: Vector3 = foot.lerp(peak, u).lerp(clew.lerp(peak, u), v)
				p.x += sin(v * PI) * sin(minf(u + 0.12, 1.0) * PI) * 0.55
				q.append(p)
			s.face(q[0], q[1], q[2], q[3], Color("e9a23c") if j in [2, 5] else Color("fff3dc"))
	part(s, "sail")

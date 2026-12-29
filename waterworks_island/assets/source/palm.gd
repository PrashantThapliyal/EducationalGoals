extends AssetSource
## Beach palms.
## Alpha 1 marks leaves, which sway and turn green near water; alpha 0 marks wood and stone.


func names() -> Array[String]:
	return ["palm_0", "palm_1"]


func build() -> void:
	var v: int = variant
	var lean: float = [0.9, -0.6][v]
	var top := Vector3(lean, [4.6, 3.8][v], 0.2)
	var p := PackedVector3Array()
	var r := PackedFloat32Array()
	for i in 8:
		var t: float = i / 7.0
		p.append(Vector3(lean * t * t, -0.4 + (top.y + 0.4) * t, 0.2 * t))
		r.append(lerpf(0.30, 0.15, t) + (0.04 if i % 2 else 0.0))
	k.tube(p, r, Color(Color("9b7350"), 0.0), Color(Color("b48d61"), 0.0))
	for i in 9:
		var a: float = TAU * i / 9.0 + v
		var d := Vector3(cos(a), 0, sin(a))
		var side: Vector3 = d.cross(Vector3.UP)
		var last: Vector3 = top
		var last_w: float = 0.08
		for s in range(1, 6):
			var t: float = s / 5.0
			var q: Vector3 = top + d * 2.1 * t + Vector3.UP * (0.65 * t - 1.75 * t * t + 0.12 * (i % 3))
			var w: float = [0.0, 0.3, 0.38, 0.33, 0.2, 0.02][s]
			var g: Color = Color("4d9a48").lerp(Color("a7cf57"), t)
			k.face(last - side * last_w + Vector3(0, -last_w * 0.5, 0), last, q, q - side * w + Vector3(0, -w * 0.5, 0), g)
			k.face(last, last + side * last_w + Vector3(0, -last_w * 0.5, 0), q + side * w + Vector3(0, -w * 0.5, 0), q, g.darkened(0.08))
			last = q
			last_w = w
	for i in k._n.size():  # fronds take the light from above
		if k._c[i].a == 1.0 and k._n[i].y < 0.0:
			k._n[i] = -k._n[i]
	for i in 3:
		k.blob(top + Vector3(cos(i * 2.1) * 0.2, -0.12, sin(i * 2.1) * 0.2), Vector3(0.14, 0.16, 0.14), Color(Color("8a5a35"), 0.0), Color(Color("5d3a28"), 0.0), 0.0, 0, 7, 5)

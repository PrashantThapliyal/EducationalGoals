class_name MeshPaint
extends RefCounted
## Collects shaded, soft-edged shapes into one triangle list, so a whole scene layer
## costs a single draw call on every platform.

const SOFT := 0.9

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func poly(p: PackedVector2Array, c: Color, soft: float = SOFT) -> void:
	var cols := PackedColorArray()
	cols.resize(p.size())
	cols.fill(c)
	poly_grad(p, cols, soft)


## One colour per corner.
func poly_grad(p: PackedVector2Array, cols: PackedColorArray, soft: float = SOFT) -> void:
	var n: int = p.size()
	if n < 3:
		return
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(p)
	if tris.is_empty():
		return
	var base: int = _pts.size()
	_pts.append_array(p)
	_cols.append_array(cols)
	for t in tris:
		_idx.append(base + t)
	if soft <= 0.0:
		return
	var area: float = 0.0
	for i in n:
		area += p[i].cross(p[(i + 1) % n])
	var side: float = 1.0 if area > 0.0 else -1.0
	var rim: int = _pts.size()
	for i in n:
		var a: Vector2 = (p[i] - p[(i + n - 1) % n]).normalized()
		var b: Vector2 = (p[(i + 1) % n] - p[i]).normalized()
		var normal: Vector2 = Vector2(a.y + b.y, -a.x - b.x).normalized() * side
		_pts.append(p[i] + normal * soft)
		_cols.append(Color(cols[i], 0.0))
	for i in n:
		var j: int = (i + 1) % n
		_idx.append_array([base + i, base + j, rim + j, base + i, rim + j, rim + i])


func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, top: Color, bottom: Color, soft: float = SOFT) -> void:
	poly_grad(PackedVector2Array([a, b, c, d]), PackedColorArray([top, top, bottom, bottom]), soft)


func ellipse(center: Vector2, r: Vector2, top: Color, bottom: Color = Color(0, 0, 0, -1), seg: int = 22) -> void:
	var p := PackedVector2Array()
	var cols := PackedColorArray()
	for i in seg:
		var a: float = TAU * i / seg
		p.append(center + Vector2(cos(a) * r.x, sin(a) * r.y))
		cols.append(top if bottom.a < 0.0 else top.lerp(bottom, sin(a) * 0.5 + 0.5))
	poly_grad(p, cols)


## A soft blob that fades to nothing at its rim: glows and ground shadows.
func glow(center: Vector2, r: Vector2, c: Color, seg: int = 26) -> void:
	var base: int = _pts.size()
	_pts.append(center)
	_cols.append(c)
	for i in seg:
		var a: float = TAU * i / seg
		_pts.append(center + Vector2(cos(a) * r.x, sin(a) * r.y))
		_cols.append(Color(c, 0.0))
		_idx.append_array([base, base + 1 + i, base + 1 + (i + 1) % seg])


func arc(center: Vector2, r: float, from: float, to: float, width: float, c: Color, seg: int = 24) -> void:
	var p := PackedVector2Array()
	for i in seg + 1:
		var a: float = lerpf(from, to, float(i) / seg)
		p.append(center + Vector2(cos(a), sin(a)) * r)
	stroke(p, width, c, false)


func pie(center: Vector2, r: Vector2, from: float, to: float, c: Color) -> void:
	var seg: int = maxi(2, int((to - from) / TAU * 40.0))
	var p := PackedVector2Array()
	if to - from < TAU - 0.01:
		p.append(center)
	else:
		seg -= 1
		to -= TAU / 40.0
	for i in seg + 1:
		var a: float = lerpf(from, to, float(i) / seg)
		p.append(center + Vector2(cos(a) * r.x, sin(a) * r.y))
	poly(p, c)


func line(a: Vector2, b: Vector2, width: float, c: Color, c2: Color = Color(0, 0, 0, -1)) -> void:
	var n: Vector2 = (b - a).normalized().orthogonal() * width * 0.5
	var e: Color = c if c2.a < 0.0 else c2
	poly_grad(PackedVector2Array([a + n, b + n, b - n, a - n]), PackedColorArray([c, e, e, c]))


## Joined line with round corners.
func stroke(p: PackedVector2Array, width: float, c: Color, caps: bool = true) -> void:
	for i in p.size() - 1:
		line(p[i], p[i + 1], width, c)
	if width > 2.5:
		for i in p.size():
			if caps or (i > 0 and i < p.size() - 1):
				ellipse(p[i], Vector2(width, width) * 0.5, c, Color(0, 0, 0, -1), 12)


func rounded(r: Rect2, radius: float, top: Color, bottom: Color = Color(0, 0, 0, -1)) -> void:
	var p := PackedVector2Array()
	var cols := PackedColorArray()
	var lo: Color = top if bottom.a < 0.0 else bottom
	radius = minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var centers: Array[Vector2] = [r.end - Vector2(radius, radius), Vector2(r.position.x + radius, r.end.y - radius),
		r.position + Vector2(radius, radius), Vector2(r.end.x - radius, r.position.y + radius)]
	for k in 4:
		for i in 7:
			var a: float = PI * 0.5 * (k + i / 6.0)
			var v: Vector2 = centers[k] + Vector2(cos(a), sin(a)) * radius
			p.append(v)
			cols.append(top.lerp(lo, (v.y - r.position.y) / r.size.y))
	poly_grad(p, cols)


## Moving highlights that show which way water runs.
func dashes(p: PackedVector2Array, offset: float, gap: float, length: float, w: float, c: Color) -> void:
	var walked: float = 0.0
	for i in p.size() - 1:
		var d: float = p[i].distance_to(p[i + 1])
		if d < 0.01:
			continue
		var s: float = fposmod(offset - walked, gap)
		while s < d:
			line(p[i].lerp(p[i + 1], s / d), p[i].lerp(p[i + 1], minf(1.0, (s + length) / d)), w, c)
			s += gap
		walked += d


func flush(to: CanvasItem) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(to.get_canvas_item(), _idx, _pts, _cols)
	_pts.clear()
	_cols.clear()
	_idx.clear()

class_name MixSet
extends Node3D
## Two urns, a tub to fill and a small sample tub that is already right. At the baths the tub is the bath house pool;
## elsewhere the set brings its own.

var tub_at := Vector3.ZERO       # middle of the water when full, from the set's own middle
var tub_r: float = 3.0
var urns: Array[Node3D] = []     # hot, cold
var samples: Array[Node3D] = []

var _pool: Landmark
var _water: Array[ShaderMaterial] = []
var _own: ShaderMaterial


static func make(solid: ShaderMaterial, pool: Landmark = null) -> MixSet:
	var s := MixSet.new()
	s._pool = pool
	if pool:
		s.tub_at = Vector3(0, 0.6, 0)
	else:
		s.tub_at = Vector3(0, 1.05, 0)
		s.tub_r = 1.4
		var t: Node3D = s._tub(solid)
		t.scale = Vector3.ONE * 1.45
		s.add_child(t)
		s._own = s._water.pop_back()
	for i in 2:
		var u: Node3D = Assets.scene(["urn_hot", "urn_cold"][i], solid)
		var side: float = -1.0 if i == 0 else 1.0
		u.position = Vector3(side * 3.5, 0.2, 5.0) if pool else Vector3(side * 2.9, 0, 0.6)
		s.add_child(u)
		s.urns.append(u)
	for i in 2:
		var t: Node3D = s._tub(solid)
		s.add_child(t)
		s.samples.append(t)
	s.compare(false)
	return s


func _tub(solid: ShaderMaterial) -> Node3D:
	var t: Node3D = Assets.scene("tub", solid)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/pool.gdshader")
	m.set_shader_parameter("fill", 1.0)
	Assets.dress(t.find_child("pool", true, false), m)
	_water.append(m)
	return t


## Two samples side by side to judge between, or one next to the tub.
func compare(on: bool) -> void:
	samples[1].visible = on
	for i in 2:
		if on:
			samples[i].position = Vector3((i * 2 - 1) * 2.1, 0, 7.4 if _pool else 2.6)
			samples[i].scale = Vector3.ONE * 1.25
		else:
			samples[i].position = Vector3(-6.4, 0, 6.6) if _pool else Vector3(-4.9, 0, 1.4)
			samples[i].scale = Vector3.ONE
	for u in urns:
		u.visible = not on


func color_sample(i: int, c: Color) -> void:
	_water[i].set_shader_parameter("tint", c)


func fill(k: float, c: Color) -> void:
	if _pool:
		_pool.tub(k, c)
	else:
		_own.set_shader_parameter("tint", c)
		_own.set_shader_parameter("fill", lerpf(0.05, 1.0, k))


func give_back() -> void:
	if _pool:
		_pool.tub(0.0, Color(0, 0, 0, 0))


## Where water leaves an urn.
func lip(i: int) -> Vector3:
	return urns[i].global_position + Vector3(0.45 if i == 0 else -0.45, 1.6, 0)


func surface(k: float) -> Vector3:
	return global_position + tub_at + Vector3(0, (k - 1.0) * 0.5, 0)

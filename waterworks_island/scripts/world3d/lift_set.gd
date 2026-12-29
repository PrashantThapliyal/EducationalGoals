class_name LiftSet
extends Node3D
## What the lift puzzle works on: something that rises (`car`), a ledge to reach, a wheel, and a slate that stands level
## with it all. One step of height is `unit` metres.

var car: Node3D
var wheel: Node3D
var ledge: Node3D
var unit: float = 0.45
var base := Vector3(0, 0.5, 0)   # the car at height 0, from the set's own middle
var slate := Vector3(-8.7, 0.5, 1.5)
var turn_width: float = 0.5
var _board := MeshInstance3D.new()
var _rest: Landmark


static func make(solid: ShaderMaterial, tower: Landmark = null) -> LiftSet:
	var s := LiftSet.new()
	s._rest = tower
	s.ledge = Assets.scene("ledge", solid)
	s.add_child(s.ledge)
	if tower:
		s.car = tower.platform
		s.wheel = tower.wheel
	else:  # the lens goes up the outside of the lighthouse
		s.unit = 0.66
		s.base = Vector3(0, 0.75, 3.6)
		s.slate = Vector3(-10.2, 0.75, 3.6)
		s.turn_width = 0.62
		s.car = Assets.scene("lens", solid)
		s.add_child(s.car)
	var b := BoxMesh.new()
	b.size = Vector3(s.turn_width * 11.2, s.unit * 17.2, 0.16)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("2f3e49")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s._board.mesh = b
	s._board.material_override = m
	s._board.position = s.slate + Vector3(s.turn_width * 5.0, s.unit * 8.0, -0.12)
	s.add_child(s._board)
	s.begin(false)
	return s


func begin(on: bool) -> void:
	_board.visible = on
	if _rest:
		_rest.held = on
	else:
		raise(0.0 if on else (16.0 if GameState.restored("lighthouse") else 0.0))
	if not on:
		ledge.visible = _rest != null
		aim(12.0)


func raise(h: float) -> void:
	var p: Vector3 = base + Vector3(0, h * unit, 0)
	if is_inside_tree():
		car.global_position = global_position + p


func aim(h: float) -> void:
	ledge.position = base + Vector3(1.75 if _rest else 1.25, h * unit, 0.0)


func at(turns: float, h: float) -> Vector3:
	return global_position + slate + Vector3(turns * turn_width, h * unit, 0)

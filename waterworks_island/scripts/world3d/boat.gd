class_name Boat
extends Node3D
## Her boat: a small lateen-rigged dhow. It rocks on the swell; the sail fills when moving. Bow is +Z.

var speed: float = 0.0
var swell: float = 1.0
var _t: float = 0.0
var _sail: Node3D
var _body := Node3D.new()


static func make(material: ShaderMaterial) -> Boat:
	var b := Boat.new()
	b.add_child(b._body)
	b._body.add_child(Assets.scene("boat", material))
	b._sail = b._body.find_child("sail", true, false)
	return b


func seat() -> Vector3:
	return _body.global_transform * Vector3(0, 0.02, -0.98)


func _process(delta: float) -> void:
	_t += delta
	_body.position.y = (sin(_t * 1.1) * 0.07 + sin(_t * 1.9) * 0.03) * swell
	_body.rotation = Vector3(sin(_t * 0.9) * 0.035 - speed * 0.006, 0, sin(_t * 1.25) * 0.05 + minf(speed, 5.0) * 0.012) * swell
	_sail.rotation.y = lerpf(0.28, 0.42, clampf(speed / 4.0, 0.0, 1.0)) + sin(_t * 1.6) * 0.03

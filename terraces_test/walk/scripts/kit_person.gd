class_name KitPerson
extends Person
## Our figure moved by hand-made animation: a hidden kit skeleton plays the clips and the body parts copy it.
## Set `kit` to false for the current game's movement, which works every joint out from formulas.

var kit := true
var clip := ""              # an action that plays instead of standing or moving
var talk := false
var _rig: Node3D
var _skel: Skeleton3D
var _play: AnimationPlayer
var _bones: Dictionary = {}
var _state := ""

# metres per second at which each loop is played at its own speed. Planted feet were measured with tests/pace.gd at
# 1.06, 5.9 and 8.9; the two runs are set a little lower, because playing them slower looked like floating.
const PACE := {"Walk": 1.15, "Jog_Fwd": 5.0, "Sprint": 7.6}


static func dressed(who: String, material: Material) -> KitPerson:
	var p := KitPerson.new()
	p.add_child(Assets.scene("person_" + who, material))
	p._find_parts()
	p._t = hash(who) % 100
	p._load_rig()
	return p


func _load_rig() -> void:
	_rig = (load("res://assets/anim/moves.glb") as PackedScene).instantiate()
	add_child(_rig)
	_skel = _rig.find_children("*", "Skeleton3D", true, false)[0]
	for m: Node in _rig.find_children("*", "MeshInstance3D", true, false):
		(m as Node3D).visible = false
	_play = _rig.find_children("*", "AnimationPlayer", true, false)[0]
	_play.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for b in ["hips", "spine.003", "head", "upper_arm.L", "forearm.L", "hand.L", "upper_arm.R", "forearm.R", "hand.R", "thigh.L", "shin.L", "foot.L", "thigh.R", "shin.R", "foot.R"]:
		_bones[b] = _skel.find_bone("DEF-" + b)


func act(called: String) -> void:
	clip = called
	_state = ""


func _choose() -> void:
	var want := "Idle_Talking" if talk else "Idle"
	var rate := 1.0
	var blend := 0.22
	if clip != "":
		want = clip
		if _state == clip and not _play.is_playing():
			clip = ""
			return
	elif not grounded:
		want = "Jump_Start" if fall > 1.0 else "Jump"
		blend = 0.12
	elif _state == "Jump" and speed < 1.0:
		want = "Jump_Land"
		clip = "Jump_Land"
		blend = 0.06
	elif speed > 0.15:
		# a little overlap, so she does not flicker between two gaits
		var up: float = 0.0 if _state == "Sprint" or _state == "Jog_Fwd" else 0.3
		want = "Walk" if speed < 2.1 + up else ("Jog_Fwd" if speed < 5.6 + (0.0 if _state == "Sprint" else 0.35) else "Sprint")
		rate = clampf(speed / PACE[want], 0.6, 1.5)
	if want != _state:
		var at := 0.0
		if PACE.has(want) and PACE.has(_state):
			at = _play.current_animation_position / _play.current_animation_length
		_play.play(want, blend, 1.0)
		if at > 0.0:
			_play.seek(at * _play.current_animation_length)  # keep the same foot forward
		_state = want
	_play.speed_scale = rate


func _turned(b: String) -> Basis:
	var i: int = _bones[b]
	return _skel.get_bone_global_pose(i).basis.orthonormalized() * _skel.get_bone_global_rest(i).basis.orthonormalized().inverse()


func _spot(b: String) -> Vector3:
	return _skel.get_bone_global_pose(_bones[b]).origin


## Turns a part whose limb hangs straight down so that it follows a bone.
func _follow(b: String, tip: String) -> Basis:
	var along: Vector3 = _skel.get_bone_global_rest(_bones[tip]).origin - _skel.get_bone_global_rest(_bones[b]).origin
	return _turned(b) * Basis(Quaternion(Vector3.DOWN, along.normalized()))


func _process(delta: float) -> void:
	if not kit:
		super(delta)
		return
	if not is_visible_in_tree():
		return
	_t += delta
	_run = lerpf(_run, clampf((speed - 2.6) / 3.0, 0.0, 1.0), 1.0 - exp(-delta * 8.0))
	_choose()
	_play.advance(delta)
	_skel.force_update_all_bone_transforms()

	# the ground under each foot
	var feet: Array[Vector3] = []
	for i in 2:
		var side: String = "R" if i == 0 else "L"
		var a: Vector3 = _spot("foot." + side)
		var want := 0.0
		if floor_fn.is_valid() and grounded:
			var w: Vector3 = global_transform * Vector3(a.x, 0, a.z)
			want = clampf(float(floor_fn.call(Vector2(w.x, w.z), global_position.y)) - global_position.y, -0.34, 0.34)
		_foot_y[i] = lerpf(_foot_y[i], want, 1.0 - exp(-delta * 18.0))
		feet.append(a + Vector3(0, _foot_y[i], 0))
	_drop = lerpf(_drop, minf(0.0, minf(_foot_y[0], _foot_y[1])), 1.0 - exp(-delta * 12.0))

	var tip := Basis(Vector3.BACK, -lean * 0.5 * clampf(speed / 3.0, 0.0, 1.0))
	var body: Basis = tip * _turned("hips")
	_hips.transform = Transform3D(body, tip * (_spot("hips") + Vector3(0, HIP - 0.9167, 0.05)) + Vector3(0, _drop, 0))
	var chest: Basis = tip * _turned("spine.003")
	_chest.basis = body.inverse() * chest
	for i in 2:
		var side: String = "R" if i == 0 else "L"
		var up: Basis = tip * _follow("upper_arm." + side, "forearm." + side)
		_arm[i].basis = chest.inverse() * up
		_fore[i].basis = up.inverse() * tip * _follow("forearm." + side, "hand." + side)
		_leg_to(i, side, feet[i], body)
	# two skirt panels ride on the thighs
	var a0: float = _tilt(_thigh[0])
	var a1: float = _tilt(_thigh[1])
	_skirt[0].rotation.x = minf(minf(a0, a1) * 0.85, 0.0) - 0.02
	_skirt[1].rotation.x = maxf(maxf(a0, a1) * 0.75, 0.0) + 0.02

	# the clip moves the head; she also looks towards whatever matters
	var turn := 0.0
	var nod := 0.0
	if look_at_point.is_finite() and clip == "":
		var d: Vector3 = global_transform.affine_inverse() * look_at_point - Vector3(0, 1.45, 0)
		if d.z > -0.3:
			turn = clampf(atan2(d.x, maxf(d.z, 0.05)), -0.9, 0.9)
			nod = -clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.4)
	_look = _look.lerp(Vector2(turn, nod), 1.0 - exp(-delta * 5.0))
	_head.basis = chest.inverse() * tip * Basis(Vector3.UP, _look.x) * Basis(Vector3.RIGHT, _look.y) * _turned("head")
	var shut: bool = fposmod(_t, 3.7) < 0.12
	for i in 2:
		_eyes[i].scale.y = 0.1 if shut else 1.0
		_brows[i].rotation.z = (-1.0 if i == 0 else 1.0) * -0.06
		_brows[i].position.y = BROW
	_steps()
	_swing_chains(delta)

var _look := Vector2.ZERO
var _lifted: Array[bool] = [false, false]
var _height: Array[float] = [0.0, 0.0]


func _tilt(part: Node3D) -> float:
	var d: Vector3 = part.basis * Vector3.DOWN
	return atan2(-d.z, -d.y)


## A step sounds when the animated foot stops coming down: the bottom of each swing, once per swing.
func _steps() -> void:
	for i in 2:
		var h: float = _spot("foot." + ("R" if i == 0 else "L")).y
		if h > 0.17:
			_lifted[i] = true
		elif _lifted[i] and h > _height[i] - 0.004:
			_lifted[i] = false
			if grounded and speed > 0.4:
				stepped.emit()
		_height[i] = h


## Hip, knee and ankle: the ankle goes where the clip and the ground put it, the knee points where the clip points it.
func _leg_to(i: int, side: String, ankle: Vector3, body: Basis) -> void:
	var hip: Vector3 = _hips.transform * _thigh[i].position
	var to: Vector3 = ankle - hip
	var d: float = clampf(to.length(), 0.15, THIGH + SHIN - 0.002)
	var way: Vector3 = to.normalized()
	var pole: Vector3 = _spot("shin." + side) - (_spot("thigh." + side) + _spot("foot." + side)) * 0.5 + _turned("thigh." + side).z * 0.05
	pole = (pole - way * pole.dot(way)).normalized()
	var a: float = (THIGH * THIGH - SHIN * SHIN + d * d) / (2.0 * d)
	var knee: Vector3 = hip + way * a + pole * sqrt(maxf(0.0, THIGH * THIGH - a * a))
	var upper: Basis = _aim((knee - hip).normalized(), pole)
	var lower: Basis = _aim((hip + way * d - knee).normalized(), pole)
	_thigh[i].basis = body.inverse() * upper
	_shin[i].basis = upper.inverse() * lower
	_foot[i].basis = lower.inverse() * _turned("foot." + side)


func _aim(down: Vector3, front: Vector3) -> Basis:
	var y: Vector3 = -down
	var x: Vector3 = y.cross(front).normalized()
	return Basis(x, y, x.cross(y))

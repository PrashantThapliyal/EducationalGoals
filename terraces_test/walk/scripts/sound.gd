class_name Sound
extends Node3D
## Recorded sound from free public-domain files (see ../README.md), and the current game's computed sound to compare.

var recorded := true
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last := -1
var _beds: Dictionary = {}
var _old: Node
var _steps: Dictionary = {}


func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_steps = {"grass": _files("steps", [0, 1, 2, 3, 4]), "stone": _files("steps", [5, 6, 7, 8, 9, 10]), "sand": _files("sand", [11, 12, 13, 14, 18, 20])}
	_bed("music", -17.0)
	_bed("birds", -11.0)
	_bed("wind", -16.0)
	_old = (load("res://scripts/old_sfx.gd") as Script).new()
	_old.set("muted", true)
	add_child(_old)


func _files(called: String, which: Array) -> Array:
	return which.map(func(i: int) -> AudioStream: return load("res://assets/snd/%s_%d.ogg" % [called, i]))


func _looped(called: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load("res://assets/snd/%s.ogg" % called)
	s.loop = true
	return s


func _bed(called: String, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _looped(called)
	p.volume_db = db
	add_child(p)
	p.play()
	_beds[p] = db


## Water you hear from where it is.
func place(called: String, at: Vector3, db: float, size: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _looped(called)
	p.volume_db = db
	p.unit_size = size
	p.max_distance = size * 9.0
	add_child(p)
	p.position = at
	p.play(randf() * 0.9)
	_beds[p] = db
	return p


func use(new_ones: bool) -> void:
	recorded = new_ones
	_old.set("muted", new_ones)
	for p: Node in _beds:
		p.set("volume_db", _beds[p] if new_ones else -80.0)


func water_level(amount: float) -> void:
	_old.call("water_level", amount)


func _play(s: AudioStream, db: float, pitch: float = 1.0) -> void:
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func step(surface: String, hard: float) -> void:
	if not recorded:
		_old.call("step", surface)
		return
	var of: Array = _steps[surface]
	var k: int = randi() % of.size()
	if k == _last:
		k = (k + 1) % of.size()  # never the same step twice running
	_last = k
	_play(of[k], lerpf(-19.0, -11.0, hard) - (3.0 if surface == "stone" else 0.0), randf_range(0.94, 1.06))


func one(called: String) -> void:
	if recorded:
		_play(load("res://assets/snd/%s.ogg" % called), {"chop": -9.0, "splash": -8.0, "win": -10.0}[called])
	elif called == "win":
		_old.call("fanfare")
	else:
		_old.call("dig" if called == "chop" else "drop")

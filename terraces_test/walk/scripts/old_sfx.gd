extends Node
## All sound is synthesised at start-up, so the project ships no audio files.

const RATE := 22050
const SCALE: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]

var muted := false
var _pluck: AudioStreamWAV
var _drop: AudioStreamWAV
var _dig: AudioStreamWAV
var _knock: AudioStreamWAV
var _stream_player: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _music_wait: float = 1.5
var _music_step: int = 4


func _ready() -> void:
	_pluck = _make(0.9, _pluck_wave)
	_drop = _make(0.16, func(t: float, _i: int) -> float: return sin(TAU * (420.0 + 2600.0 * t) * t) * exp(-t * 26.0))
	var noise := RandomNumberGenerator.new()
	noise.seed = 4
	var low: Array[float] = [0.0]
	_dig = _make(0.14, func(t: float, _i: int) -> float:
		low[0] = lerpf(low[0], noise.randf_range(-1, 1), 0.22)
		return low[0] * exp(-t * 28.0) * 1.8)
	_knock = _make(0.1, func(t: float, _i: int) -> float: return (sin(TAU * 190.0 * t) + 0.4 * sin(TAU * 410.0 * t)) * exp(-t * 48.0))
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_stream_player = AudioStreamPlayer.new()
	_stream_player.stream = _make_water()
	_stream_player.volume_db = -60.0
	add_child(_stream_player)


func _pluck_wave(t: float, _i: int) -> float:
	var f := 261.63
	return (sin(TAU * f * t) + 0.35 * sin(TAU * f * 3.0 * t) * exp(-t * 9.0) + 0.12 * sin(TAU * f * 6.0 * t) * exp(-t * 20.0)) * exp(-t * 5.0) * 0.6


func _make(length: float, wave: Callable) -> AudioStreamWAV:
	var n: int = int(length * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t: float = float(i) / RATE
		var fade: float = minf(1.0, float(n - i) / 300.0) * minf(1.0, float(i) / 40.0)
		data.encode_s16(i * 2, int(clampf(wave.call(t, i) * fade, -1.0, 1.0) * 26000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s


func _make_water() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var s: Array[float] = [0.0, 0.0]
	var w: AudioStreamWAV = _make(2.0, func(t: float, _i: int) -> float:
		s[0] = lerpf(s[0], rng.randf_range(-1, 1), 0.35)
		s[1] = lerpf(s[1], s[0], 0.12)
		return (s[0] - s[1]) * 0.5 * (0.8 + 0.2 * sin(TAU * t * 1.5)))
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = 2 * RATE
	return w


func _play(s: AudioStream, pitch: float, db: float) -> void:
	if muted:
		return
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()


func note(step: int, db: float = -8.0) -> void:
	var i: int = clampi(step, 0, SCALE.size() - 1)
	_play(_pluck, pow(2.0, SCALE[i] / 12.0), db)


func drop(pitch: float = 1.0) -> void:
	_play(_drop, pitch, -9.0)


func dig() -> void:
	_play(_dig, randf_range(0.85, 1.15), -5.0)


## Each surface sounds different underfoot.
func step(surface: String = "earth") -> void:
	match surface:
		"wood": _play(_knock, randf_range(0.9, 1.1), -12.0)
		"stone": _play(_knock, randf_range(1.9, 2.2), -17.0)
		"sand": _play(_dig, randf_range(0.7, 0.85), -18.0)
		"grass": _play(_dig, randf_range(1.8, 2.2), -20.0)
		"water": _play(_drop, randf_range(0.7, 0.9), -11.0)
		_: _play(_dig, randf_range(1.3, 1.6), -17.0)


func nope() -> void:
	_play(_pluck, 0.5, -14.0)


func fanfare() -> void:
	for i in 5:
		note([0, 2, 4, 5, 7][i], -8.0)
		await get_tree().create_timer(0.11).timeout


## 0 = silent, 1 = a full stream nearby.
func water_level(amount: float) -> void:
	var db: float = -60.0 if muted or amount <= 0.01 else linear_to_db(amount * 0.16)
	_stream_player.volume_db = lerpf(_stream_player.volume_db, db, 0.08)
	if not _stream_player.playing:
		_stream_player.play()


func _process(delta: float) -> void:
	_music_wait -= 0.0 if muted else delta
	if _music_wait <= 0.0:
		_music_step = clampi(_music_step + randi_range(-2, 2), 0, 9)
		note(_music_step, -23.0)
		_music_wait = [0.45, 0.9, 0.9, 1.8, 2.7].pick_random()

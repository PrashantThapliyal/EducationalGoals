extends AssetSource
## The player and the six islanders, as jointed parts. Person (scripts/world3d/person.gd) moves the parts by
## name, so keep the names: hips, chest, head, thigh, shin, foot, arm, fore, eye and brow with _l and _r,
## skirt_front, skirt_back, the hanging chain braid_0.. and the sheet of cloth cape. Colours are in Figure.LOOKS.

const HEAD := 1.2      # a slightly large head reads well from far away
const CAPES: Dictionary = {"player": "2b7f8c", "lighthouse": "4a3566", "spring": "c98f3a", "sailor": "a8443a"}
const IRIS: Dictionary = {"player": "3f9a6a", "spring": "4f8fb0", "orchard": "6a8f3f", "lift": "8a5a2a", "lighthouse": "6a78c0", "girl": "4f8fb0"}

const LOOKS_ORDER: Array[String] = ["player", "spring", "terraces", "orchard", "bath", "lift", "lighthouse", "guide", "boy", "girl", "baker", "sailor"]

var _look: Dictionary


func names() -> Array[String]:
	return ["person_player", "person_spring", "person_terraces", "person_orchard", "person_bath", "person_lift", "person_lighthouse", "person_guide", "person_boy", "person_girl", "person_baker", "person_sailor"]


func build() -> void:
	shade = 0.3
	var who: String = LOOKS_ORDER[variant]
	_look = Figure.LOOKS[who]
	var hero: bool = who == "player"
	var skin: Color = _col("skin")
	var tunic: Color = _col("tunic")
	var legs: Color = _col("legs")
	var scarf: Color = _col("scarf")
	var hair: Color = _col("hair")
	var boot := Color("5a3527")
	var style: String = _look["style"]
	var sides: Array[String] = ["l", "r"]
	k.blob(Vector3(0, 0.0, 0), Vector3(0.14, 0.11, 0.1), legs)
	var hips: Node3D = part(k, "hips", Vector3(0, Person.HIP, 0))
	for i in 2:
		var s: float = i * 2.0 - 1.0
		var th: Node3D = part(_limb(0.092, 0.062, Person.THIGH, legs), "thigh_" + sides[i], Vector3(0.088 * s, -0.02, 0), hips)
		k = _limb(0.064, 0.048, Person.SHIN, legs)
		k.lathe(Vector3(0, -Person.SHIN, 0), [Vector2(0.066, -0.03), Vector2(0.074, 0.1), Vector2(0.088, 0.2), Vector2(0.088, 0.215)], boot, 12)
		k.lathe(Vector3(0, -Person.SHIN, 0), [Vector2(0.09, 0.185), Vector2(0.106, 0.205), Vector2(0.108, 0.25), Vector2(0.092, 0.268), Vector2(0.06, 0.262)], boot.lightened(0.22), 12)
		k.tube([Vector3(0, -Person.SHIN + 0.055, 0), Vector3(0, -Person.SHIN + 0.085, 0)], [0.077, 0.079], Color("c98f4a") if hero else boot.darkened(0.3), Color(0, 0, 0, -1), 12)
		var shin: Node3D = part(k, "shin_" + sides[i], Vector3(0, -Person.THIGH, 0), th)
		k = MeshKit.new()
		k.blob(Vector3(0, -0.012, 0.0), Vector3(0.068, 0.066, 0.078), boot)
		k.blob(Vector3(0, -0.03, 0.08), Vector3(0.068, 0.054, 0.115), boot)
		k.box(Vector3(0, -Person.ANKLE, 0.045), Vector3(0.122, 0.026, 0.27), Color("2f1d1c"), 0.96)
		part(k, "foot_" + sides[i], Vector3(0, -Person.SHIN, 0), shin)
	# the lower half of the tunic: front and back panels that swing with the legs
	for s: float in [1.0, -1.0]:
		k = MeshKit.new()
		var rows := [[0.0, 0.14, 0.112], [-0.11, 0.19, 0.168], [-0.27, 0.225, 0.19], [-0.292, 0.231, 0.196], [-0.36, 0.242, 0.206]]
		for r in rows.size() - 1:
			for i in 8:
				var pts: Array[Vector3] = []
				for q: Array in [[r, i], [r, i + 1], [r + 1, i + 1], [r + 1, i]]:
					var a: float = PI * q[1] / 8.0
					var row: Array = rows[q[0]]
					pts.append(Vector3(cos(a) * row[1] * 1.03, row[0], sin(a) * row[2] * s))
				var c: Color = scarf if r == 3 else (Pal.BRASS if r == 2 else tunic.darkened(0.05 * r))
				var n: int = k._v.size()
				for p in pts:
					k.vertex(p, Vector3(p.x, 0.05, p.z), c)
				k._i.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
		part(k, "skirt_front" if s > 0 else "skirt_back", Vector3(0, 0.05, 0), hips)
	k = MeshKit.new()
	k.tube([Vector3(0, -0.05, 0), Vector3(0, 0.04, 0), Vector3(0, 0.16, 0.006), Vector3(0, 0.28, 0.006), Vector3(0, 0.37, -0.004), Vector3(0, 0.43, -0.01), Vector3(0, 0.455, -0.01)],
		[0.122, 0.124, 0.142, 0.168, 0.152, 0.09, 0.045], tunic, tunic.lightened(0.06), 14)
	for i in k._v.size():  # flatten front to back
		k._v[i].z *= 0.76
	k.tube([Vector3(0, -0.01, 0), Vector3(0, 0.045, 0)], [0.146, 0.144], Color("5b3423"), Color(0, 0, 0, -1), 16)
	k.tube([Vector3(0, 0.044, 0), Vector3(0, 0.056, 0)], [0.141, 0.138], Color("8a5632"), Color(0, 0, 0, -1), 16)
	k.box(Vector3(0, -0.004, 0.128), Vector3(0.085, 0.062, 0.03), Pal.BRASS)
	k.box(Vector3(0, 0.008, 0.142), Vector3(0.05, 0.034, 0.012), Color("5b3423"))
	_layers(who, tunic)
	k.tube([Vector3(0, 0.40, -0.005), Vector3(0, 0.52, 0.004)], [0.05, 0.046], skin)
	k.tube([Vector3(0, 0.39, 0), Vector3(0, 0.425, 0.004), Vector3(0, 0.465, 0.002)], [0.108, 0.118, 0.072], scarf, scarf.lightened(0.08), 12)
	k.blob(Vector3(0.05, 0.40, 0.095), Vector3(0.045, 0.04, 0.036), scarf.darkened(0.08))
	if hero:
		var strap := Color("6b3f2a")
		k.tube([Vector3(-0.12, 0.38, 0.03), Vector3(-0.05, 0.28, 0.125), Vector3(0.06, 0.12, 0.122), Vector3(0.15, 0.0, 0.05), Vector3(0.165, -0.04, 0)], [0.014, 0.014, 0.014, 0.014, 0.012], strap)
		k.tube([Vector3(-0.12, 0.38, -0.02), Vector3(-0.04, 0.28, -0.125), Vector3(0.07, 0.12, -0.12), Vector3(0.165, -0.04, -0.02)], [0.014, 0.014, 0.014, 0.012], strap)
	var chest: Node3D = part(k, "chest", Vector3(0, 0.08, 0), hips)
	if hero:
		k = MeshKit.new()
		k.box(Vector3(0, -0.2, 0), Vector3(0.085, 0.17, 0.2), Color("9a6038"), 1.05)
		k.box(Vector3(0.012, -0.12, 0), Vector3(0.09, 0.1, 0.212), Color("7c4a2c"), 1.02)
		k.box(Vector3(0.055, -0.115, 0), Vector3(0.02, 0.035, 0.035), Pal.BRASS)
		k.tube([Vector3(0.0, -0.02, -0.12), Vector3(0.0, -0.02, 0.12)], [0.032, 0.032], Pal.PAPER)  # a rolled chart
		part(k, "satchel", Vector3(0.2, 0.0, -0.01), chest)
	for i in 2:
		var s: float = i * 2.0 - 1.0
		k = _limb(0.06, 0.047, 0.25, tunic.lightened(0.03))
		k.blob(Vector3(0, 0.0, 0), Vector3(0.066, 0.062, 0.066), tunic.lightened(0.05))
		if hero and i == 0:  # one leather shoulder guard
			for q in 3:
				k.blob(Vector3(0.012 * s, 0.03 - 0.04 * q, 0), Vector3(0.082 - 0.006 * q, 0.042, 0.082 - 0.004 * q), Color("8a5632").lightened(0.08 * (2 - q)), Color("5b3423"), 0.0, 0, 12, 6)
			k.blob(Vector3(0.05 * s, 0.05, 0.045), Vector3.ONE * 0.017, Pal.BRASS)
		var arm: Node3D = part(k, "arm_" + sides[i], Vector3(0.166 * s, 0.355, -0.005), chest)
		k = _limb(0.043, 0.031, 0.235, skin)
		k.tube([Vector3(0, 0.02, 0), Vector3(0, -0.07, 0)], [0.05, 0.053], tunic.darkened(0.06))
		k.lathe(Vector3(0, -0.22, 0), [Vector2(0.042, 0), Vector2(0.056, 0.13), Vector2(0.05, 0.14)], Color("7c4a2c") if hero else scarf.darkened(0.1), 10)
		k.tube([Vector3(0, -0.2, 0), Vector3(0, -0.215, 0)], [0.048, 0.046], Pal.BRASS)
		k.blob(Vector3(0, -0.285, 0.008), Vector3(0.037, 0.056, 0.046), skin)
		k.tube([Vector3(-0.012 * s, -0.26, 0.03), Vector3(-0.018 * s, -0.3, 0.05)], [0.013, 0.011], skin)
		part(k, "fore_" + sides[i], Vector3(0, -0.25, 0), arm)
	k = MeshKit.new()
	k.blob(Vector3(0, 0.135, 0.0), Vector3(0.108, 0.125, 0.118), skin, skin.darkened(0.03), 0.0, 0, 24, 16)
	k.blob(Vector3(0, 0.07, 0.022), Vector3(0.084, 0.085, 0.092), skin, skin.darkened(0.06), 0.0, 0, 24, 14)
	for i in k._v.size():  # a blush painted on, not modelled
		var p: Vector3 = k._v[i]
		k._c[i] = k._c[i].lerp(Color("e2654f"), 0.34 * smoothstep(0.034, 0.008, Vector2(absf(p.x) - 0.062, p.y - 0.068).length()) * float(p.z > 0.04))
	k.blob(Vector3(0, 0.1, 0.112), Vector3(0.0125, 0.017, 0.017), skin.lightened(0.05), skin.darkened(0.1), 0.0, 0, 12, 8)
	for s: float in [-1.0, 1.0]:
		k.blob(Vector3(0.108 * s, 0.112, -0.004), Vector3(0.016, 0.032, 0.022), skin.darkened(0.06))
	k.tube([Vector3(-0.026, 0.051, 0.106), Vector3(-0.013, 0.044, 0.111), Vector3(0, 0.0415, 0.1125), Vector3(0.013, 0.044, 0.111), Vector3(0.026, 0.051, 0.106)], [0.002, 0.004, 0.0045, 0.004, 0.002], Color("7d322f"), Color(0, 0, 0, -1), 6)
	_hair(k, style, hair, scarf)
	var head: Node3D = part(k, "head", Vector3(0, 0.51, 0.006), chest)
	head.scale = Vector3.ONE * HEAD
	for i in 2:
		var s: float = i * 2.0 - 1.0
		k = MeshKit.new()
		var iris := Color(IRIS.get(who, "7a4a28") as String)
		k.blob(Vector3.ZERO, Vector3(0.028, 0.031, 0.010), Color("fff6ea"), Color(0, 0, 0, -1), 0.0, 0, 18, 10)
		k.blob(Vector3(-0.003 * s, -0.001, 0.0045), Vector3(0.0215, 0.0275, 0.0085), iris.darkened(0.3), iris.lightened(0.25), 0.0, 0, 18, 10)
		k.blob(Vector3(-0.003 * s, 0.001, 0.0075), Vector3(0.012, 0.0165, 0.0075), Color("1f1216"), Color(0, 0, 0, -1), 0.0, 0, 14, 8)
		k.blob(Vector3(0.006, 0.010, 0.0145), Vector3(0.0065, 0.0075, 0.003), Color.WHITE)
		k.blob(Vector3(-0.009, -0.012, 0.0125), Vector3(0.0032, 0.0036, 0.002), Color.WHITE)
		k.blob(Vector3(0, 0.027, -0.001), Vector3(0.034, 0.013, 0.0145), skin, skin, 0.0, 0, 16, 8)  # upper lid
		k.tube([Vector3(-0.031 + 0.004 * minf(0.0, s), 0.007, 0.003), Vector3(-0.019, 0.019, 0.0115), Vector3(0, 0.0235, 0.0145), Vector3(0.019, 0.019, 0.0115), Vector3(0.031 + 0.004 * maxf(0.0, s), 0.007, 0.003)], [0.002, 0.0045, 0.005, 0.0045, 0.002], Color("2a1719"), Color(0, 0, 0, -1), 6)
		part(k, "eye_" + sides[i], Vector3(0.046 * s, 0.114, 0.104), head).rotation.y = 0.36 * s
		k = MeshKit.new()
		k.tube([Vector3(-0.026, 0, -0.004), Vector3(0, 0.006, 0.002), Vector3(0.026, 0, -0.004)], [0.005, 0.0095, 0.005], hair.darkened(0.1))
		part(k, "brow_" + sides[i], Vector3(0.047 * s, Person.BROW, 0.108), head)
	if style == "braid":
		for i in 7:
			var b := MeshKit.new()
			var r: float = 0.041 - i * 0.0035
			if i == 6:
				b.blob(Vector3(0, -0.03, 0), Vector3(0.026, 0.05, 0.026), hair)
				b.tube([Vector3(0, 0.02, 0), Vector3(0, -0.01, 0)], [0.026, 0.026], scarf)
			else:
				b.blob(Vector3(0.011, -0.02, 0), Vector3(r, 0.05, r), hair.lightened(0.07), hair)
				b.blob(Vector3(-0.011, -0.05, 0), Vector3(r, 0.05, r), hair.lightened(0.04), hair)
			part(b, "braid_%d" % i, Vector3(0, 0.05 - 0.066 * i, -0.118), head)
	if CAPES.has(who):  # one sheet of cloth; Person bends it along a hanging chain (metres down the cloth are -y)
		var cloth := Color(CAPES[who] as String)
		k = MeshKit.new()
		const DOWN := 14
		const ACROSS := 8
		for r in DOWN + 1:
			for c in ACROSS + 1:
				var t: float = float(r) / DOWN
				var u: float = float(c) / ACROSS * 2.0 - 1.0
				var tail: float = 0.05 * cos(u * PI * 2.0) * t  # a hem with two soft points
				var p := Vector3(u * lerpf(0.15, 0.27, pow(t, 0.8)), -(Person.CAPE + tail) * t, -0.035 * (1.0 - u * u) - 0.014 * cos(u * 9.0) * t)
				var tone: Color = Pal.BRASS if r >= DOWN - 1 else cloth.lightened(0.12 * (1.0 - t)).darkened(0.10 * (0.5 - 0.5 * cos(u * 9.0)) * t)
				k.vertex(p, Vector3(u * 0.35, 0, -1), tone)
		for r in DOWN:
			for c in ACROSS:
				var i: int = r * (ACROSS + 1) + c
				k._i.append_array([i, i + 1, i + ACROSS + 2, i, i + ACROSS + 2, i + ACROSS + 1])
		part(k, "cape", Vector3(0, 0.405, -0.09), chest)
	k = MeshKit.new()


## What is worn over the tunic: a mantle with brooches to hold a cape, or an open waistcoat.
func _layers(who: String, tunic: Color) -> void:
	var from: int = k._v.size()
	if CAPES.has(who):
		var cloth := Color(CAPES[who] as String)
		k.lathe(Vector3.ZERO, [Vector2(0.212, 0.315), Vector2(0.205, 0.345), Vector2(0.165, 0.395), Vector2(0.09, 0.43)], cloth, 20, cloth.lightened(0.14))
		k.lathe(Vector3.ZERO, [Vector2(0.204, 0.306), Vector2(0.219, 0.31), Vector2(0.214, 0.325)], Pal.BRASS, 20)
	else:
		var vest: Color = tunic.darkened(0.38)
		k.lathe(Vector3.ZERO, [Vector2(0.134, 0.055), Vector2(0.152, 0.16), Vector2(0.178, 0.28), Vector2(0.16, 0.37)], vest, 20, vest.lightened(0.1))
		for i in range(from, k._v.size()):  # open down the front
			var p: Vector3 = k._v[i]
			if p.z > 0.0 and absf(p.x) < 0.07:
				k._v[i] = Vector3(p.x, p.y, p.z * 0.6)
	for i in range(from, k._v.size()):
		k._v[i].z *= 0.80
	if CAPES.has(who):
		for s: float in [-1.0, 1.0]:
			k.blob(Vector3(0.09 * s, 0.372, 0.112), Vector3(0.024, 0.024, 0.014), Pal.BRASS, Pal.BRASS_DARK)


func _col(k: String) -> Color:
	return Color(_look[k] as String)


func _limb(a: float, b: float, length: float, c: Color, c2: Color = Color(0, 0, 0, -1)) -> MeshKit:
	var k := MeshKit.new()
	var l: float = -length
	k.tube([Vector3(0, a * 0.7, 0), Vector3(0, a * 0.35, 0), Vector3(0, l * 0.3, 0), Vector3(0, l * 0.75, 0), Vector3(0, l, 0), Vector3(0, l - b * 0.6, 0)],
		[a * 0.55, a * 0.95, a, lerpf(a, b, 0.8), b, b * 0.5], c, c2, 9)
	return k


func _hair(k: MeshKit, style: String, hair: Color, scarf: Color) -> void:
	var hi: Color = hair.lightened(0.1)
	k.blob(Vector3(0, 0.158, -0.022), Vector3(0.122, 0.122, 0.122), hi, hair, 0.0, 0, 16, 10)
	k.blob(Vector3(0, 0.085, -0.055), Vector3(0.105, 0.105, 0.082), hair)
	if style in ["braid", "bun"]:
		for s: float in [-1.0, 1.0]:  # parted fringe and side locks
			k.tube([Vector3(0.0, 0.268, 0.03), Vector3(0.05 * s, 0.243, 0.092), Vector3(0.098 * s, 0.185, 0.075), Vector3(0.114 * s, 0.11, 0.036), Vector3(0.106 * s, 0.05, 0.02)], [0.02, 0.032, 0.029, 0.021, 0.008], hi, hair)
			k.tube([Vector3(0.0, 0.262, 0.02), Vector3(0.022 * s, 0.25, 0.09), Vector3(0.062 * s, 0.205, 0.11)], [0.02, 0.026, 0.01], hi, hair)
	match style:
		"braid":
			k.tube([Vector3(0, 0.08, -0.115), Vector3(0, 0.05, -0.125)], [0.05, 0.042], scarf)
		"bun":
			k.blob(Vector3(0, 0.245, -0.095), Vector3(0.068, 0.062, 0.062), hi, hair)
		"beard":
			k.blob(Vector3(0, 0.03, 0.06), Vector3(0.082, 0.085, 0.062), hi, hair)
			k.blob(Vector3(0, -0.05, 0.075), Vector3(0.05, 0.075, 0.035), hair)
			k.tube([Vector3(-0.045, 0.05, 0.108), Vector3(0, 0.066, 0.122), Vector3(0.045, 0.05, 0.108)], [0.008, 0.013, 0.008], hi)
		"hat":
			k.lathe(Vector3(0, 0.2, -0.008), [Vector2(0.25, -0.012), Vector2(0.24, 0.0), Vector2(0.13, 0.03), Vector2(0.115, 0.09), Vector2(0.075, 0.125), Vector2(0.0, 0.132)], Color("ecc877"), 18)
			k.tube([Vector3(0, 0.225, -0.008), Vector3(0, 0.255, -0.008)], [0.127, 0.122], scarf.darkened(0.3), Color(0, 0, 0, -1), 16)
		"cap":
			k.blob(Vector3(0, 0.205, -0.012), Vector3(0.132, 0.095, 0.132), scarf, scarf.darkened(0.1), 0.0, 0, 14)
			k.blob(Vector3(0, 0.198, 0.115), Vector3(0.085, 0.012, 0.075), scarf.darkened(0.2))

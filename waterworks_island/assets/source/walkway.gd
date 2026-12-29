extends AssetSource
## The jetty and the rope bridge. Their length comes from data/island.json, so bake again after moving them.


func names() -> Array[String]:
	return ["jetty", "bridge"]


func build() -> void:
	var wood := Color("a9764a")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/island.json"))[names()[variant]]
	var length: float = Vector2(d["from"][0], d["from"][1]).distance_to(Vector2(d["to"][0], d["to"][1]))
	var steps: int = int(length / 0.42)
	var rope: bool = d["h"] > 3.0
	for i in steps:
		var z: float = length * (i + 0.5) / steps
		k.box(Vector3(0.03 * sin(i * 2.7), -0.14, z), Vector3(d["w"] * 2.0, 0.13, length / steps * 0.9), wood.lightened(0.10 * sin(i * 1.7)) if sin(i * 1.7) > 0.0 else wood.darkened(-0.16 * sin(i * 1.7)))
	for x: float in [-1.0, 1.0]:
		var side: float = x * (d["w"] - 0.08)
		k.box(Vector3(side * 0.7, -0.34, length * 0.5), Vector3(0.2, 0.2, length), wood.darkened(0.25))
		var posts: int = maxi(2, int(length / 3.2))
		for i in posts + 1:
			var z: float = length * i / posts
			if rope or i % 2 == 0:
				k.cylinder(Vector3(side, -4.5, z), 0.13, 5.5, wood.darkened(0.12), 0.11, 8)
			if rope and i < posts:
				var pts := PackedVector3Array()
				var r := PackedFloat32Array()
				for q in 7:
					var t: float = q / 6.0
					pts.append(Vector3(side, 0.9 - 0.9 * t * (1.0 - t), z + length / posts * t))
					r.append(0.035)
				k.tube(pts, r, Color("e8d3a2"), Color(0, 0, 0, -1), 5)
	if not rope:
		k.cylinder(Vector3(-d["w"] + 0.1, 0, length - 0.4), 0.09, 1.7, wood.darkened(0.2), 0.08, 8)
		k.box(Vector3(-d["w"] + 0.1, 1.35, length - 0.4), Vector3(0.3, 0.36, 0.3), Color(1.0, 0.85, 0.45, 0.2))
		k.lathe(Vector3(-d["w"] + 0.1, 1.71, length - 0.4), [Vector2(0.26, 0), Vector2(0, 0.24)], Pal.INK.lightened(0.2), 8)
		for i in 3:
			k.box(Vector3(0.9, 0, 2.0 + i * 0.75), Vector3(0.6, 0.45 + 0.1 * i, 0.6), Color("b98350"))

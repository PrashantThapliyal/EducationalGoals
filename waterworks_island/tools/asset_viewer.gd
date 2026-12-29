extends Node3D
## Shows one model at a time, lit as in the game. Open tools/asset_viewer.tscn and press F6.
## Left and right change the model, drag turns it, the wheel zooms, W switches dry and watered,
## and for people 1 to 6 change the movement. With -- --sheet=<folder> it saves a picture of each model.

const POSES := [["", 0.0], ["", 1.8], ["", 6.2], ["kneel", 0.0], ["cheer", 0.0], ["wave", 0.0]]

var _names: Array = []
var _at: int = 0
var _shown: Node3D
var _turn: float = 0.6
var _tilt: float = 0.3
var _far: float = 1.0
var _size: float = 1.0
var _mid: float = 0.5
var _wet := true
var _cam := Camera3D.new()
var _label := Label.new()
var _solid := ShaderMaterial.new()
var _plant := ShaderMaterial.new()
var _catalog: Dictionary


func _ready() -> void:
	_solid.shader = load("res://shaders/solid.gdshader")
	_plant.shader = load("res://shaders/plant.gdshader")
	_catalog = JSON.parse_string(FileAccess.get_file_as_string("res://assets/catalog.json"))
	_names = _catalog.keys()
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.82, 0.75, 0)
	sun.shadow_enabled = true
	sun.light_color = Color("ffeac6")
	sun.light_energy = 0.54
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9cc7c4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7f9df0")
	env.ambient_light_energy = 0.62
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_cam.fov = 35
	add_child(_cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	_label.position = Vector2(20, 14)
	_label.add_theme_font_override("font", Pal.BODY)
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Pal.INK)
	layer.add_child(_label)
	show_model(0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sheet="):
			_label.visible = false
			for i in _names.size():
				show_model(i)
				for f in 8:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a.trim_prefix("--sheet="), _names[i]])
			get_tree().quit()


func show_model(i: int) -> void:
	_at = posmod(i, _names.size())
	if _shown:
		_shown.free()
	var called: String = _names[_at]
	var leafy: bool = String(_catalog[called]["source"]) in ["tree.gd", "fruit_tree.gd", "oranges.gd", "palm.gd", "conifer.gd", "bush.gd", "grass.gd", "wildflower.gd"]
	var place: Variant = Landmark.MODELS.find_key(called)
	if called.begins_with("person_"):
		_shown = Person.make(called.trim_prefix("person_"), _solid)
	elif place != null:
		_shown = Landmark.make(place, _solid)
	else:
		_shown = Assets.scene(called, _plant if leafy else _solid)
	add_child(_shown)
	var box := AABB()
	for m: MeshInstance3D in _shown.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree():
			box = box.merge(m.global_transform * m.get_aabb())
	if _shown is Person:
		box = AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 1.75, 0.8))
	_size = maxf(box.size.length(), 0.1)
	_mid = box.get_center().y
	_far = 1.75
	_water()
	_label.text = "%s     %d of %d     %d triangles     made by assets/source/%s" % [called, _at + 1, _names.size(), int(_catalog[called]["triangles"]), _catalog[called]["source"]]


func _water() -> void:
	_plant.set_shader_parameter("wells", PackedVector3Array([Vector3(0, 0, 50.0 if _wet else 0.0)]))
	if _shown is Landmark:
		(_shown as Landmark).wet = 1.0 if _wet else 0.0


func _process(_delta: float) -> void:
	var d: float = _size * _far
	_cam.position = Vector3(sin(_turn) * cos(_tilt), sin(_tilt), cos(_turn) * cos(_tilt)) * d + Vector3(0, _mid, 0)
	_cam.near = maxf(0.005, d * 0.02)
	_cam.look_at(Vector3(0, _mid, 0))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask != 0:
		_turn -= e.relative.x * 0.01
		_tilt = clampf(_tilt + e.relative.y * 0.008, -0.4, 1.4)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_far = clampf(_far * (0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 0.4, 4.0)
	elif e is InputEventKey and e.pressed:
		if e.keycode in [KEY_RIGHT, KEY_LEFT]:
			show_model(_at + (1 if e.keycode == KEY_RIGHT else -1))
		elif e.keycode == KEY_W:
			_wet = not _wet
			_water()
		elif _shown is Person and e.keycode >= KEY_1 and e.keycode <= KEY_6:
			(_shown as Person).pose = POSES[e.keycode - KEY_1][0]
			(_shown as Person).speed = POSES[e.keycode - KEY_1][1]

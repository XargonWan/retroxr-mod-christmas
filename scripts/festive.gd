extends "res://mods/xargon.christmas/scripts/hanging.gd"

@export var kind := ""
@export var label := ""
var choice := 0
var glow: StandardMaterial3D

var display_name: String:
	get: return label

func _load_settings(state: PackedStringArray) -> void:
	choice = int(state[0] == "1") if not state[0].is_empty() else int(kind == "comet")
	if kind in ["merry","holidays"]:
		var letters := Label3D.new()
		letters.text = label
		letters.modulate = Color("ffdb79")
		letters.outline_modulate = Color("713515")
		letters.outline_size = 8
		letters.position = Vector3(0,.01,.042)
		letters.font_size = 78
		letters.pixel_size = .00105
		$Model.add_child(letters)
	elif kind == "comet":
		glow = StandardMaterial3D.new()
		glow.albedo_color = Color("fff3bc")
		glow.emission_enabled = true
		glow.emission = Color("ffd451")
		var points := PackedVector3Array()
		for i in 10:
			var a := i*PI/5
			points.append(Vector3(.193,.008,.049)+Vector3(sin(a),cos(a),0)*(.093 if i%2==0 else .046))
		for j in 3:
			for i in 8:
				var u := (i+.5)/8.0
				points.append(Vector3(.135-.444*u,.016-j*.032+.07*u*u-.019*j*u,.029))
		var bulb := SphereMesh.new()
		bulb.radius = .008
		bulb.height = .016
		bulb.radial_segments = 6
		bulb.rings = 2
		bulb.material = glow
		var lights := MultiMeshInstance3D.new()
		lights.multimesh = MultiMesh.new()
		lights.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		lights.multimesh.mesh = bulb
		lights.multimesh.instance_count = points.size()
		for i in points.size():
			lights.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
		lights.name = "CometLights"
		$Model.add_child(lights)
		action_pressed.connect(_toggle)
	_apply()

func _apply() -> void:
	if kind == "stocking":
		$Model.mesh = load("res://mods/xargon.christmas/models/%s.tres" % ["stocking","stocking_green"][choice])
	if kind == "comet":
		glow.albedo_color = Color("fff8ce" if choice else "654630")
		glow.emission_energy_multiplier = 2.4 if choice else 0.0

func _toggle(_hand: Variant) -> void:
	options_choose(0,1-choice)

func _save_settings() -> void:
	set_meta("model_variant",str(choice)+"|"+_mount())

func options_choices() -> Array:
	if kind == "stocking":
		return [{"caption":"Colour","items":["Red","Green"],"selected":choice}]
	if kind == "comet":
		return [{"caption":"LED","items":["Off","On"],"selected":choice}]
	return []

func options_choose(row: int, item: int) -> void:
	if row == 0 and item in [0,1]:
		choice = item
		_apply()
		_save_settings()

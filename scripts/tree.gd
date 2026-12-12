extends XRToolsPickable

const PROGRAMS := [["Combo", "Waves", "Sequential"], ["Slo-glo", "Chase", "Slow fade"], ["Twinkle", "Steady"]]
const IDS := ["combo", "waves", "sequential", "slo_glo", "chase", "fade", "twinkle", "steady"]
const STYLES := ["classic", "nordic", "alpine"]
var style := 0
var display_name := "Christmas Tree"
var powered := true
var program := 7
var _material: ShaderMaterial

func _ready() -> void:
	super()
	# RetroXR restores this metadata before adding the prop to the room.
	var saved := str(get_meta(&"model_variant", "steady"))
	var parts := saved.split("/", false, 1)
	if parts.size() == 2:
		style = maxi(0, STYLES.find(parts[0]))
		saved = parts[1]
	var index := IDS.find(saved.trim_prefix("off_"))
	if index >= 0:
		program = index
		powered = not saved.begins_with("off_")
	_material = $Lights.material_override
	_apply_style()
	action_pressed.connect(_toggle)
	_update_lights()

func _apply_style() -> void:
	var base := "res://mods/xargon.christmas/models/"
	var id: String = STYLES[style]
	$Model.mesh = load(base + id + ".tres")
	$Lights.mesh = load(base + id + "_lights.tres")
	if $PickableHighlight.has_method("rebuild_overlays"):
		$PickableHighlight.rebuild_overlays()

func _toggle(_hand: Variant) -> void:
	set_lit(not powered)

func set_lit(on: bool) -> void:
	powered = on
	_update_lights()

func _update_lights() -> void:
	_material.set_shader_parameter("pattern", program if powered else -1)
	set_meta(&"model_variant", STYLES[style] + "/" + ("" if powered else "off_") + IDS[program])

func options_choices() -> Array:
	var rows := [{"caption": "Lights", "items": ["Off", "On"], "selected": int(powered)}]
	for i in PROGRAMS.size():
		var selection := program - i * 3
		rows.append({"caption": ["Patterns", "Effects", "Other"][i], "items": PROGRAMS[i],
			"selected": selection if selection >= 0 and selection < PROGRAMS[i].size() else -1})
	rows.append({"caption": "Tree", "items": ["Classic", "Nordic", "Alpine"], "selected": style})
	return rows

func options_choose(row: int, item: int) -> void:
	if row == PROGRAMS.size() + 1 and item >= 0 and item < STYLES.size():
		style = item
		_apply_style()
		_update_lights()
	elif row == 0 and item in [0, 1]:
		set_lit(item == 1)
	elif row > 0 and row <= PROGRAMS.size() and item >= 0 and item < PROGRAMS[row - 1].size():
		program = (row - 1) * 3 + item
		set_lit(true)

func remote_layout() -> Array:
	return [{"id": "power", "glyph": "power", "col": 0, "row": 0, "span": 3}]

func remote_activate(id: String) -> void:
	if id == "power":
		set_lit(not powered)

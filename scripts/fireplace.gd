extends Table

var flames := MeshInstance3D.new()

var display_name := "Christmas Fireplace"

func grab_hold_seconds() -> float:
	return HoldToGrab.DEFAULT_SECONDS

func spawns_on_floor() -> bool:
	return true

func _ready() -> void:
	super()
	flames.mesh = QuadMesh.new()
	flames.mesh.size = Vector2(.48,.43)
	flames.position = Vector3(0,.312,.025)
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://mods/xargon.christmas/scripts/embers.gdshader")
	flames.material_override = material
	add_child(flames)
	flames.visible = get_meta("model_variant","on") != "off"
	action_pressed.connect(_toggle)

func _toggle(_hand: Variant) -> void:
	options_choose(0,int(not flames.visible))

func options_choices() -> Array:
	return [{"caption":"Fire","items":["Off","On"],"selected":int(flames.visible)}]

func options_choose(row: int, item: int) -> void:
	if row == 0 and item in [0,1]:
		flames.visible = item == 1
		set_meta("model_variant","on" if flames.visible else "off")

extends XRToolsPickable

const COLORS := ["ruby","honey","blue","mint","plum"]

func _ready() -> void:
	var color := str(get_meta("model_variant","ruby"))
	if color not in COLORS:
		color = "ruby"
	$Model.mesh = load("res://mods/xargon.christmas/models/%s_lid.tres" % color)
	var bounds: AABB = $Model.mesh.get_aabb()
	var shape := BoxShape3D.new()
	shape.size = bounds.size
	for collider in [$Body,$PointerArea/Body]:
		collider.shape = shape
		collider.position = bounds.get_center()
	super()

func display_name() -> String:
	return "Christmas Present Lid"

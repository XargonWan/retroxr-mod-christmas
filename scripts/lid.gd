extends XRToolsPickable

const Entry := preload("res://mods/xargon.christmas/mod_main.gd")
var display_name := "Christmas Box Lid"

func _ready() -> void:
	var color := str(get_meta("model_variant","ruby"))
	if color not in Entry.GIFTS:
		color = "ruby"
	display_name = Entry.GIFTS[color] + " Lid"
	name = display_name
	$Model.mesh = load("res://mods/xargon.christmas/models/%s_lid.tres" % color)
	var bounds: AABB = $Model.mesh.get_aabb()
	var shape := BoxShape3D.new()
	shape.size = bounds.size
	for collider in [$Body,$PointerArea/Body]:
		collider.shape = shape
		collider.position = bounds.get_center()
	super()

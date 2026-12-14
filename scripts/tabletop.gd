extends "res://mods/xargon.christmas/scripts/prop.gd"

const HEIGHTS := [.10,.20,.30,.40,.60,1.0]
var selected := 1

func _ready() -> void:
	super()
	if label == "Christmas Flower":
		options_choose(0,int(get_meta("model_variant","0")))
	else:
		var index := clampi(int(get_meta("model_variant","1")),0,5)
		options_choose(floori(index/3.0),index%3)

func options_choices() -> Array:
	if label == "Christmas Flower":
		return [{"caption":"Flower","items":["Poinsettia","Edelweiss"],"selected":selected}]
	var rows := []
	for i in 2:
		var items := []
		for h in HEIGHTS.slice(i*3,i*3+3):
			items.append("%d cm" % roundi(h*100))
		var slot := selected-i*3
		rows.append({"caption":"Height","items":items,"selected":slot if slot in [0,1,2] else -1})
	return rows

func options_choose(row: int, item: int) -> void:
	if label == "Christmas Flower":
		if row == 0 and item in [0,1]:
			selected = item
			$Model.mesh = load("res://mods/xargon.christmas/models/%s.tres" % ["flower","edelweiss"][item])
			set_meta("model_variant",str(item))
		return
	if row not in [0,1] or item not in [0,1,2]:
		return
	selected = row*3+item
	var height: float = HEIGHTS[selected]
	var bounds: AABB = $Model.mesh.get_aabb()
	var factor := height/bounds.size.y
	$Model.scale = Vector3.ONE*factor
	var shape := BoxShape3D.new()
	shape.size = bounds.size*factor
	for collider in [$Body,$PointerArea/Body]:
		collider.shape = shape
		collider.position = bounds.get_center()*factor
	set_meta("model_variant",str(selected))

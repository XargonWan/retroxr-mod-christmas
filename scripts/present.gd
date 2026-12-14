extends "res://mods/xargon.christmas/scripts/prop.gd"

const Gifts := preload("res://mods/xargon.christmas/scripts/gift_catalog.gd")
const EMPTY := "opened"
const LID := "xargon.christmas:lid"
const WALL := .006
@export var wrap := "ruby"
var size: Vector3
var cover := MeshInstance3D.new()
var opened := false
var busy := false

func _ready() -> void:
	size = $Body.shape.size
	opened = get_meta("model_variant","") == EMPTY
	cover.mesh = load("res://mods/xargon.christmas/models/%s_lid.tres" % wrap)
	cover.position.y = size.y*.435
	add_child(cover)
	cover.visible = not opened
	if opened:
		_hollow()
	super()
	action_pressed.connect(_open)
	if not opened and wrapped_key().is_empty():
		_reserve.call_deferred()

func _space() -> Vector3:
	return size - Vector3(.018,.014+size.y*.13,.018)

func wrapped_key() -> String:
	return "" if opened else str(get_meta("model_variant","")).trim_prefix("gift/").get_slice("/",0)

func _reserve() -> void:
	if not is_inside_tree() or opened or not wrapped_key().is_empty():
		return
	var ancestor: Node = self
	while ancestor:
		if ancestor.has_meta("_menu_picture"):
			return
		ancestor = ancestor.get_parent()
	var rows := Gifts.choices(wrap,_space(),Gifts.occupied(self),"")
	if not rows.is_empty():
		set_meta("model_variant","gift/"+rows[0].key+"/"+rows[0].data.type)

func options_choices() -> Array:
	return [] if opened else [{"caption":"Lid","items":["Remove lid"],"selected":-1}]

func options_choose(row: int, item: int) -> void:
	if row == 0 and item == 0:
		_open(null)

func _panel(span: Vector3, center: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = span
	for body in [self,$PointerArea]:
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = center
		body.add_child(collider)

func _hollow() -> void:
	$Body.disabled = true
	$PointerArea/Body.disabled = true
	_panel(Vector3(size.x,WALL,size.z),Vector3.DOWN*(size.y-WALL)*.5)
	var h := size.y*.92-WALL
	var y := (h-size.y)*.5+WALL
	for side in [-.5,.5]:
		_panel(Vector3(WALL,h,size.z),Vector3(side*(size.x-WALL),y,0))
		_panel(Vector3(size.x-2*WALL,h,WALL),Vector3(0,y,side*(size.z-WALL)))

# Merge real visible geometry and solid colliders, including off-centre
# origins. Pointer hit areas, viewports and invisible highlights are excluded.
static func bounds(node: Node, xf: Transform3D, root_body: Node) -> AABB:
	var box := AABB()
	if node is MeshInstance3D and node.mesh:
		box = xf * node.get_aabb()
	elif node is MultiMeshInstance3D and node.multimesh:
		box = xf * node.get_aabb()
	elif node is CollisionShape3D and node.shape and not node.disabled and node.get_parent() == root_body:
		box = xf * node.shape.get_debug_mesh().get_aabb()
	for child in node.get_children():
		if child is Node3D and child.visible and not child is Area3D and child.name != &"PointerArea":
			var part := bounds(child,xf*child.transform,root_body)
			if part.has_surface():
				box = box.merge(part) if box.has_surface() else part
	return box

func _open(_hand: Variant) -> void:
	if opened or busy or not is_inside_tree():
		return
	busy = true
	_unpack.call_deferred()

func _unpack() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	var room := get_tree().current_scene
	if not room:
		busy = false
		return
	var loader := ScenePersistence.new()
	var lid := loader.deserialize_object({"type":LID,"model_variant":wrap})
	if lid == null:
		busy = false
		return
	var failed := {}
	var form := str(get_meta("model_variant","")).get_slice("/",2)
	for row: Dictionary in Gifts.choices(wrap,_space(),Gifts.occupied(self),wrapped_key(),form):
		var kind: String = row.data.get("model_id",row.data.type)
		if failed.has(kind):
			continue
		failed[kind] = true
		var item := loader.deserialize_object(row.data)
		if not item is RigidBody3D:
			if item:
				item.free()
			continue
		item.visible = false
		item.position = room.to_local(global_position)
		room.add_child(item)
		var scale_basis := Basis.from_scale(item.scale)
		if kind == "tv":
			scale_basis = Basis.from_scale(Vector3.ONE*row.data.scale_factor)
		var box := bounds(item,Transform3D(scale_basis,Vector3.ZERO),item)
		var turn: Variant = Gifts.orientation(box.size,_space())
		if turn == null or not box.has_surface():
			item.free()
			continue
		var local_box: AABB = Transform3D(turn,Vector3.ZERO) * box
		var center := Vector3.UP*((local_box.size.y-size.y)*.5+WALL+.003)
		var pose := Transform3D(turn*scale_basis,center-local_box.get_center())
		opened = true
		set_meta("model_variant",EMPTY)
		_hollow()
		cover.hide()
		item.global_transform = global_transform*pose
		item.linear_velocity = linear_velocity
		item.angular_velocity = angular_velocity
		item.add_to_group("spawned")
		item.visible = true
		room.add_child(lid)
		lid.add_to_group("spawned")
		lid.global_transform = cover.global_transform
		lid.global_position += global_basis.y*.025
		lid.linear_velocity = linear_velocity + global_basis*(Vector3.UP*1.25+Vector3.RIGHT*(size.x+.065)*4)
		busy = false
		return
	lid.free()
	busy = false
	push_warning("Christmas Decorations: no compatible present could be built. Box remains sealed.")

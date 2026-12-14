extends "res://mods/xargon.christmas/scripts/prop.gd"

const Gifts := preload("res://mods/xargon.christmas/scripts/gift_catalog.gd")
const EMPTY := "opened"
const LID := "xargon.christmas:lid"
const WALL := .006
const BOTTOM := .024
@export var wrap := "ruby"
var size: Vector3
const PULL := .045
const Sparkle := preload("res://mods/xargon.christmas/scripts/sparkle.gd")
var cover: XRToolsPickable
var preview: MeshInstance3D
var holder: Node3D
var beam := false
var baseline := 0.0
var sampling := false
var opened := false
var busy := false

func _ready() -> void:
	size = $Body.shape.size
	opened = get_meta("model_variant","") == EMPTY
	super()
	set_physics_process(false)
	if opened:
		_hollow()
		return
	# A menu thumbnail must not create another object in the room.
	preview = MeshInstance3D.new()
	preview.mesh = load("res://mods/xargon.christmas/models/%s_lid.tres" % wrap)
	preview.position.y = size.y*.435
	add_child(preview)
	var ancestor: Node = self
	while ancestor:
		if ancestor.has_meta("_menu_picture"):
			return
		ancestor = ancestor.get_parent()
	add_to_group(Gifts.WRAPPED)
	_attach.call_deferred()
	_reserve.call_deferred()

func _seat() -> Transform3D:
	return global_transform.translated_local(Vector3.UP*size.y*.435)

func _attach() -> void:
	if not is_inside_tree() or opened or is_queued_for_deletion():
		return
	var room := get_tree().current_scene
	if not room or not room.is_ancestor_of(self):
		return
	# Keep the same body in the hand through the break. Reparenting a held
	# XRToolsPickable would release its grab driver on exit_tree.
	cover = ScenePersistence.new().deserialize_object({"type":LID,"model_variant":wrap})
	if not cover:
		return
	cover.remove_from_group("spawned")
	cover.freeze = true
	cover.transform = room.global_transform.affine_inverse()*_seat()
	room.add_child(cover)
	cover.add_collision_exception_with(self)
	cover.grabbed.connect(_grab.bind(false))
	cover.ray_grabbed.connect(_grab.bind(true))
	cover.dropped.connect(_let_go)
	cover.ray_dropped.connect(_let_go)
	cover.tree_exiting.connect(_lost)
	preview.hide()
	process_physics_priority = 100
	set_physics_process(true)

func _exit_tree() -> void:
	if not opened and is_instance_valid(cover):
		cover.queue_free()
	super()

func _lost() -> void:
	if opened or not is_inside_tree() or is_queued_for_deletion():
		return
	holder = null
	set_physics_process(false)
	preview.show()
	_attach.call_deferred()

func _grab(_lid: Node, by: Node3D, ray: bool) -> void:
	holder = by
	beam = ray
	# The beam recentres on the pointer on its first tick.
	sampling = ray
	baseline = to_local(by.global_position).y

func _let_go(_lid: Node) -> void:
	holder = null
	cover.freeze = true
	cover.linear_velocity = Vector3.ZERO
	cover.angular_velocity = Vector3.ZERO
	cover.global_transform = _seat()

func _physics_process(_dt: float) -> void:
	if not is_instance_valid(cover) or opened:
		return
	var lift := 0.0
	if is_instance_valid(holder):
		var y := to_local(cover.global_position if beam else holder.global_position).y
		if sampling:
			baseline = y
			sampling = false
		lift = maxf(0.0,y-baseline)
		if lift >= PULL and not busy:
			busy = true
			_unpack.call_deferred()
	# Only a few millimetres of play until the rim releases.
	cover.global_transform = _seat().translated_local(Vector3.UP*minf(lift*.15,.007))

func _detach() -> void:
	set_physics_process(false)
	cover.grabbed.disconnect(_grab)
	cover.ray_grabbed.disconnect(_grab)
	cover.dropped.disconnect(_let_go)
	cover.ray_dropped.disconnect(_let_go)
	cover.tree_exiting.disconnect(_lost)
	cover.remove_collision_exception_with(self)
	cover.restore_freeze = false
	cover.add_to_group("spawned")
	cover.global_transform = _seat().translated_local(Vector3.UP*PULL)
	holder = null
	preview.queue_free()
	Sparkle.play(self)

func _space() -> Vector3:
	return size - Vector3(.015,BOTTOM+.008+size.y*.13,.015)

func wrapped_key() -> String:
	return "" if opened else str(get_meta("model_variant","")).trim_prefix("gift/").get_slice("/",0)

func _reserve() -> void:
	if not is_inside_tree() or opened or not is_in_group(Gifts.WRAPPED) or is_queued_for_deletion():
		return
	# Revalidate duplicated saved boxes as well as newly created ones.
	var form := str(get_meta("model_variant","")).get_slice("/",2)
	var rows := Gifts.choices(wrap,_space(),Gifts.occupied(self),wrapped_key(),form)
	if not rows.is_empty():
		set_meta("model_variant","gift/"+rows[0].key+"/"+rows[0].data.type)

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
	_panel(Vector3(size.x,BOTTOM,size.z),Vector3.DOWN*(size.y-BOTTOM)*.5)
	var h := size.y*.92-BOTTOM
	var y := (h-size.y)*.5+BOTTOM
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

func _unpack() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	var room := get_tree().current_scene
	if not room or not is_instance_valid(holder) or not is_instance_valid(cover):
		busy = false
		return
	var loader := ScenePersistence.new()
	var failed := {}
	var form := str(get_meta("model_variant","")).get_slice("/",2)
	for row: Dictionary in Gifts.choices(wrap,_space(),Gifts.occupied(self),wrapped_key(),form):
		var kind: String = row.data.get("model_id",row.data.type)
		var gift := Gifts.package(row.data)
		# A long box failing to fit does not rule out a fresh jewel case.
		var shape_id := kind
		if kind == "disc":
			shape_id += "/" + str(gift.data.case_family) + "/" + str(gift.data.case_variant)
		if failed.has(shape_id):
			continue
		failed[shape_id] = true
		var item := loader.deserialize_object(gift.data)
		if not item is RigidBody3D or (not gift.slots.is_empty() and not item.has_method("spawn_contents_over_frames")):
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
		# RetroXR case fronts point along +Z. Lay the artwork face up.
		if not gift.slots.is_empty() and (turn * Vector3.BACK).y < -.5:
			turn = Basis(Vector3.RIGHT,PI)*turn
		var local_box: AABB = Transform3D(turn,Vector3.ZERO) * box
		var center := Vector3.UP*((local_box.size.y-size.y)*.5+BOTTOM+.003)
		var pose := Transform3D(turn*scale_basis,center-local_box.get_center())
		# Transfer the reservation before any opening callbacks run.
		item.set_meta(Gifts.AWARDED,row.key)
		item.add_to_group("spawned")
		remove_from_group(Gifts.WRAPPED)
		opened = true
		set_meta("model_variant",EMPTY)
		_hollow()
		_detach()
		item.global_transform = global_transform*pose
		item.linear_velocity = linear_velocity
		item.angular_velocity = angular_velocity
		item.visible = true
		if not gift.slots.is_empty():
			item.spawn_contents_over_frames(gift.slots)
		busy = false
		return
	# Require a fresh pull after a failed draw, not a catalog scan every tick.
	sampling = true
	busy = false
	push_warning("Christmas Decorations: no compatible present could be built. Box remains sealed.")

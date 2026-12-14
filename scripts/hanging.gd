extends XRToolsPickable
## Use the same hand, beam, detach and reparent logic as RetroXR's poster.

const REACH := 0.35
## Every way to look for a surface: faces, edges and corners of a cube. Six axis
## rays miss slanted walls, door frames and room corners that a held cord is
## right beside.
const DIRECTIONS := [
	Vector3(-1, -1, -1), Vector3(-1, -1, 0), Vector3(-1, -1, 1),
	Vector3(-1, 0, -1), Vector3(-1, 0, 0), Vector3(-1, 0, 1),
	Vector3(-1, 1, -1), Vector3(-1, 1, 0), Vector3(-1, 1, 1),
	Vector3(0, -1, -1), Vector3(0, -1, 0), Vector3(0, -1, 1),
	Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0, 1, -1),
	Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, -1, -1),
	Vector3(1, -1, 0), Vector3(1, -1, 1), Vector3(1, 0, -1),
	Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(1, 1, -1),
	Vector3(1, 1, 0), Vector3(1, 1, 1)]
## World (1) for the room shell, pickable (3) for the objects standing in it.
const SURFACES := (1 << 0) | (1 << 2)
@export var poster_mount := false
var _previewing := false
var _was_held := false
var stick: Node
var restoring := false

func _ready() -> void:
	super()
	stick = SurfaceStick.attach(self, $SurfaceRay)
	stick.stuck_changed.connect(_on_stuck)
	if poster_mount:
		ray_grabbed.connect(_ray_pickup)
	picked_up.connect(_on_pickup)
	var state := str(get_meta(&"model_variant", "")).split("|")
	_load_settings(state)
	restoring = state.size() > 1 and state[1] == "wall"
	if restoring:
		_restore_wall.call_deferred()

func _restore_wall() -> void:
	if poster_mount:
		# The room has restored the saved pose by now, including beam rotation.
		var angle: float = stick.held_roll(global_basis.z.normalized())
		if is_finite(angle):
			stick.roll = angle
	stick.try_stick()
	restoring = false
	_save_settings()

func _on_stuck(_host: Node3D) -> void:
	_end_preview()
	if not restoring:
		_save_settings()

func _on_pickup(_body: Node3D) -> void:
	stick.aim_direction = Vector3.ZERO
	stick.peel(true)

func _physics_process(_delta: float) -> void:
	if poster_mount:
		if _was_held and not freeze and stick.enabled and stick.predict().is_empty():
			var contact := _poster_contact()
			if not contact.is_empty():
				var roll: float = stick.landing_roll(contact.normal)
				_recover_contact.call_deferred(contact,roll)
		_was_held = freeze and not stick.is_stuck()
		return
	# SurfaceStick checks the two faces on release. When both miss, give it
	# a nearby surface before its deferred release runs, even with a tilted grip.
	if _was_held and not freeze and stick.enabled and stick.predict().is_empty():
		var hit := _nearby_surface(global_position)
		if not hit.is_empty():
			stick.stick_to.call_deferred(hit.collider, hit.position, hit.normal)
	_was_held = freeze and not stick.is_stuck()

## The node a clip hangs off, chosen as SurfaceStick's poster does: the nearest
## pickable or spawned object, else the body that was hit.
func _host_of(collider: Node) -> Node3D:
	var node := collider
	while node != null:
		if node is XRToolsPickable or node.is_in_group("spawned"):
			return node as Node3D
		node = node.get_parent()
	return collider as Node3D

## Walls, ceilings and every object in the room count. Only a static surface that
## faces up (the floor, a counter) is refused: a clip is not laid on the ground.
func _usable(hit: Dictionary) -> bool:
	if hit.is_empty() or not hit.collider is CollisionObject3D:
		return false
	var host := _host_of(hit.collider)
	return host != self and (not hit.collider is StaticBody3D or hit.normal.y <= .55)

func _nearby_surface(at: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var best := {}
	var distance := REACH
	for dir: Vector3 in DIRECTIONS:
		var hit := _cast(space, at, at + dir.normalized() * REACH)
		if not _usable(hit):
			continue
		var d := at.distance_to(hit.position)
		if d <= distance:
			distance = d
			best = hit
	# A held point can pass a little into the wall. Cast from the player's
	# side so the clip lands on the visible face even inside a solid collider.
	var camera := get_viewport().get_camera_3d()
	if best.is_empty() and camera:
		var from := at + at.direction_to(camera.global_position) * .08
		var hit := _cast(space, from, at)
		if _usable(hit):
			best = hit
	if not best.is_empty():
		best["host"] = _host_of(best.collider)
	return best

func _cast(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, SURFACES)
	query.exclude = [get_rid()]
	return space.intersect_ray(query)

# A thick decoration may still be visible while its back plane is a few
# centimetres inside a wall. A ray starting inside a solid misses that face.
# Probe just the crossed section from the viewer's side, never across the room.
func _poster_contact() -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return {}
	var toward := global_position.direction_to(camera.global_position)
	var start := global_position + toward*.08
	var hit := _cast(get_world_3d().direct_space_state,start,global_position - toward*.002)
	if hit.is_empty() or absf(global_basis.z.dot(hit.normal)) < .25:
		return {}
	return hit

func _recover_contact(hit: Dictionary, angle: float) -> void:
	if not is_inside_tree() or freeze or stick.is_stuck() or not is_instance_valid(hit.collider):
		return
	stick.roll = angle
	stick.stick_to(hit.collider,hit.position,hit.normal)

func _ray_pickup(_obj: Node, by: Node3D) -> void:
	stick.peel(true)
	stick.aim_direction = -by.global_basis.z

func _end_preview() -> void:
	if _previewing:
		_previewing = false
		$Model.top_level = false
		$Model.transform = Transform3D.IDENTITY

# Follow Poster._update_preview. Only the visual follows the predicted
# landing, leaving the held body under the hand or pointer.
func _process(delta: float) -> void:
	_update_aim()
	if not poster_mount:
		return
	if not freeze or stick.is_stuck():
		_end_preview()
		return
	var hit: Dictionary = stick.predict()
	if hit.is_empty():
		hit = _poster_contact()
	if hit.is_empty():
		_end_preview()
		return
	var pose: Transform3D = stick.pose_for(hit)
	if not _previewing:
		_previewing = true
		$Model.top_level = true
		$Model.global_transform = global_transform
	var current: Transform3D = $Model.global_transform
	$Model.global_transform = current.interpolate_with(pose,clampf(delta*14.0,0,1))

func _update_aim() -> void:
	if not freeze or not get_viewport().use_xr:
		return
	for ctrl in XrControllers.all(get_tree()):
		var pickup := ctrl.get_node_or_null("FunctionPickup")
		if pickup and pickup.has_method("is_ray_grabbing_target") and pickup.is_ray_grabbing_target(self):
			stick.aim_direction = -ctrl.global_basis.z
			if stick.is_stuck():
				stick.peel(true)
			return

func _mount() -> String:
	return "wall" if stick.is_stuck() else "free"

func _load_settings(_state: PackedStringArray) -> void:
	pass

func _save_settings() -> void:
	pass

func _clip_marker(radius: float, preview: bool) -> MeshInstance3D:
	var bead := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = sphere.radius*2
	sphere.radial_segments = 8
	sphere.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("60ffbb") if preview else Color("eeb956")
	sphere.material = mat
	bead.mesh = sphere
	bead.add_to_group("outline_exclude")
	bead.top_level = true
	bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bead)
	return bead

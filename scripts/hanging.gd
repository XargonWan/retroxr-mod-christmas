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
var _was_held := false
var stick: Node
var restoring := false

func _ready() -> void:
	super()
	stick = SurfaceStick.attach(self, $SurfaceRay)
	stick.stuck_changed.connect(_on_stuck)
	picked_up.connect(_on_pickup)
	var state := str(get_meta(&"model_variant", "")).split("|")
	_load_settings(state)
	restoring = state.size() > 1 and state[1] == "wall"
	if restoring:
		_restore_wall.call_deferred()

func _restore_wall() -> void:
	stick.try_stick()
	restoring = false
	_save_settings()

func _on_stuck(_host: Node3D) -> void:
	if not restoring:
		_save_settings()

func _on_pickup(_body: Node3D) -> void:
	stick.aim_direction = Vector3.ZERO
	stick.peel(true)

func _physics_process(_delta: float) -> void:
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

func _process(_delta: float) -> void:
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

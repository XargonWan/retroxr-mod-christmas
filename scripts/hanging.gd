extends XRToolsPickable
## Use the same hand, beam, detach and reparent logic as RetroXR's poster.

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

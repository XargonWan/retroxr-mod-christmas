extends "res://mods/xargon.christmas/scripts/festive.gd"

# The clip sits at the top of the bow. Use the cord's proximity probe
# instead of competing with a second, automatic poster landing.
@export var hook := Vector3(0,.086,0)
var marker: MeshInstance3D

func _ready() -> void:
	super()
	stick.enabled = false
	ray_grabbed.connect(_ray_pickup)

func _physics_process(_delta: float) -> void:
	if stick.is_stuck():
		_was_held = false
		return
	if freeze:
		_was_held = true
		var hit := _nearby_surface(to_global(hook))
		if hit.is_empty():
			_clear_clip()
		else:
			if not is_instance_valid(marker):
				marker = _clip_marker(.021,true)
			marker.global_position = hit.position + hit.normal*.012
	elif _was_held:
		_was_held = false
		_clip.call_deferred()

func _clear_clip() -> void:
	if is_instance_valid(marker):
		marker.queue_free()
		marker = null

func _clip() -> void:
	_clear_clip()
	if not is_inside_tree() or stick.is_stuck() or (freeze and not restoring):
		return
	var hit := _nearby_surface(to_global(hook))
	if hit.is_empty():
		return
	# Keep the decoration hanging down even under a shelf or ceiling.
	var facing: Vector3 = hit.normal.slide(Vector3.UP)
	if facing.length_squared() < .001:
		facing = global_basis.z.slide(Vector3.UP)
	if facing.length_squared() < .001:
		facing = Vector3.BACK
	facing = facing.normalized()
	# The stocking hangs from its off-centre loop, even on a side wall.
	var offset := Basis.looking_at(-facing,Vector3.UP) * hook
	stick.stick_to(hit.collider,hit.position - offset,facing)

func _restore_wall() -> void:
	_clip()
	restoring = false
	_save_settings()

func _on_stuck(host: Node3D) -> void:
	super(host)
	_clear_clip()
	if host:
		marker = _clip_marker(.015,false)
		marker.top_level = false
		marker.position = hook

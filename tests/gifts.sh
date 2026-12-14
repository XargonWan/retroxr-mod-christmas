# Fixtures for the same ScenePersistence, library and registry interfaces as
# RetroXR. Only a fixed inventory of fake records lives in this temporary project.
cat > persistence.gd <<'GD'
class_name ScenePersistence
extends RefCounted
static var seen := []
static var oversize := false
static func scene_path_of(kind: String) -> String:
	return "res://test/" + kind
func deserialize_object(data: Dictionary) -> Node3D:
	if data.type == "xargon.christmas:lid":
		var lid = load("res://mods/xargon.christmas/scenes/lid.tscn").instantiate()
		lid.set_meta("model_variant",data.model_variant)
		return lid
	seen.append(data)
	var obj := RetroGameCase.new() if data.type == "game_case" else RigidBody3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = Vector3.ONE if oversize else (Vector3(.142,.125,.012) if data.type == "game_case" else Vector3(.10,.012,.09))
	mesh.position = Vector3(.12,.06,-.2)
	obj.add_child(mesh)
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = mesh.mesh.size
	collider.position = mesh.position
	obj.add_child(collider)
	# Measure the initial fit independently of how many physics ticks run before the next draw.
	obj.gravity_scale = 0.0
	return obj
GD
cat > registry.gd <<'GD'
class_name SystemModelRegistry
static func resolve(_id: String, platform: String) -> Dictionary: return {"id":platform}
static func is_available(_id: String) -> bool: return true
static func platform_of(id: String) -> String: return id
GD
cat > library.gd <<'GD'
class_name RomLibrary
static func scan_roms(platform: String, _ext: Array[String]) -> Array:
	if platform in ["psx","arcade"]:
		return [{"path":"test/"+platform,"label":"Game"}]
	return []
static func scan_books() -> Array: return [{"path":"test.pdf","label":"Book"}]
static func scan_music() -> Array: return [{"path":"test.flac","label":"Album"}]
static func scan_dvds() -> Array: return []
static func scan_videos() -> Array: return []
GD
cat > form.gd <<'GD'
class_name SpawnForm
static func is_disc(platform: String, _path: String) -> bool: return platform=="psx"
GD

cat > case_model.gd <<'GD'
class_name RetroGameCase
extends RigidBody3D
var slots := PackedStringArray()
static func box_size(_platform, _path) -> Vector2i: return Vector2i.ZERO
func spawn_contents_over_frames(discs: PackedStringArray) -> void:
	slots = discs
GD
cat > case_catalog.gd <<'GD'
class_name GameCase
static func discs_of(path) -> PackedStringArray: return PackedStringArray([path])
static func disc_total_of(_platform,_path) -> int: return 1
static func disc_slots(path,_total) -> PackedStringArray: return PackedStringArray([path])
static func market_of(_platform,_path) -> String: return ""
static func release_of(_platform,_path) -> String: return ""
static func pick(_platform,_market,_total,_size,_release) -> Dictionary:
	return {"family":"jewel","variant":"single","color":"black"}
GD

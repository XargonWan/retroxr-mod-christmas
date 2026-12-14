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
	var obj := RigidBody3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = Vector3.ONE if oversize else Vector3(.10,.012,.09)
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

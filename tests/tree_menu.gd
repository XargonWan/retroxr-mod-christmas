extends SceneTree
## Run in RetroXR with the real highlight and floating options panel.
func _init() -> void:
	run.call_deferred()

func run() -> void:
	var tree = load("res://mods/xargon.christmas/scenes/tree.tscn").instantiate()
	tree.freeze = true
	root.add_child(tree)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.6, 3)
	root.add_child(camera)
	await process_frame
	load("res://Scripts/UI/panels/object_options_panel.gd").toggle_for(tree, camera)
	var panel: Node3D = tree.get_node("ObjectOptionsPanel")
	await process_frame
	for style in [1, 2, 0]:
		tree.options_choose(4, style)
		tree.highlight_updated.emit(tree, false)
		tree.highlight_updated.emit(tree, true)
		for mesh in panel.find_children("*", "MeshInstance3D", true, false):
			assert(tree.get_node("PickableHighlight").overlay_of(mesh) == null)
		for frame in 15:
			await process_frame
		print("Menu height ", panel.global_position.y)
		assert(panel.visible and panel.global_position.y < 3.0)
	print("PASS tree menu")
	quit()

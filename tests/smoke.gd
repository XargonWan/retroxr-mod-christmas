extends SceneTree

const Entry := preload("res://mods/xargon.christmas/mod_main.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var api := ModApi.new()
	Entry.new().register(api)
	assert(api.rows.size() == 10)
	var triangles := 0
	for id: String in api.rows:
		assert(api.rows[id][1].get("tab") == "furniture", id)
		var obj = load(api.rows[id][0]).instantiate()
		root.add_child(obj)
		assert(obj is XRToolsPickable and obj.has_node("PointerArea/Body"))
		for child in obj.get_children():
			if child is MeshInstance3D:
				assert(child.mesh.get_surface_count() == 1)
				triangles += child.mesh.get_faces().size() / 3
			elif child is MultiMeshInstance3D:
				triangles += child.multimesh.instance_count * child.multimesh.mesh.get_faces().size() / 3
		var short := id.get_slice(":", 1)
		if short in Entry.GIFTS:
			assert(obj.display_name() == Entry.GIFTS[short] and obj.display_name().contains("Present Box"))
		if short == "rug":
			assert(obj.display_name() == Entry.FLOOR[short])
		if id.ends_with(":string") or id.ends_with(":garland"):
			assert(obj.has_method("toggle_options_ui"))
		if id.ends_with(":wreath"):
			for k in 3:
				obj.options_choose(0, k)
				assert(obj.options_choices()[0].selected == k)
				assert(obj.get_node("Model").mesh.get_faces().size() / 3 < 3500)
		if id.ends_with(":string") or id.ends_with(":garland"):
			assert(obj.foliage == id.ends_with(":garland"))
			for k in 8:
				obj.options_choose(2 + floori(k / 3.0), k % 3)
				assert(obj.lamps.get_shader_parameter("pattern") == k)
			obj.action_pressed.emit(obj)
			assert(obj.lamps.get_shader_parameter("pattern") == -1)
		obj.free()
	assert(triangles <= 26500)
	var scene := load(Entry.SCENE % "tree") as PackedScene
	var tree = scene.instantiate()
	var other = scene.instantiate()
	root.add_child(tree)
	root.add_child(other)
	assert(tree.style == 0 and tree.STYLES == ["classic", "nordic", "alpine"])
	assert(tree.get_node("Model").mesh.resource_path.ends_with("/classic.tres"))
	assert(tree.options_choices()[4].items == ["Classic", "Nordic", "Alpine"])
	tree.options_choose(4, 3)
	assert(tree.style == 0)
	tree.options_choose(1, 1)
	tree.options_choose(0, 0)
	tree.options_choose(4, 2)
	assert(tree.style == 2 and tree.program == 1 and not tree.powered)
	assert(other.style == 0 and other.program == 7 and other.powered)
	for style in 3:
		tree.options_choose(4, style)
		assert(tree.options_choices()[4].selected == style)
		var total := 0
		for node in ["Model", "Lights"]:
			var mesh: Mesh = tree.get_node(node).mesh
			assert(mesh.get_surface_count() == 1)
			total += mesh.get_faces().size() / 3
		assert(total <= [12000, 6000, 14000][style])
		print(tree.STYLES[style], " triangles: ", total)
		for i in 8:
			tree.options_choose(1 + floori(i / 3.0), i % 3)
			assert(tree.program == i)
			assert(tree.get_node("Lights").material_override.get_shader_parameter("pattern") == i)
			tree.action_pressed.emit(tree)
			assert(not tree.powered)
			assert(tree.get_node("Lights").material_override.get_shader_parameter("pattern") == -1)
			assert(other.get_node("Lights").material_override.get_shader_parameter("pattern") == 7)
			var restored = scene.instantiate()
			restored.set_meta("model_variant", tree.get_meta("model_variant"))
			root.add_child(restored)
			assert(not restored.powered and restored.program == i and restored.style == style)
			restored.remote_activate("power")
			assert(restored.powered and restored.program == i and restored.style == style)
			restored.free()
	print("PASS: 10 props, %d triangles by default, 3 styles, all 8 programs, independent power and restore" % triangles)
	quit()

extends SceneTree

func _init() -> void:
	render.call_deferred()

func prop(id: String, pos: Vector3, yaw := 0.0) -> Node3D:
	var obj = load("res://mods/xargon.christmas/scenes/%s.tscn" % id).instantiate()
	obj.freeze = true
	obj.position = pos
	obj.rotation.y = yaw
	root.add_child(obj)
	return obj

func render() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(.62, 2.45, 4)
	camera.look_at(Vector3(0, .86, 0))
	camera.fov = 36
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("14263c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d3dcff")
	env.ambient_light_energy = .56
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = .78
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(500, 500)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("101c30")
	plane.material = mat
	floor_mesh.mesh = plane
	root.add_child(floor_mesh)
	prop("rug", Vector3(0, .009, 0))
	var tree = prop("tree", Vector3(0, .019, 0))
	prop("blue", Vector3(.42, .09, .38), -.17)
	prop("mint", Vector3(-.56, .16, .27), .55)
	prop("ruby", Vector3(-.25, .125, .47), -.27)
	prop("honey", Vector3(.06, .08, .58), .2)
	if OS.get_cmdline_user_args().has("clips"):
		env.ambient_light_energy = .31
		sun.light_energy = .32
		sun.shadow_enabled = false
		await clips(tree)
		quit()
		return
	var previews := OS.get_cmdline_user_args().has("firs")
	var comparison := Image.create_empty(1500, 720, false, Image.FORMAT_RGB8)
	for state in (["classic", "nordic", "alpine"] if previews else ["on", "off", "chase"]):
		if previews:
			tree.options_choose(4, ["classic", "nordic", "alpine"].find(state))
		if state == "off":
			tree.set_lit(false)
		elif state == "chase":
			tree.options_choose(2, 1)
		for frame in 4:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/christmas-%s.png" % state)
		if previews:
			var shot := root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			comparison.blit_rect(shot, Rect2i(390, 0, 500, 720), Vector2i(tree.style*500, 0))
	if previews:
		comparison.save_png("/tmp/comparison.png")
	quit()

# Use the production vertex program with a frame clock independent of GPU speed.
func clips(tree: Node3D) -> void:
	var material: ShaderMaterial = tree.get_node("Lights").material_override
	var shader := Shader.new()
	shader.code = material.shader.code.replace("uniform int pattern", "uniform float clock; uniform int pattern").replace("TIME", "clock")
	material.shader = shader
	var path := "/tmp/xr-frames/"
	DirAccess.make_dir_recursive_absolute(path)
	for mode in [1, 2, 3, 4, 5, 6, 7, 0]:
		tree.options_choose(1 + floori(mode / 3.0), mode % 3)
		var frames := 240 if mode == 0 else (1 if mode == 7 else 120)
		for frame in frames:
			material.set_shader_parameter("clock", frame / 20.0 + (6.0 if mode == 0 else 0.0))
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var err := img.save_png(path + "%d-%03d.png" % [mode, frame])
			assert(err == OK)
		print("Captured ", mode)

extends SceneTree

func _init() -> void:
	render.call_deferred()

func render() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = .83
	camera.position.z = 2.0
	root.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("152334")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .66
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -30, 0)
	sun.light_energy = .94
	root.add_child(sun)
	for i in 3:
		var obj = load("res://mods/xargon.christmas/scenes/wreath.tscn").instantiate()
		obj.freeze = true
		obj.position = Vector3((i-1)*.70, .056, 0)
		root.add_child(obj)
		obj.options_choose(0, i)
		var label := Label3D.new()
		label.text = ["A    HOLLY", "B    FROST", "C    BRASS"][i]
		label.font_size = 48
		label.pixel_size = .00086
		label.outline_size = 0
		label.modulate = Color("ffdfa0")
		label.position = Vector3(obj.position.x, -.32, 0)
		root.add_child(label)
	for frame in 5:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/wreaths.png")
	quit()

extends SceneTree
## Integration probe with RetroXR CordGrab, SurfaceStick and the native extension.
const SCENE := "res://mods/xargon.christmas/scenes/%s.tscn"
var grab: Node
var wall := StaticBody3D.new()

func _init() -> void:
	run.call_deferred()

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func mount(id: String, position: Vector3, yaw := 0.0) -> Node3D:
	var obj = load(SCENE % id).instantiate()
	obj.position = position
	obj.rotation.y = yaw
	obj.freeze = true
	current_scene.add_child(obj)
	await ticks(3)
	if id in ["merry","holidays","wreath","comet"]:
		assert(obj.stick is SurfaceStick and obj._previewing and obj.get_node("Model").top_level)
	if id in ["bells","mistletoe","stocking"]:
		assert(obj.marker.top_level and obj.marker.global_position.z < .03)
	obj.freeze = false
	await ticks(4)
	assert(obj.stick.is_stuck())
	if id in ["merry","holidays","wreath","comet"]:
		assert(not obj._previewing and not obj.get_node("Model").top_level)
	if id in ["bells","mistletoe","stocking"]:
		assert(not obj.marker.top_level and obj.marker.position == obj.hook)
	return obj

func place(obj: Node3D, index: int, point: Vector3) -> void:
	assert(grab.take(7, obj.rope, index, point))
	await ticks(7)
	assert(obj.hands.has(index))
	grab.release(7)
	await ticks(4)

func run() -> void:
	var room := Node3D.new()
	root.add_child(room)
	current_scene = room
	var box := BoxShape3D.new()
	box.size = Vector3(8,8,.1)
	var shape := CollisionShape3D.new()
	shape.shape = box
	wall.add_child(shape)
	wall.position.z = -.05
	room.add_child(wall)
	grab = load("res://Scripts/Interaction/cord_grab.gd").new()
	room.add_child(grab)
	var view := Camera3D.new()
	view.position = Vector3(0, 1, 3)
	room.add_child(view)
	var wreath = await mount("wreath",Vector3(0,1.4,.15))
	for k in 3:
		wreath.options_choose(0,k)
		assert(wreath.get_node("Model").mesh.resource_path.ends_with(wreath.STYLES[k]+".tres"))
	assert(wreath.get_meta("model_variant") == "brass|wall")
	wreath.free()
	for id in ["bells","mistletoe","stocking","merry","holidays","comet"]:
		var decor = await mount(id,Vector3(0,1.4,.15))
		assert(decor.get_meta("model_variant").ends_with("|wall"))
		decor.free()
	# A side-on grip misses both faces. A poster must fall, but the bell
	# hook must still find the wall with the same probe as a strand clip.
	var sideways = load(SCENE % "merry").instantiate()
	sideways.position = Vector3(0,1.4,.15)
	sideways.rotation.y = PI/2
	sideways.freeze = true
	room.add_child(sideways)
	await ticks(3)
	sideways.freeze = false
	await ticks(4)
	assert(not sideways.stick.is_stuck())
	sideways.free()
	for id in ["bells","mistletoe","stocking"]:
		var clipped = await mount(id,Vector3(0,1.4,.15),PI/2)
		clipped.picked_up.emit(clipped)
		assert(not clipped.stick.is_stuck() and clipped.marker == null)
		clipped.free()
	for id in ["wreath","merry","holidays","comet"]:
		var poster = await mount(id,Vector3(0,1.4,-.018))
		assert(poster.get_parent() == wall and absf(poster.global_position.z-.002) < .001)
		poster.picked_up.emit(poster)
		assert(not poster.stick.is_stuck() and poster.get_parent() == room)
		poster.free()
	var ids := ["tinsel", "string", "garland"]
	if OS.get_cmdline_user_args().has("preview"):
		ids = ["garland"] if OS.get_cmdline_user_args().has("garland") else ["tinsel", "string"]
	for id in ids:
		var y := 1.65 if id == "tinsel" else .85
		var obj = await mount(id,Vector3(-1.25,y,.15), PI/2 if id == "garland" else 0.0)
		assert(obj.rope.get_points().size() == 61)
		await place(obj,30,Vector3(0,y,-.03 if id == "garland" else .10))
		assert(obj.pins.has(30))
		await place(obj,60,Vector3(1.25,y,.10))
		assert(obj.pins.size() == 2)
		await ticks(75)
		assert(obj.rope.point_position(15).y < y-.10)
		assert(obj.rope.point_position(45).y < y-.10)
		if id == "garland":
			assert(obj.leaves.instance_count == 60 and obj.ornaments.instance_count == 30)
			assert(obj.leaves.mesh.get_faces().size() <= 240)
		if id != "tinsel":
			for p in 8:
				obj.options_choose(2+floori(p/3.0),p%3)
				assert(obj.lamps.get_shader_parameter("pattern") == p)
			obj.action_pressed.emit(obj)
			assert(obj.lamps.get_shader_parameter("pattern") == -1)
			obj.action_pressed.emit(obj)
		if not OS.get_cmdline_user_args().has("preview"):
			var saved = obj.get_meta("model_variant")
			var points = obj.rope.get_points()
			var old_pose = obj.global_transform
			obj.free()
			obj = load(SCENE % id).instantiate()
			obj.set_meta("model_variant", saved)
			obj.transform = old_pose
			room.add_child(obj)
			assert(obj.rope.restore_points(points))
			await ticks(8)
			assert(obj.pins.size() == 2 and obj.stick.is_stuck())
			var hit = obj.rope.closest_point(obj.pins[30])
			assert(absi(hit.index-30) == 1)
			await place(obj,hit.index,Vector3(.1,y,.65))
			assert(obj.pins.size() == 1 and obj.pins.has(60))
			obj.options_choose(0,0)
			assert(obj.pins.is_empty() and not obj.stick.is_stuck())
			obj.free()
	if not OS.get_cmdline_user_args().has("preview"):
		# A clip on an object rides it.
		var crate := RigidBody3D.new()
		crate.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		crate.freeze = true
		crate.collision_layer = 4
		var crate_shape := CollisionShape3D.new()
		crate_shape.shape = BoxShape3D.new()
		crate_shape.shape.size = Vector3(.3, .3, .3)
		crate.add_child(crate_shape)
		crate.position = Vector3(-.6, .85, .7)
		room.add_child(crate)
		var lead = await mount("string", Vector3(-1.25, .85, .15))
		await place(lead, 40, Vector3(-.6, .85, .9))
		assert(lead.pins.has(40) and lead.hosts.has(40) and lead.hosts[40].node == crate)
		var before: Vector3 = lead.pins[40]
		crate.position.x += .4
		await ticks(3)
		assert(is_equal_approx(lead.pins[40].x, before.x + .4))
		lead.options_choose(0, 0)
		assert(lead.hosts.is_empty())
		lead.free()
		crate.free()
	if OS.get_cmdline_user_args().has("preview"):
		view.free()
		await preview()
	print("PASS hanging decorations")
	quit()

func preview() -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var single := OS.get_cmdline_user_args().has("garland")
	camera.size = .93 if single else 1.63
	camera.position = Vector3(0,.66 if single else 1.10,3)
	root.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("192941")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .70
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35,-25,0)
	sun.light_energy = .87
	root.add_child(sun)
	root.msaa_3d = Viewport.MSAA_4X
	for frame in 6:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/garland.png" if single else "/tmp/strands.png")

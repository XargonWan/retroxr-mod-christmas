extends SceneTree

const Entry := preload("res://mods/xargon.christmas/mod_main.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var api := ModApi.new()
	Entry.new().register(api)
	assert(api.rows.size() == 22)
	var triangles := 0
	for id: String in api.rows:
		if id.ends_with(":lid"):
			assert(api.rows[id][1].is_empty())
			continue
		var short := id.get_slice(":", 1)
		var object_tab := short in ["ruby","mint","blue","honey","plum","santa"]
		assert(api.rows[id][1].get("tab") == ("objects" if object_tab else "furniture"), id)
		var obj = load(api.rows[id][0]).instantiate()
		root.add_child(obj)
		assert(obj is XRToolsPickable and obj.has_node("PointerArea/Body"))
		for child in obj.get_children():
			if child is MeshInstance3D:
				assert(child.mesh.get_surface_count() == 1)
				triangles += child.mesh.get_faces().size() / 3
			elif child is MultiMeshInstance3D:
				triangles += child.multimesh.instance_count * child.multimesh.mesh.get_faces().size() / 3
		var budgets := {"santa":1900, "bells":2250, "stocking":1150, "fireplace":900}
		if short in budgets:
			var model: Mesh = obj.get_node("Model").mesh
			assert(model.get_faces().size() <= 3 * budgets[short])
			var tex: Texture2D = model.surface_get_material(0).albedo_texture
			assert(tex != null and tex.get_width() <= 1024 and tex.get_height() <= 512)
		if short == "desktop":
			for style in 3:
				obj.options_choose(4,style)
				assert(obj.style == style and obj.get_node("Model").scale.y < .2)
				assert(obj.get_node("Lights").scale == obj.get_node("Model").scale)
		if short == "santa":
			for index in 6:
				obj.options_choose(floori(index/3.0),index%3)
				assert(is_equal_approx(obj.get_node("Body").shape.size.y,obj.HEIGHTS[index]))
				assert(obj.get_node("Body").shape == obj.get_node("PointerArea/Body").shape)
			var doll = load(api.rows[id][0]).instantiate()
			doll.set_meta("model_variant",obj.get_meta("model_variant"))
			root.add_child(doll)
			assert(doll.selected == 5)
			doll.free()
		if short in ["stocking","flower"]:
			var first: Mesh = obj.get_node("Model").mesh
			obj.options_choose(0,1)
			assert(first != obj.get_node("Model").mesh)
		if short in ["fireplace","comet"]:
			assert(obj.options_choices()[0].selected == 1)
			obj.action_pressed.emit(obj)
			assert(obj.options_choices()[0].selected == 0)
			var restored = load(api.rows[id][0]).instantiate()
			restored.set_meta("model_variant",obj.get_meta("model_variant"))
			root.add_child(restored)
			assert(restored.options_choices()[0].selected == 0)
			restored.free()
		if short == "fireplace":
			assert(obj is Table and obj.grab_hold_seconds() > 0 and obj.spawns_on_floor())
			assert(obj.ray_floor_preview_default and obj.mass >= 50)
			var top = obj.get_node("CollisionShape3D")
			assert(is_equal_approx(top.position.y + top.shape.size.y*.5,.946))
		if short in ["merry","holidays","wreath","comet"]:
			assert(obj.poster_mount and obj.get_node("SurfaceRay").target_position == Vector3(0,0,-.12))
		if short == "comet":
			var bulbs: MultiMesh = obj.get_node("Model/CometLights").multimesh
			assert(bulbs.instance_count == 34)
			triangles += bulbs.instance_count * bulbs.mesh.get_faces().size() / 3
		if short in ["stocking","mistletoe","bells"]:
			assert(not obj.stick.enabled and obj.hook.y > 0)
		if short in Entry.GIFTS:
			check_bottom(obj)
			var lid = load(Entry.SCENE % "lid").instantiate()
			lid.set_meta("model_variant",short)
			root.add_child(lid)
			assert(api.rows[id][1].label == Entry.GIFTS[short])
			assert(lid.get("display_name") == Entry.GIFTS[short] + " Lid")
			assert(str(lid.name) == lid.display_name)
			lid.free()
			assert(obj.get("display_name") == Entry.GIFTS[short] and obj.get("display_name").begins_with("Christmas Box ("))
		if short == "rug":
			assert(obj.get("display_name") == Entry.FLOOR[short])
		if id.ends_with(":string") or id.ends_with(":garland"):
			assert(obj.has_method("toggle_options_ui"))
		if short in ["tinsel","string","garland"]:
			assert(obj.get_node("Button").visible)
			assert(obj.get_node("Model").mesh is BoxMesh)
			var tile = load(api.rows[id][0]).instantiate()
			tile.set_meta("_menu_picture",true)
			tile.freeze = true
			root.add_child(tile)
			assert(tile.rope == null and not tile.get_node("Button").visible)
			var section := tile.get_node("Model") as MeshInstance3D
			assert(section.visible and not section.top_level)
			assert(section.get_aabb().size.x > .4)
			assert(section.mesh.get_surface_count() == {"tinsel":1,"string":2,"garland":3}[short])
			if tile.leds:
				var last := section.mesh.get_surface_count()-1
				var uv: PackedVector2Array = section.mesh.surface_get_arrays(last)[Mesh.ARRAY_TEX_UV]
				assert(uv[0].x == 0 and uv[-1].x == 6)
			tile.free()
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
	assert(triangles <= 49000)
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
	await presents()
	print("PASS: 21 props, %d triangles by default, 3 styles, all 8 programs, independent power and restore" % triangles)
	quit()

func check_bottom(box) -> void:
	var rug = load(Entry.SCENE % "rug").instantiate()
	var rug_top: float = rug.get_node("Model").mesh.get_aabb().end.y + rug.get_node("Body").shape.height*.5
	rug.free()
	var bottom: float = -box.size.y*.5
	var inside: float = bottom + box.BOTTOM
	assert(inside > bottom + rug_top + .003)
	var corners := {}
	for v in box.get_node("Model").mesh.get_faces():
		if is_equal_approx(v.y,inside) and is_equal_approx(absf(v.x),box.size.x*.5) and is_equal_approx(absf(v.z),box.size.z*.5):
			corners[Vector2(v.x,v.z)] = true
	assert(corners.size() == 4)
	box._hollow()
	for body in [box,box.get_node("PointerArea")]:
		var found := false
		for panel in body.get_children():
			if panel is CollisionShape3D and not panel.disabled and is_equal_approx(panel.shape.size.y,box.BOTTOM):
				assert(is_equal_approx(panel.position.y + panel.shape.size.y*.5,inside))
				found = true
		assert(found)

func presents() -> void:
	var room := Node3D.new()
	root.add_child(room)
	current_scene = room
	var scene := load(Entry.SCENE % "honey") as PackedScene
	var box = scene.instantiate()
	box.freeze = true
	room.add_child(box)
	box._reserve()
	var key: String = box.wrapped_key()
	assert(key == "test/psx".sha256_text())
	var other = scene.instantiate()
	room.add_child(other)
	other._reserve()
	assert(other.wrapped_key() != key)
	other.free()
	var gifts = box.Gifts
	# A copied save can already carry another box's exact reservation.
	var clone = scene.instantiate()
	clone.set_meta("model_variant",box.get_meta("model_variant"))
	room.add_child(clone)
	box.remove_from_group("spawned")
	clone._reserve()
	assert(clone.wrapped_key() != key and clone.wrapped_key() != "")
	box.add_to_group("spawned")
	clone.free()
	var batch := [box]
	var taken := {key:true}
	for i in 3:
		var extra = scene.instantiate()
		room.add_child(extra)
		extra._reserve()
		assert(not taken.has(extra.wrapped_key()))
		taken[extra.wrapped_key()] = true
		batch.append(extra)
	for extra in batch.slice(1):
		extra.free()
	assert(gifts._disc_key("p/Star (Disc 1).cue") == gifts._disc_key("p/Star (Disc 2).cue"))
	assert(gifts._disc_key("p/Star 1.cue") != gifts._disc_key("p/Star 2.cue"))
	var disc_one := "p/Star (Disc 1).cue"
	var disc_two := "p/Star (Disc 2).cue"
	gifts._index_disc(disc_one)
	gifts._index_disc(disc_two)
	var multi = scene.instantiate()
	multi.set_meta("model_variant","gift/"+disc_one.sha256_text()+"/disc")
	room.add_child(multi)
	assert(gifts.occupied(box).has(gifts._identity(disc_two.sha256_text())))
	multi.free()
	assert(not gifts.occupied(box).has(gifts._identity(disc_two.sha256_text())))
	var tunes = box.Sparkle
	var previous: AudioStreamWAV
	for cycle in 3:
		var played := {}
		for i in 5:
			var tune: AudioStreamWAV = tunes.next_tune()
			assert(tune != previous and not played.has(tune))
			assert(tune.mix_rate == 44100 and not tune.stereo)
			assert(tune.get_length() > 1 and tune.get_length() < 3.1)
			played[tune] = true
			previous = tune
	var album := "test.flac".sha256_text()
	assert(gifts.choices("ruby",box._space(),{},album,"audio_cassette")[0].data.type == "audio_cassette")
	var used := {}
	for row in gifts.catalog():
		used[row.key] = true
		assert(not row.data.type.contains("cable"))
		assert(not str(row.data).contains("cabinet"))
		if row.data.type == "tv":
			assert(row.data.scale_factor <= .52)
	assert(gifts.choices("honey",box._space(),used,"")[0].key == key)
	var large = load(Entry.SCENE % "plum").instantiate()
	room.add_child(large)
	var tower := Vector3(.192,.42,.46)
	var turn: Basis = gifts.orientation(tower,large._space())
	assert(is_equal_approx((Transform3D(turn,Vector3.ZERO) * AABB(Vector3.ZERO,tower)).size.y,.192))
	assert(gifts.orientation(tower,box._space()) == null)
	assert(gifts.orientation(Vector3(.2,.3,.035),Vector3(.352,.105,.242)) != null)
	large.free()
	var saved: String = box.get_meta("model_variant")
	box.free()
	box = scene.instantiate()
	box.set_meta("model_variant",saved)
	box.position = Vector3(10,1,0) # Keep the throw clear of other spawn fixtures.
	room.add_child(box)
	await process_frame
	var lid = box.cover
	assert(lid is XRToolsPickable and not lid.is_in_group("spawned"))
	assert(lid.display_name == "Christmas Box (Small Orange) Lid")
	assert(not box.has_method("options_choices"))
	assert(gifts.package({"type":"dvd_disc","dvd_path":"film.iso"}).data.media_kind == "dvd")
	assert(gifts.package({"type":"audio_disc","album_path":"song.flac"}).data.media_kind == "cd")
	box.linear_velocity = Vector3(2,1,-1)
	box.action_pressed.emit(box)
	await physics_frame
	assert(not box.opened and box.wrapped_key() == key)
	box.freeze = true
	box.linear_velocity = Vector3.ZERO
	var hand := Node3D.new()
	root.add_child(hand)
	lid.grabbed.emit(lid,hand)
	hand.position.y += .02
	box._physics_process(.01)
	lid.dropped.emit(lid)
	assert(not box.opened and lid.global_transform.is_equal_approx(box._seat()))
	ScenePersistence.oversize = true
	lid.grabbed.emit(lid,hand)
	hand.global_position += box.global_basis.y*.06
	box._physics_process(.01)
	await process_frame
	assert(not box.opened and lid.visible)
	lid.dropped.emit(lid)
	ScenePersistence.oversize = false
	ScenePersistence.seen.clear()
	lid.ray_grabbed.emit(lid,hand)
	lid.position.y += .1
	box._physics_process(.01)
	assert(not box.busy)
	lid.position.y += .18
	box._physics_process(.01)
	await process_frame
	assert(box.opened and box.get_node("Body").disabled)
	assert(lid == box.cover and lid.is_in_group("spawned"))
	var first_players := box.find_children("*","AudioStreamPlayer3D",true,false)
	assert(first_players.size() == 1)
	var first_chime = first_players[0]
	assert(ScenePersistence.seen.size() == 1 and ScenePersistence.seen[0].type == "game_case")
	assert(room.get_child_count() == 3)
	var prize := room.get_child(2) as RetroGameCase
	assert(not box.is_in_group(gifts.WRAPPED))
	assert(gifts.occupied(box).has(key))
	assert(prize.slots == PackedStringArray(["test/psx"]))
	assert(prize.global_basis.z.dot(box.global_basis.y) > .99)
	var inside: AABB = box.global_transform.affine_inverse()*prize.global_transform*box.bounds(prize,Transform3D.IDENTITY,prize)
	assert(AABB(-box.size*.5,box.size).encloses(inside))
	assert(inside.position.y >= -box.size.y*.5 + box.BOTTOM)
	assert(lid.get_meta("model_variant") == "honey")
	var empty = scene.instantiate()
	empty.set_meta("model_variant",box.get_meta("model_variant"))
	room.add_child(empty)
	empty.action_pressed.emit(empty)
	await process_frame
	assert(empty.opened and empty.wrapped_key().is_empty() and ScenePersistence.seen.size() == 1)
	# Cast against the actual RetroXR pointer layer. A side hit must still
	# pick up the box for carrying without disturbing its lid.
	var red = load(Entry.SCENE % "ruby").instantiate()
	red.freeze = true
	red.position.x = 5
	room.add_child(red)
	await process_frame
	await physics_frame
	var space := room.get_world_3d().direct_space_state
	var top := PhysicsRayQueryParameters3D.create(Vector3(5,1,0),red.position,1048576)
	var side := PhysicsRayQueryParameters3D.create(Vector3(5,0,1),red.position,1048576)
	assert(space.intersect_ray(top).collider == red.cover.get_node("PointerArea"))
	assert(space.intersect_ray(side).collider == red.get_node("PointerArea"))
	assert(red.get("display_name") == "Christmas Box (Medium Red)")
	var free_lid = red.cover
	free_lid.grabbed.emit(free_lid,hand)
	hand.global_position.y += .05
	await physics_frame
	await process_frame
	assert(red.opened and not free_lid.restore_freeze)
	free_lid.freeze = false
	free_lid.dropped.emit(free_lid)
	assert(not free_lid.freeze)
	var chime = red.find_children("*","AudioStreamPlayer3D",true,false)[0]
	# Either opening melody can finish first. Wait for both players to free
	# themselves before tearing down the room and audio driver.
	while is_instance_valid(first_chime) or is_instance_valid(chime):
		await process_frame
	red.free()
	assert(not free_lid.is_queued_for_deletion())
	hand.free()
	room.free()
	print("PASS gift reservations, fallback, fit, explicit removal, legacy boxes and persistence")

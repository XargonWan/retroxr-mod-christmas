extends SceneTree

func _init() -> void:
	var ids := ["rug", "ruby", "mint", "blue", "honey", "plum", "bells", "mistletoe", "sign", "comet", "flower", "santa", "fireplace", "stocking", "stocking_green", "edelweiss"]
	for gift in ["ruby", "mint", "blue", "honey", "plum"]:
		ids.append(gift + "_lid")
	var firs := OS.get_cmdline_user_args().has("firs")
	var hanging := OS.get_cmdline_user_args().has("hanging")
	if hanging:
		ids = ["holly", "frost", "brass", "foil", "bulb_lights", "sprig"]
	if firs:
		ids = ["classic", "classic_lights", "nordic", "nordic_lights", "alpine", "alpine_lights"]
	for id: String in ids:
		var triangles: Array = JSON.parse_string(FileAccess.get_file_as_string("build/%s.json" % id))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for tri: Array in triangles:
			var vertices: Array[Vector3] = []
			for i in [2, 3, 4]:
				var p: Array = tri[i]
				vertices.append(Vector3(p[0], p[2], -p[1]))
			var normal := (vertices[1]-vertices[0]).cross(vertices[2]-vertices[0]).normalized()
			# Godot uses clockwise faces. UV.x stores a constant bulb number per triangle.
			for i in [0, 2, 1]:
				st.set_normal(normal)
				st.set_color(Color(tri[0]))
				if id.ends_with("lights"):
					st.set_uv(Vector2(tri[1], 0))
				st.add_vertex(vertices[i])
		st.index()
		var mesh := st.commit()
		if not id.ends_with("lights"):
			var mat := StandardMaterial3D.new()
			if firs or hanging:
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mesh.surface_set_material(0, mat)
		if ResourceSaver.save(mesh, "models/" + id + ".tres") != OK:
			quit(1)
			return
	quit()

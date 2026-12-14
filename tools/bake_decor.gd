extends SceneTree

const BASE := "build/sketchfab/"

func albedo(id: String) -> PortableCompressedTexture2D:
	var im: Image
	if id == "fireplace":
		im = Image.create(1024,512,false,Image.FORMAT_RGB8)
		for i in 2:
			var part := Image.load_from_file(BASE+"fireplace%d.jpg" % i)
			part.convert(Image.FORMAT_RGB8)
			im.blit_rect(part,Rect2i(0,0,512,512),Vector2i(i*512,0))
		im.fill_rect(Rect2i(0,504,8,8),Color("413a36"))
	else:
		im = Image.load_from_file(BASE+("stocking0.jpg" if id.begins_with("stocking") else id+"0.png"))
		im.convert(Image.FORMAT_RGB8)
		if im.get_width() > 512:
			im.resize(512,512,Image.INTERPOLATE_LANCZOS)
		if id == "stocking_green":
			for x in im.get_width():
				for y in im.get_height():
					var c := im.get_pixel(x,y)
					if c.r > maxf(c.g,c.b)*1.4:
						im.set_pixel(x,y,Color(c.g,c.r*.76,c.r*.48))
	im.generate_mipmaps()
	var tex := PortableCompressedTexture2D.new()
	tex.keep_compressed_buffer = true
	tex.create_from_image(im,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY,false,.92)
	return tex

func _init():
	for id in ["santa","stocking","stocking_green","bells","fireplace"]:
		var triangles = JSON.parse_string(FileAccess.get_file_as_string(BASE+id.trim_suffix("_green")+".json"))
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = albedo(id)
		mat.roughness = .75
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		surface.set_material(mat)
		for tri in triangles:
			for i in [0,2,1]:
				var v = tri[i]
				surface.set_normal(Vector3(v[3],v[4],v[5]))
				surface.set_uv(Vector2(v[6],v[7]))
				surface.add_vertex(Vector3(v[0],v[1],v[2]))
		surface.index()
		var mesh := surface.commit()
		print(id," ",mesh.get_aabb())
		if ResourceSaver.save(mesh,"models/"+id+".tres") != OK:
			quit(1)
			return
	quit()

extends RefCounted
## Only build records from the local catalog. A saved box holds an opaque key,
## never an arbitrary scene path, spawn token or serialised object from a save.
const MACHINES := {
	"pokemon_mini": [.058,.023,.074], "game_boy_advance_sp_primitive": [.084,.04,.09],
	"game_boy_primitive": [.09,.035,.15], "game_boy_color_primitive": [.08,.033,.14],
	"game_boy_advance": [.15,.04,.09], "psp_primitive": [.18,.04,.09],
	"nes": [.26,.10,.21], "famicom": [.22,.06,.15], "playstation": [.28,.08,.19],
	"dreamcast": [.21,.09,.21], "nintendo_64": [.26,.085,.19], "genesis": [.23,.08,.22],
	"wii": [.16,.05,.22], "wiiu": [.18,.05,.27], "pc_tower": [.192,.42,.46],
	"c64_wedge": [.41,.09,.23], "vic20_wedge": [.41,.09,.23]
}
const DEVICES := {
	"vcr_player": [.37,.11,.29], "record_player": [.48,.13,.42],
	"cd_player": [.36,.12,.28], "cassette_player": [.32,.12,.24],
	"wiiu_gamepad": [.26,.045,.14], "tv": [.27,.22,.17]
}
const FIELDS := {"disc":"rom_path", "cartridge":"rom_path", "audio_disc":"album_path",
	"audio_cassette":"album_path", "dvd_disc":"dvd_path", "vcr_tape":"video_path", "book":"pdf_path"}
const PREFERRED := {
	"honey":["disc"], "mint":["vcr_tape","audio_cassette","book"],
	"ruby":["audio_disc","dvd_disc","audio_cassette","vcr_tape","book"],
	"blue":["book","cartridge","wiiu_gamepad"], "plum":["system","tv","vcr_player","record_player","cd_player","cassette_player","cartridge"]
}
const DISC_EXT: Array[String] = ["cue","chd","iso","m3u","pbp","ccd","mds","cso","rvz","gdi","wbfs"]
const WRAPPED := &"xargon_christmas_wrapped"
const AWARDED := &"_xargon_christmas_gift"
static var _rows: Array = []
# Keep the original hashed path in saves. Map sibling discs and playlists
# to a common identity for comparisons, without rescanning whole directories.
static var _aliases := {}
static var _disc_number := RegEx.create_from_string("(?i)([(\\[]\\s*(?:dis[ck]|cd)\\s*)[0-9]+")

static func _disc_key(path: String) -> String:
	var name := path.get_file()
	var stem := _disc_number.sub(name,"$1#")
	return (path.get_base_dir().path_join(stem) if stem != name else path).sha256_text()

static func _index_disc(path: String) -> void:
	var key := path.sha256_text()
	var family := _disc_key(path)
	if family != key:
		_aliases[key] = family
	if path.get_extension().to_lower() == "m3u":
		var tracks := GameCase.discs_of(path)
		if not tracks.is_empty():
			var first := _disc_key(tracks[0].simplify_path())
			_aliases[key] = first
			for track in tracks:
				_aliases[_disc_key(track.simplify_path())] = first

static func _identity(key: String) -> String:
	var family: String = _aliases.get(key,key)
	return _aliases.get(family,family)

static var _last_scan := -10000

static func _add(data: Dictionary, size: Vector3, identity: String) -> void:
	_rows.append({"data":data, "size":size, "key":identity.sha256_text()})

static func _media(kind: String, records: Array, size: Vector3) -> void:
	for record: Dictionary in records:
		var data := {"type":kind}
		data[FIELDS[kind]] = record.path
		if kind == "book":
			data.size_scale = .8
		else:
			data[FIELDS[kind].trim_suffix("_path") + "_label"] = record.label
		_add(data,size,record.path)

static func catalog() -> Array:
	# Several presents often arrive together, particularly during room restore.
	if Time.get_ticks_msec() - _last_scan < 5000:
		return _rows
	_rows = []
	_aliases.clear()
	for model: String in MACHINES:
		if not SystemModelRegistry.is_available(model):
			continue
		var system := "dos" if model == "pc_tower" else SystemModelRegistry.platform_of(model)
		if system.is_empty():
			continue
		var s: Array = MACHINES[model]
		_add({"type":"system","systemid":system,"model_id":model},Vector3(s[0],s[1],s[2]),model)
	for kind: String in DEVICES:
		var data := {"type":kind}
		if kind == "tv":
			data.scale_factor = .52
		var s: Array = DEVICES[kind]
		_add(data,Vector3(s[0],s[1],s[2]),kind)
	for platform: String in ["psx","saturn","segacd","tg-cd","neogeocd","3do","amigacd32","cdtv","dreamcast","arcade"]:
		var arcade := platform == "arcade"
		var extensions: Array[String] = ["zip","7z"]
		if not arcade:
			extensions = DISC_EXT
		for game: Dictionary in RomLibrary.scan_roms(platform,extensions):
			if SpawnForm.is_disc(platform,game.path) == arcade:
				continue
			if not arcade:
				_index_disc(game.path)
			_add({"type":"cartridge" if arcade else "disc","rom_path":game.path,
				"cart_systemid":platform,"game_label":game.label},
				Vector3(.20,.30,.035) if arcade else Vector3(.12,.005,.12),game.path)
	_media("book",RomLibrary.scan_books(),Vector3(.15,.20,.035))
	_media("vcr_tape",RomLibrary.scan_videos(),Vector3(.19,.027,.105))
	_media("dvd_disc",RomLibrary.scan_dvds(),Vector3(.136,.015,.19))
	var music := RomLibrary.scan_music()
	_media("audio_disc",music,Vector3(.12,.005,.12))
	_media("audio_cassette",music,Vector3(.102,.014,.065))
	_last_scan = Time.get_ticks_msec()
	return _rows

# RetroXR builds the artwork and trays when the case enters the room.
# Only fill it after the actual closed case has passed the fit check.
static func package(data: Dictionary) -> Dictionary:
	if data.type == "disc":
		var path: String = data.rom_path
		var platform: String = data.cart_systemid
		var slots := GameCase.disc_slots(path,GameCase.disc_total_of(platform,path))
		if slots.is_empty() or slots.count("") == slots.size():
			slots = PackedStringArray([path])
		var pick := GameCase.pick(platform,GameCase.market_of(platform,path),slots.size(),
			RetroGameCase.box_size(platform,path),GameCase.release_of(platform,path))
		return {"data":{"type":"game_case","rom_path":path,"systemid":platform,
			"game_label":data.game_label,"case_family":pick.family,
			"case_variant":pick.variant,"case_color":pick.color},"slots":slots}
	if data.type in ["audio_disc","dvd_disc"]:
		var path: String = data[FIELDS[data.type]]
		return {"data":{"type":"game_case","media_path":path,
			"media_kind":"dvd" if data.type == "dvd_disc" else "cd",
			"game_label":data.get("dvd_label",data.get("album_label",path.get_file().get_basename()))},
			"slots":PackedStringArray([path])}
	return {"data":data,"slots":PackedStringArray()}

static func occupied(box: Node) -> Dictionary:
	catalog() # Refresh the disc index before comparing saved keys.
	var used := {}
	# Track unopened boxes independently of the host's spawned group. During
	# room restore or a same-frame batch spawn the latter may not yet be set.
	for gift in box.get_tree().get_nodes_in_group(WRAPPED):
		if gift != box and not gift.is_queued_for_deletion():
			var key: String = gift.wrapped_key()
			if not key.is_empty():
				used[key] = true
	for item in box.get_tree().get_nodes_in_group("spawned"):
		if item == box or item.is_queued_for_deletion():
			continue
		if item.has_meta(AWARDED):
			used[item.get_meta(AWARDED)] = true
		for field in ["rom_path","pdf_path","album_path","video_path","dvd_path","media_path","model_id"]:
			if field in item and not str(item.get(field)).is_empty():
				var value := str(item.get(field))
				used[value.sha256_text()] = true
				if field == "rom_path":
					used[_disc_key(value)] = true
		# A system spawned with the default shell can have an empty model_id.
		if "model_id" in item and "systemid" in item and str(item.get("model_id")).is_empty():
			var model := SystemModelRegistry.resolve("",str(item.get("systemid")))
			used[str(model.get("id","")).sha256_text()] = true
		if "tv_model" in item:
			used["tv".sha256_text()] = true
		for kind: String in DEVICES:
			if kind != "tv" and item.scene_file_path == ScenePersistence.scene_path_of(kind):
				used[kind.sha256_text()] = true
	for key: String in used.keys():
		used[_identity(key)] = true
	return used

## Six orthogonal orientations. Prefer the lowest pose, then the original
## heading. A tower lies on its side and a JAMMA PCB lies flat.
static func orientation(size: Vector3, space: Vector3) -> Variant:
	var best: Variant = null
	var height := INF
	for rotation in [Basis.IDENTITY,Basis(Vector3.UP,PI/2),Basis(Vector3.RIGHT,PI/2),
			Basis(Vector3.BACK,PI/2),Basis(Vector3.UP,PI/2)*Basis(Vector3.RIGHT,PI/2),
			Basis(Vector3.UP,PI/2)*Basis(Vector3.BACK,PI/2)]:
		var span: Vector3 = (Transform3D(rotation,Vector3.ZERO)*AABB(Vector3.ZERO,size)).size
		if span.x <= space.x and span.z <= space.z and span.y <= space.y and span.y < height-.00001:
			height = span.y
			best = rotation
	return best

static func choices(color: String, space: Vector3, used: Dictionary, saved: String, form := "") -> Array:
	var pools := [{},{},{},{}]
	var fits := {}
	var reserved: Array = []
	for row: Dictionary in catalog():
		if not fits.has(row.size):
			fits[row.size] = orientation(row.size,space) != null
		if not fits[row.size]:
			continue
		var preferred: bool = row.data.type in PREFERRED[color]
		if color == "plum" and row.data.type == "system" and row.size.length() < .24:
			preferred = false
		var rank := (2 if used.has(_identity(row.key)) else 0) + (0 if preferred else 1)
		if row.key == saved and rank < 2 and (form.is_empty() or row.data.type == form):
			reserved.append(row)
		else:
			# Choose a family first so a large ROM library does not crowd out hardware.
			if not pools[rank].has(row.data.type):
				pools[rank][row.data.type] = []
			pools[rank][row.data.type].append(row)
	for pool: Dictionary in pools:
		var families := pool.values()
		families.shuffle()
		for family: Array in families:
			family.shuffle()
			reserved.append_array(family)
	return reserved

extends "res://mods/xargon.christmas/scripts/hanging.gd"
## CordGrab owns the hand holds. Only holds established here are persistent pins.
const TreeLights := preload("res://mods/xargon.christmas/scripts/tree.gd")
const SEGMENTS := 60
const STEP := 0.05
## How far past its length a clip may pull the cord, which stretches a little.
const SLACK := 0.05
const SOCKET := Vector3(0, .05, .02)
const FOIL := preload("res://mods/xargon.christmas/models/foil.tres")
const SPRIG := preload("res://mods/xargon.christmas/models/sprig.tres")
const BULB := preload("res://mods/xargon.christmas/models/bulb_lights.tres")
const SHADER := preload("res://mods/xargon.christmas/scripts/lights.gdshader")
const CordMenu := preload("res://mods/xargon.christmas/scripts/cord_menu.gd")
const MENU := "res://Scripts/UI/panels/object_options_panel.gd"
const TRASH := "res://Scripts/Objects/room/trash.gd"
const VANISH := "res://Scripts/Effects/vanish.gd"
const TAB := &"desktop_spawn_menu"
## How far down the crosshair a cord can be and how near its line it must pass.
const MENU_RANGE := 10.0
const MENU_REACH := .06

@export var leds := false
@export var foliage := false
var display_name := "Christmas Tinsel"
var rope: Node3D
var pins := {}
## Clips on an object rather than the room shell: index -> {node, local}. The
## pin's world point is the host's transform applied to `local`, every tick.
var hosts := {}
var _unbound := {}
var _bind_clock := 0.0
var _bind_tries := 0
var _moved := false
var _why := ""
var _bin: Variant
var _bin_clock := 0.0
## Held cord points that are over the menu's trash bin right now.
var _binned := {}
var _dying := false
var hands := {}
var marks := {}
var lamps := ShaderMaterial.new()
var ornaments: MultiMesh
var leaves: MultiMesh
var program := 7
var powered := true
var _asleep := false
## Cord particle the menu hangs beside, or -1 when it opened over the end block.
var _menu_index := -1
var _menu: Variant

# MenuThumbBaker skips VerletRope and top-level MultiMeshes. Frame a short
# draped section as a single local mesh so the thumbnail and 3D tile agree.
func _menu_section() -> ArrayMesh:
	var result := ArrayMesh.new()
	var count := 13 if leds else 10
	var sprigs := SurfaceTool.new()
	var wire := SurfaceTool.new()
	var bulbs := SurfaceTool.new()
	# Round silhouettes remain legible at tile resolution.
	var bulb := SphereMesh.new()
	bulb.radius = .022
	bulb.height = .044
	bulb.radial_segments = 10
	bulb.rings = 4
	var tube := CylinderMesh.new()
	tube.radial_segments = 8
	tube.rings = 0
	tube.top_radius = .006
	tube.bottom_radius = .006
	tube.height = 1.0
	for batch in [sprigs, wire, bulbs]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector3Array()
	for i in count+1:
		var x := 2.0*i/count - 1.0
		points.append(Vector3(.21*x, .21*x*x - .1, 0))
	for i in count:
		var delta := points[i+1] - points[i]
		var along := delta.normalized()
		var center := (points[i]+points[i+1])*.5
		var frame := Basis(Quaternion(Vector3.RIGHT,along))
		if foliage or not leds:
			var twist := frame * Basis(Vector3.RIGHT, i*2.4)
			var stretch := Vector3(delta.length()/STEP,1,1)
			sprigs.append_from(SPRIG if foliage else FOIL,0,Transform3D(twist.scaled_local(stretch),center))
		if leds:
			var axis := Basis(Quaternion(Vector3.UP,along))
			wire.append_from(tube,0,Transform3D(axis.scaled_local(Vector3(1,delta.length()+.002,1)),center))
			if i%2 == 0:
				if foliage:
					center += Vector3.BACK*.056 + frame.y*(.018 if i%4 == 0 else -.018)
				bulbs.append_from(bulb,0,Transform3D(Basis.IDENTITY,center))
	if foliage or not leds:
		sprigs.set_material((SPRIG if foliage else FOIL).surface_get_material(0))
		sprigs.commit(result)
	if leds:
		var cord := StandardMaterial3D.new()
		cord.albedo_color = Color("23543e")
		wire.set_material(cord)
		wire.commit(result)
		# The steady light shader reads each bulb's colour index from UV.x.
		var arrays := bulbs.commit_to_arrays()
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var vertices: int = bulb.get_mesh_arrays()[Mesh.ARRAY_VERTEX].size()
		for j in uv.size():
			uv[j] = Vector2(floori(float(j)/vertices),0)
		arrays[Mesh.ARRAY_TEX_UV] = uv
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		lamps.shader = SHADER
		result.surface_set_material(result.get_surface_count()-1,lamps)
	return result

func _load_settings(state: PackedStringArray) -> void:
	if has_meta(&"_menu_picture"):
		$Button.hide()
		$Model.position = Vector3.ZERO
		$Model.mesh = _menu_section()
		return
	if leds:
		display_name = "Christmas LED Garland" if foliage else "Christmas String Lights"
		var saved := TreeLights.IDS.find(state[0].trim_prefix("off_"))
		program = saved if saved >= 0 else 7
		powered = not state[0].begins_with("off_")
		action_pressed.connect(_toggle)
	lamps.shader = SHADER
	lamps.set_shader_parameter("strand", true)
	_update_light()
	if not ClassDB.class_exists("VerletRope"):
		push_warning("Christmas Decorations requires RetroXR's VerletRope for hanging strands.")
		return
	rope = ClassDB.instantiate("VerletRope") as Node3D
	rope.name = "VerletRope"
	rope.add_to_group("outline_exclude")
	rope.segment_count = SEGMENTS
	rope.segment_length = STEP
	rope.tube_sides = 6
	rope.tube_radius = .009 if foliage or not leds else .003
	rope.collision_radius = .046 if foliage else (.014 if leds else .024)
	rope.rope_color = Color("18372b") if leds else Color("b68225")
	rope.start_node = self
	rope.start_anchor_offset = SOCKET
	add_child(rope)
	# Spawn coiled instead of laying a three metre free tail through the floor.
	var coil := PackedVector3Array()
	var origin := to_global(SOCKET)
	for i in SEGMENTS+1:
		var angle := i * .31
		coil.append(origin + Vector3(.16*sin(angle), i*.002, .16*(1.0-cos(angle))))
	rope.restore_points(coil)
	ornaments = _batch("Decorations", BULB if leds else FOIL, 30 if leds else SEGMENTS, lamps if leds else null)
	if foliage:
		leaves = _batch("Foliage", SPRIG, SEGMENTS)
	for k in range(2, state.size()):
		var values := state[k].split(",")
		if values.size() == 4:
			var index := values[0].to_int()
			var point := Vector3(values[1].to_float(), values[2].to_float(), values[3].to_float())
			if index > 0 and index <= SEGMENTS and point.is_finite():
				_pin(index, point)
				_unbound[index] = true

func _batch(label: String, mesh: Mesh, count: int, material: Material = null) -> MultiMesh:
	var batch := MultiMeshInstance3D.new()
	batch.name = label
	batch.top_level = true
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = count
	batch.multimesh = instances
	batch.material_override = material
	add_child(batch)
	batch.global_transform = Transform3D.IDENTITY
	return instances

func _save_settings() -> void:
	var state := PackedStringArray([("off_" if not powered else "") + TreeLights.IDS[program], _mount()])
	for i: int in pins:
		var p: Vector3 = pins[i]
		state.append("%d,%.4f,%.4f,%.4f" % [i,p.x,p.y,p.z])
	set_meta(&"model_variant", "|".join(state))

func _update_light() -> void:
	lamps.set_shader_parameter("pattern", program if powered else -1)

func _toggle(_hand: Variant) -> void:
	powered = not powered
	_update_light()
	_save_settings()

# The end block often ends up behind the wall it hangs on, out of reach of the
# crosshair. On desktop Tab aimed at the cord opens the same menu from the cord.
func _input(event: InputEvent) -> void:
	if not is_instance_valid(rope) or get_viewport().use_xr or not InputMap.has_action(TAB) \
			or not event.is_action_pressed(TAB) or not rope.is_visible_in_tree():
		return
	var focus := get_viewport().gui_get_focus_owner()
	var camera := get_viewport().get_camera_3d()
	# A hand on the cord, or a text field taking the key, owns this press.
	if camera == null or focus is LineEdit or focus is TextEdit \
			or rope.hold_count() != pins.size() or not hands.is_empty():
		return
	var origin := camera.global_position
	var hit: Dictionary = rope.closest_point_to_ray(origin, -camera.global_basis.z, MENU_RANGE)
	if int(hit.get("index", -1)) < 0 or float(hit.distance) > MENU_REACH:
		return
	var at: Vector3 = hit.position
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin, at))
	if not wall.is_empty() and origin.distance_to(wall.position) < origin.distance_to(at) - .05:
		return
	_menu_index = int(hit.index)
	_toggle_menu(camera)
	get_viewport().set_input_as_handled()

## The host's Tab and pointer verb. Over the block, the menu sits where it always did.
func toggle_options_ui(camera: Node3D) -> void:
	_menu_index = -1
	_toggle_menu(camera)

func _toggle_menu(camera: Node3D) -> void:
	# One menu at a time: Tab with either open closes it.
	var shown := _hide_menu_of(self)
	if is_instance_valid(_menu):
		shown = _hide_menu_of(_menu) or shown
	if shown:
		return
	var subject: Node3D = self
	if _menu_index >= 0:
		if not is_instance_valid(_menu):
			_menu = CordMenu.new()
			_menu.name = "CordMenu"
			_menu.strand = self
			_menu.top_level = true
			add_child(_menu)
		_place_menu(camera)
		subject = _menu
	var panels: Variant = load(MENU)
	panels.toggle_for(subject, camera)

func _hide_menu_of(subject: Node) -> bool:
	var panel: Variant = subject.get_node_or_null("ObjectOptionsPanel")
	if panel == null or not panel.visible:
		return false
	panel.hide_panel()
	return true

## The menu's subject sits beside the cord point aimed at, towards the player.
func _place_menu(camera: Node3D) -> void:
	var at: Vector3 = rope.point_position(_menu_index)
	var toward := camera.global_position - at
	toward.y = 0
	_menu.global_position = at + toward.normalized() * .3

func options_choices() -> Array:
	var rows := [{"caption":"Wall clips", "items":["Release all"], "selected":-1}]
	if leds:
		rows.append({"caption":"Lights", "items":["Off","On"], "selected":int(powered)})
		for i in TreeLights.PROGRAMS.size():
			var selected := program - i*3
			rows.append({"caption":["Patterns","Effects","Other"][i], "items":TreeLights.PROGRAMS[i],
				"selected":selected if selected >= 0 and selected < 3 else -1})
	return rows

func options_choose(row: int, item: int) -> void:
	if row == 0 and item == 0:
		for i: int in pins.keys():
			_unpin(i)
		if stick.is_stuck():
			stick.peel()
	elif leds and row == 1 and item in [0,1]:
		powered = item == 1
	elif leds and row >= 2 and row < 5 and item >= 0 and item < TreeLights.PROGRAMS[row-2].size():
		program = (row-2)*3 + item
		powered = true
	_update_light()
	_save_settings()

func _mark(i: int, at: Vector3, preview: bool) -> void:
	if not marks.has(i):
		var radius := (.046 if preview else .028) if foliage else (.021 if leds else .039)
		var bead := _clip_marker(radius,preview)
		marks[i] = bead
	marks[i].global_position = at

func _clear_mark(i: int) -> void:
	if marks.has(i):
		marks[i].queue_free()
		marks.erase(i)

func _pin(i: int, at: Vector3, host: Node3D = null) -> void:
	if rope.hold_point(i, at):
		pins[i] = at
		_mark(i, at, false)
		_ride(i, host)

## Static room geometry never moves, so only objects are followed.
func _ride(i: int, host: Node3D) -> void:
	if host != null and not host is StaticBody3D:
		hosts[i] = {"node": host, "local": host.to_local(pins[i])}
	else:
		hosts.erase(i)

func _unpin(i: int) -> void:
	rope.release_hold(i)
	pins.erase(i)
	hosts.erase(i)
	_unbound.erase(i)
	_clear_mark(i)

## A clip's landing: {point, host}, or null when nothing in reach takes it.
func _landing(i: int, at: Vector3) -> Variant:
	var hit := _nearby_surface(at)
	if hit.is_empty():
		return _refuse("no surface within %d cm" % roundi(REACH*100))
	var best: Vector3 = hit.position + hit.normal*(.055 if foliage else (.017 if leds else .036))
	for j: int in pins:
		if best.distance_to(pins[j]) > absi(j-i)*STEP + SLACK:
			return _refuse("the cord is too short from clip %d to here" % j)
	if stick.is_stuck() and best.distance_to(to_global(SOCKET)) > i*STEP + SLACK:
		return _refuse("the cord is too short from the end block to here")
	_why = ""
	return {"point": best, "host": hit.host}

## Said once per reason, not every tick, so the log can answer "why did it not clip here".
func _refuse(reason: String) -> Variant:
	if reason != _why:
		_why = reason
		print("[Christmas] no clip here: ", reason)
	return null

## Clips ride what they hang on: a moved or carried object takes its clips along.
func _follow_hosts() -> void:
	var moved := false
	for i: int in hosts.keys():
		var host: Variant = hosts[i].node
		if not is_instance_valid(host) or not host.is_inside_tree():
			# Deleted with its clips on it: let that part of the cord go.
			_unpin(i)
			_save_settings()
			continue
		var at: Vector3 = host.to_global(hosts[i].local)
		if at.distance_squared_to(pins[i]) > 1e-7:
			pins[i] = at
			rope.move_hold(i, at)
			if marks.has(i):
				marks[i].global_position = at
			moved = true
	# The room's save reads the settings string, so write it once the host settles.
	if moved:
		_moved = true
	elif _moved:
		_moved = false
		_save_settings()

## Clips restored from a save are plain world points. Once the room's objects
## are back, find what each one hangs on, and keep it there from then on.
func _bind_restored(delta: float) -> void:
	_bind_clock += delta
	if _bind_clock < .5:
		return
	_bind_clock = 0.0
	_bind_tries += 1
	for i: int in _unbound.keys():
		if not pins.has(i):
			_unbound.erase(i)
			continue
		var hit := _nearby_surface(pins[i])
		if hit.is_empty() or pins[i].distance_to(hit.position) > .09:
			continue
		_ride(i, hit.host)
		_unbound.erase(i)
	if _bind_tries >= 20:
		_unbound.clear()

func _physics_process(delta: float) -> void:
	super(delta)
	if not is_instance_valid(rope):
		return
	if rope.hold_count() != pins.size() or not hands.is_empty():
		_track_hands()
	if not hosts.is_empty():
		_follow_hosts()
	if not _unbound.is_empty():
		_bind_restored(delta)
	if not pins.is_empty() and not freeze and not sleeping:
		# The native solver drives the particles, but a one-ended lead needs
		# tension on its loose controller once a wall clip replaces the hand.
		var first: int = pins.keys().min()
		var pull: Vector3 = pins[first] - to_global(SOCKET)
		var excess := pull.length() - first*STEP
		if excess > 0:
			var axis := pull.normalized()
			var speed := linear_velocity.dot(axis)
			apply_central_force(axis * mass * maxf(0, excess*900.0 - speed*45.0))

## The cord has no body, so the bin cannot see it. A cord point carried into the
## bin's catch zone arms the whole strand, and letting go there deletes it, as
## carrying the end block in does.
func _aim_at_bin(i: int, at: Vector3) -> void:
	var over := false
	if at.is_finite():
		var bin: Variant = _find_bin()
		if bin != null:
			var area := (bin as Node).get_node_or_null("TrashArea") as Area3D
			if area != null:
				var local := area.to_local(at)
				over = absf(local.x) < .1 and absf(local.y) < .1 and absf(local.z) < .1
	if over != _binned.get(i, false):
		_binned[i] = over
		var trash: Variant = load(TRASH)
		trash.set_highlight(self, over or _binned.values().has(true))

func _find_bin() -> Variant:
	if is_instance_valid(_bin) and (_bin as Node3D).is_visible_in_tree():
		return _bin
	_bin = null
	_bin_clock -= get_physics_process_delta_time()
	if _bin_clock <= 0.0:
		_bin_clock = 1.0
		for bin in get_tree().root.find_children("*", "MenuTrashBin", true, false):
			if (bin as Node3D).is_visible_in_tree():
				_bin = bin
				return _bin
	return null

func _trash_all() -> void:
	if _dying:
		return
	_dying = true
	var trash: Variant = load(TRASH)
	var vanish: Variant = load(VANISH)
	trash.set_highlight(self, false)
	if is_instance_valid(_bin):
		_bin.set("_lid_hold", .45)
		vanish.shrink_into(_bin.get("_mouth"), trash.delete_with_dependents.bind(self))
	else:
		vanish.shrink_in_place(trash.delete_with_dependents.bind(self))

func _track_hands() -> void:
	for i in range(1, SEGMENTS+1):
		if pins.has(i):
			if not rope.is_held(i):
				rope.hold_point(i, pins[i])
			continue
		if rope.is_held(i):
			if not hands.has(i):
				# CordGrab returns the adjacent free particle when a clip is grabbed.
				for j in [i-1, i+1]:
					if pins.has(j):
						_unpin(j)
						_save_settings()
						break
			var target: Variant = _landing(i, rope.point_position(i))
			_aim_at_bin(i, rope.point_position(i))
			hands[i] = target
			if target == null:
				_clear_mark(i)
			else:
				_mark(i, target.point, true)
		elif hands.has(i):
			if _binned.get(i, false):
				_aim_at_bin(i, Vector3.INF)
				_clear_mark(i)
				hands.erase(i)
				_trash_all()
				return
			_clear_mark(i)
			if hands[i] != null:
				_pin(i, hands[i].point, hands[i].host)
				_save_settings()
			hands.erase(i)

func _process(delta: float) -> void:
	super(delta)
	if not is_instance_valid(rope):
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null and _menu_index >= 0 and is_instance_valid(_menu) and _menu.has_node("ObjectOptionsPanel") \
			and _menu.get_node("ObjectOptionsPanel").visible:
		_place_menu(camera)
	if _asleep and rope.is_sleeping():
		return
	_asleep = rope.is_sleeping()
	var pts: PackedVector3Array = rope.get_points()
	if pts.size() < SEGMENTS+1:
		return
	# A wall-mounted controller faces away from the wall. Keep the lamp row
	# on that side, and use the local cable tangent to alternate left and right.
	var front := global_basis.z.normalized() if foliage and stick.is_stuck() else Vector3.BACK
	for i in SEGMENTS:
		if leds and not foliage and i % 2:
			continue
		var center := (pts[i]+pts[i+1])*.5
		var direction := pts[i+1]-pts[i]
		var basis := Basis.IDENTITY
		if (foliage or not leds) and direction.length_squared() > .000001:
			basis = Basis(Quaternion(Vector3.RIGHT, direction.normalized()))
		if foliage:
			# Stagger neighbouring whorls to break up the repeating silhouette.
			var whorl := basis * Basis(Vector3.RIGHT, i * 2.4)
			leaves.set_instance_transform(i, Transform3D(whorl, center))
			if i % 2:
				continue
			var along := basis.x
			var outward := front.slide(along).normalized()
			if outward.is_zero_approx():
				outward = basis.z
			var across := outward.cross(along)
			center += outward * .041 + across * (.023 if i % 4 == 0 else -.023)
		if leds:
			ornaments.set_instance_transform(i >> 1, Transform3D(Basis.IDENTITY, center))
		else:
			var scale_x := Vector3(direction.length()/STEP,1,1)
			ornaments.set_instance_transform(i, Transform3D(basis.scaled_local(scale_x), center))

extends SceneTree
## Run with the host's actual Table, HoldToGrab, RayFloorPreview and CarryContents.
const SCENE := "res://mods/xargon.christmas/scenes/%s.tscn"

func _init() -> void:
	run.call_deferred()

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	var room := Node3D.new()
	root.add_child(room)
	current_scene = room
	var fire = load(SCENE % "fireplace").instantiate()
	fire.freeze = true
	room.add_child(fire)
	assert(fire.rider_shapes() == [fire.get_node("CollisionShape3D")])
	var hold := HoldToGrab.new()
	hold.begin(fire,HoldToGrab.seconds_for(fire))
	assert(not hold.advance(.5,true))
	assert(hold.advance(.51,true))
	var doll = load(SCENE % "santa").instantiate()
	doll.position = Vector3(0,1.45,.02)
	doll.freeze = true
	room.add_child(doll)
	await ticks(3)
	var landing := RayFloorPreview.solve(doll,true)
	assert(not landing.is_empty())
	assert(absf(landing.pose.origin.y - .949) < .001)
	RayFloorPreview.place(doll,landing)
	doll.freeze = false
	await ticks(40)
	assert(absf(doll.position.y - .946) < .007)
	fire.collision_layer = fire.picked_up_layer
	await ticks(3)
	assert(fire.carry().is_latched(doll))
	fire.position.x += 1.0
	await ticks(3)
	assert(absf(doll.position.x - 1.0) < .005)
	fire.collision_layer = 4
	await ticks(3)
	assert(not doll.freeze and not fire.carry().is_latched(doll))
	print("PASS fireplace hold ring, floor preview, mantel support, transport and release")
	room.free()
	quit()

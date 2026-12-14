extends RefCounted

# Prebaked by tools/bake_chimes.py to avoid synthesizing audio on the VR frame.
const TUNES := [
	preload("res://mods/xargon.christmas/audio/jingle_bells.tres"),
	preload("res://mods/xargon.christmas/audio/silent_night.tres"),
	preload("res://mods/xargon.christmas/audio/deck_the_halls.tres"),
	preload("res://mods/xargon.christmas/audio/we_wish_you.tres"),
	preload("res://mods/xargon.christmas/audio/o_christmas_tree.tres"),
]
static var queue: Array = []
static var last := -1

static func next_tune() -> AudioStreamWAV:
	if queue.is_empty():
		queue = range(TUNES.size())
		queue.shuffle()
		if queue.back() == last:
			queue.reverse()
	last = queue.pop_back()
	return TUNES[last]

static func play(box: Node3D) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = next_tune()
	player.volume_db = -9
	player.max_distance = 6
	box.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

extends RetroMod

const SCENE := "res://mods/xargon.christmas/scenes/%s.tscn"
const GIFTS := {"ruby": "Red Christmas Present Box", "mint": "Green Christmas Present Box (tall)",
	"blue": "Blue Christmas Present Box (wide)", "honey": "Orange Christmas Present Box (small)"}
const HANGING := {"wreath": "Christmas Wreath", "tinsel": "Christmas Tinsel", "string": "Christmas String Lights",
	"garland": "Christmas LED Garland"}

func register(api: ModApi) -> void:
	for id: String in ["tree", "rug"]:
		api.register_object("xargon.christmas:" + id, SCENE % id,
			{"label": "Christmas " + id.capitalize(), "tab": "furniture"})
	for id: String in GIFTS:
		api.register_object("xargon.christmas:" + id, SCENE % id,
			{"label": GIFTS[id], "tab": "furniture"})
	for id: String in HANGING:
		api.register_object("xargon.christmas:" + id, SCENE % id,
			{"label": HANGING[id], "tab": "furniture"})

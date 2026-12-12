extends RetroMod

const SCENE := "res://mods/xargon.christmas/scenes/%s.tscn"
const GIFTS := {"ruby": "Ruby", "mint": "Mint (tall)", "blue": "Blue (wide)", "honey": "Honey (small)"}
const HANGING := {"wreath": "Christmas Wreath", "tinsel": "Christmas Tinsel", "string": "Christmas String Lights",
	"garland": "Christmas LED Garland"}

func register(api: ModApi) -> void:
	for id: String in ["tree", "rug"]:
		api.register_object("xargon.christmas:" + id, SCENE % id,
			{"label": "Christmas " + id.capitalize(), "tab": "furniture"})
	for id: String in GIFTS:
		api.register_object("xargon.christmas:" + id, SCENE % id,
			{"label": "Christmas Gift - " + GIFTS[id], "tab": "furniture"})
	for id: String in HANGING:
		api.register_object("xargon.christmas:" + id, SCENE % id,
			{"label": HANGING[id], "tab": "furniture"})

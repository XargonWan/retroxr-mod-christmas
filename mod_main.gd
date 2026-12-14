extends RetroMod

const SCENE := "res://mods/xargon.christmas/scenes/%s.tscn"
const FLOOR := {"tree": "Christmas Tree", "rug": "Red Christmas Rug",
	"desktop": "Desktop Christmas Tree", "santa": "Santa Claus Doll",
	"flower": "Christmas Flower", "fireplace": "Christmas Fireplace"}
const GIFTS := {"ruby": "Red Christmas Present Box (medium)", "mint": "Green Christmas Present Box (tall)",
	"blue": "Blue Christmas Present Box (wide)", "honey": "Orange Christmas Present Box (small)",
	"plum": "Purple Christmas Present Box (large)"}
const HANGING := {"wreath": "Christmas Wreath", "tinsel": "Christmas Tinsel", "string": "Christmas String Lights",
	"garland": "Christmas LED Garland", "mistletoe": "Christmas Mistletoe",
	"bells": "Christmas Bells", "merry": "Merry Christmas", "holidays": "Happy Holidays",
	"comet": "LED Christmas Comet", "stocking": "Christmas Stocking"}

func register(api: ModApi) -> void:
	api.register_object("xargon.christmas:lid", SCENE % "lid")
	for id: String in FLOOR:
		api.register_object("xargon.christmas:" + id, SCENE % id,
			{"label": FLOOR[id], "tab": "furniture"})
	for id: String in GIFTS:
		api.register_object("xargon.christmas:" + id, SCENE % id,
			{"label": GIFTS[id], "tab": "furniture"})
	for id: String in HANGING:
		api.register_object("xargon.christmas:" + id, SCENE % id,
			{"label": HANGING[id], "tab": "furniture"})

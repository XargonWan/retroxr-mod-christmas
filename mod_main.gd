extends RetroMod

const SCENE := "res://mods/xargon.christmas/scenes/%s.tscn"
const FLOOR := {"tree": "Christmas Tree", "rug": "Red Christmas Rug",
	"desktop": "Desktop Christmas Tree", "santa": "Santa Claus Doll",
	"flower": "Christmas Flower", "fireplace": "Christmas Fireplace"}
const GIFTS := {"ruby": "Red Medium Christmas Box", "mint": "Green Tall Christmas Box",
	"blue": "Blue Wide Christmas Box", "honey": "Orange Small Christmas Box",
	"plum": "Purple Large Christmas Box"}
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

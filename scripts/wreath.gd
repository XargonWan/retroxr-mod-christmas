extends "res://mods/xargon.christmas/scripts/hanging.gd"

const STYLES := ["holly", "frost", "brass"]
var display_name := "Christmas Wreath"
var style := 0

func _load_settings(state: PackedStringArray) -> void:
	_set_style(maxi(0, STYLES.find(state[0])))

func _set_style(id: int) -> void:
	style = id
	# Highlight tracks mesh swaps. Rebuilding would also outline the open menu.
	$Model.mesh = load("res://mods/xargon.christmas/models/%s.tres" % STYLES[id])

func _save_settings() -> void:
	set_meta(&"model_variant", STYLES[style] + "|" + _mount())

func options_choices() -> Array:
	return [{"caption": "Wreath", "items": ["Holly", "Frost", "Brass"], "selected": style}]

func options_choose(row: int, item: int) -> void:
	if row == 0 and item >= 0 and item < STYLES.size():
		_set_style(item)
		_save_settings()

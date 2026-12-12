extends Node3D
## Stands in for a strand's end block when its menu opens beside the cord. The
## options panel anchors itself over its subject, so a subject that sits at the
## cord keeps the panel there with no repositioning from outside.
##
## The panel only offers Delete for a pickable, which this is not, so the row
## is made here and does what the panel's own does: ask twice, then shrink away.

const TRASH := "res://Scripts/Objects/room/trash.gd"
const VANISH := "res://Scripts/Effects/vanish.gd"
const CONFIRM_SECONDS := 3.0

var strand: Node
var display_name: String:
	get:
		return str(strand.display_name) if is_instance_valid(strand) else "Christmas cord"
var _asking := 0.0

func _process(delta: float) -> void:
	_asking = maxf(0.0, _asking - delta)

func _can_delete() -> bool:
	var trash: Variant = load(TRASH)
	return is_instance_valid(strand) and trash != null and trash.can_delete(strand)

func options_choices() -> Array:
	if not is_instance_valid(strand):
		return []
	var rows: Array = strand.options_choices()
	if _can_delete():
		rows.append({"caption": "Remove", "items": ["Tap again to delete" if _asking > 0.0 else "Delete"], "selected": -1})
	return rows

func options_choose(row: int, item: int) -> void:
	if not is_instance_valid(strand):
		return
	if row < strand.options_choices().size():
		strand.options_choose(row, item)
	elif _can_delete():
		if _asking <= 0.0:
			_asking = CONFIRM_SECONDS
			return
		var panel: Variant = get_node_or_null("ObjectOptionsPanel")
		if panel != null:
			panel.hide_panel()
		var trash: Variant = load(TRASH)
		var vanish: Variant = load(VANISH)
		vanish.shrink_in_place(trash.delete_with_dependents.bind(strand))

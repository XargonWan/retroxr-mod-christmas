extends Node3D
## Stands in for a strand's end block when its menu opens beside the cord. The
## options panel anchors itself over its subject, so a subject that sits at the
## cord keeps the panel there with no repositioning from outside.

var strand: Node
var display_name: String:
	get:
		return str(strand.display_name) if is_instance_valid(strand) else "Christmas cord"

func options_choices() -> Array:
	return strand.options_choices() if is_instance_valid(strand) else []

func options_choose(row: int, item: int) -> void:
	if is_instance_valid(strand):
		strand.options_choose(row, item)

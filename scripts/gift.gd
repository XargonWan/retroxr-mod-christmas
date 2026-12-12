extends XRToolsPickable
## A wrapped present. The room's object list asks display_name() before it falls
## back to the script's class name, which would read "Xr Tools Pickable".

@export var label := "Christmas Present Box"

func display_name() -> String:
	return label

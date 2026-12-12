extends XRToolsPickable
## A floor or table prop without a script of its own (a present, the rug). The
## room's object list asks display_name() before it falls back to the script's
## class name, which would read "Xr Tools Pickable".

@export var label := "Christmas Prop"

func display_name() -> String:
	return label

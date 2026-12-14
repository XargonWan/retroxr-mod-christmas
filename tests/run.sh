#!/usr/bin/env bash
# Run from the repository root. Supply just the host interfaces used by the mod.
set -eu
project=$(mktemp -d)
trap 'rm -rf "$project"' EXIT
mkdir -p "$project"/{mods,addons/godot-xr-tools/objects,Scripts/Objects/highlights}
unzip -q "$1" -d "$project"
cp tests/smoke.gd tests/render.gd "$project/"
cd "$project"
echo 'config_version=5' > project.godot
echo 'extends Node3D' > Scripts/Objects/highlights/pickable_highlight.gd
cat > addons/godot-xr-tools/objects/pickable.gd <<'GD'
class_name XRToolsPickable
extends RigidBody3D
signal action_pressed(pickable)
signal picked_up(pickable)
signal grabbed(pickable, by)
signal dropped(pickable)
signal ray_grabbed(pickable, by)
signal ray_dropped(pickable)
var restore_freeze := false
func _exit_tree() -> void: pass
@export var ray_floor_preview_default := false
func _ready() -> void: pass
GD
cat > table.gd <<'GD'
class_name Table
extends XRToolsPickable
GD
cat > hold_to_grab.gd <<'GD'
class_name HoldToGrab
const DEFAULT_SECONDS := 1.0
GD
cat > surface_stick.gd <<'GD'
class_name SurfaceStick
extends Node
signal stuck_changed(target: Node3D)
var enabled := true
static func attach(body: RigidBody3D, _ray: RayCast3D) -> Node:
	var stick := SurfaceStick.new()
	body.add_child(stick)
	return stick
func is_stuck() -> bool: return false
GD
cat > xr_controllers.gd <<'GD'
class_name XrControllers
static func all(_tree: SceneTree) -> Array[Node]: return []
GD
cat > retro_mod.gd <<'GD'
class_name RetroMod
extends RefCounted
func register(_api: ModApi) -> void: pass
GD
cat > mod_api.gd <<'GD'
class_name ModApi
extends RefCounted
var rows := {}
func register_object(id: String, path: String, menu: Dictionary = {}) -> bool:
	rows[id] = [path, menu]
	return true
GD
source "$OLDPWD/tests/gifts.sh"
godot --headless --editor --quit >scan.log 2>&1
timeout 30 godot --headless -s smoke.gd >test.log 2>&1 || { cat test.log; exit 1; }
cat test.log
grep -q '^PASS:' test.log
if grep -q 'ERROR:' test.log; then exit 1; fi
if [[ ${2:-} == --clips ]]; then
    godot --rendering-method gl_compatibility --audio-driver Dummy --resolution 600x800 -s render.gd -- clips
fi

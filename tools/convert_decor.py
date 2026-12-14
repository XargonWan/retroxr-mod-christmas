"""Static CC BY 4.0 adaptations. See CREDITS.json for authors and sources.
Run from the repository root with Blender 4.3.2, then run bake_decor.gd.
"""
import hashlib
import json
from pathlib import Path
import struct
from math import radians

import bpy
import bmesh
from mathutils import Matrix, Vector

BASE = Path("build/sketchfab")
# GLB, rotation around Blender's vertical axis, target width or height (m)
MODELS = {
    "fireplace": ("fireplace-cosy", 0, 1.26),
    "bells": ("jingle_bells_-_3december", 75, .275),
    "santa": ("jolly_santa", 0, .20),
    "stocking": ("christmas_stocking", 50, .35),
}


def extract(name, path):
    raw = path.read_bytes()
    length, = struct.unpack_from("<I", raw, 12)
    gltf = json.loads(raw[20:20+length])
    info = gltf["asset"]["extras"]
    assert "CC-BY-4.0" in info["license"]
    print(name, info["author"], hashlib.sha256(raw).hexdigest())
    # Only the authored base colours are needed. Leave PBR maps out of the pack.
    for index in range(2 if name == "fireplace" else 1):
        image = gltf["images"][gltf["textures"][index]["source"]]
        view = gltf["bufferViews"][image["bufferView"]]
        offset = 28+length+view.get("byteOffset", 0)
        suffix = "png" if image["mimeType"] == "image/png" else "jpg"
        (BASE/f"{name}{index}.{suffix}").write_bytes(raw[offset:offset+view["byteLength"]])


def simplify(obj, ratio):
    # Reconnect coincident points split for the GLB's loop normals and UVs.
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-6)
    bm.to_mesh(obj.data)
    bm.free()
    modifier = obj.modifiers.new("VR", "DECIMATE")
    modifier.ratio = ratio
    modifier.use_collapse_triangulate = True


def bake(name, source, angle, target):
    path = BASE/(source+".glb")
    extract(name, path)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path.resolve()))
    scene = bpy.context.scene
    for obj in scene.objects:
        if obj.type == "ARMATURE":
            obj.animation_data.action = next(a for a in bpy.data.actions if "happy Idle" in a.name)
        if obj.type == "MESH" and obj.data.materials:
            if name == "bells":
                simplify(obj, .39)
            if obj.data.materials[0].name == "iron":
                simplify(obj, .40)
    scene.frame_set(1)
    deps = bpy.context.evaluated_depsgraph_get()
    triangles = []
    for obj in scene.objects:
        if obj.type != "MESH" or not obj.data.materials:
            continue
        mat = obj.data.materials[0].name
        if mat == "fire":  # replace the static flame planes with the on/off shader
            continue
        ev = obj.evaluated_get(deps)
        mesh = ev.to_mesh()
        mesh.calc_loop_triangles()
        xf = Matrix.Rotation(radians(angle), 4, 'Z') @ ev.matrix_world
        normal = xf.to_3x3().inverted().transposed()
        for tri in mesh.loop_triangles:
            face = []
            for loop in tri.loops:
                p = xf @ mesh.vertices[mesh.loops[loop].vertex_index].co
                n = (normal @ mesh.corner_normals[loop].vector).normalized()
                u,v = mesh.uv_layers.active.data[loop].uv if mesh.uv_layers.active else (0,0)
                if name == "fireplace":
                    u = (.5 if "stones" in mat else 0) + u*.5
                    if mat == "iron":
                        u,v = .003,.006
                face.append([p.x,p.z,-p.y,n.x,n.z,-n.y,u,1-v])
            triangles.append(face)
        ev.to_mesh_clear()
    points = [v for t in triangles for v in t]
    low = Vector(min(v[i] for v in points) for i in range(3))
    high = Vector(max(v[i] for v in points) for i in range(3))
    size = high-low
    anchor = (high+low)*.5
    if name in ("fireplace","santa"):
        anchor.y = low.y
    else:
        anchor.z = low.z
    scale = target/(size.x if name in ("fireplace","bells") else size.y)
    for v in points:
        p = (Vector(v[:3])-anchor)*scale
        if name == "fireplace" and p.y > .96:
            p.y = .96 + (p.y-.96)*.77
        if name == "fireplace":
            p.y *= .946/.953013
        v[:3] = p
        v[:] = [round(x,6) for x in v]
    print("Baked",name,len(triangles),size*scale)
    (BASE/(name+".json")).write_text(json.dumps(triangles))


for key, spec in MODELS.items():
    bake(key, *spec)

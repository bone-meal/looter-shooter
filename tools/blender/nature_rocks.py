# Purpose: (depth pass 2026-12-17) cuts Poly Haven's scanned CC0 rocks down to game models. Reads the raw 2k glTF
# downloads (assets/cc0/_zips/raw/models/<id>/, outside git) and writes assets/cc0/models/<id>/<id>_game.glb: every
# rock of a set kept as its own node, decimated to TRIS each (the scan's detail stays in its normal map), the 2k colour,
# normal and occlusion/roughness maps packed in. Godot makes the distance LODs on import.
# Run: python3 tools/blender/nature_rocks.py <raw models dir> <out models dir> [id ...]
# Dependencies: Blender's Python module (bpy).
import os
import sys

import bpy

IDS = ["rock_moss_set_01", "rock_moss_set_02", "boulder_01", "rock_07", "stone_01",
       "namaqualand_boulder_02", "namaqualand_boulder_05", "coast_rocks_01"]
TRIS = {"coast_rocks_01": 2200, "boulder_01": 5000, "namaqualand_boulder_02": 4500, "namaqualand_boulder_05": 4500}
DEFAULT_TRIS = 3000


def tri_count(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def cut(raw_dir, out_dir, model_id):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    src = os.path.join(raw_dir, model_id, "%s_2k.gltf" % model_id)
    bpy.ops.import_scene.gltf(filepath=src)
    want = TRIS.get(model_id, DEFAULT_TRIS)
    report = []
    for obj in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        have = tri_count(obj)
        for _ in range(4):  # a scan with open edges can stall one pass well above the target (boulder_01: 66k -> 27k)
            now = tri_count(obj)
            if now <= want * 1.05:
                break
            if _ > 0:  # merge the scan's split seams so the next pass can collapse across them
                bpy.context.view_layer.objects.active = obj
                bpy.ops.object.mode_set(mode="EDIT")
                bpy.ops.mesh.select_all(action="SELECT")
                bpy.ops.mesh.remove_doubles(threshold=0.0005)
                bpy.ops.object.mode_set(mode="OBJECT")
            mod = obj.modifiers.new("cut", "DECIMATE")
            mod.ratio = want / now
            mod.use_collapse_triangulate = True
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.modifier_apply(modifier="cut")
        report.append("%s %d -> %d" % (obj.name, have, tri_count(obj)))
    os.makedirs(os.path.join(out_dir, model_id), exist_ok=True)
    out = os.path.join(out_dir, model_id, "%s_game.glb" % model_id)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_image_format="JPEG", export_yup=True)
    print("ROCK %s: %s (%d KB)" % (model_id, ", ".join(report), os.path.getsize(out) // 1024))


if __name__ == "__main__":
    raw, out = sys.argv[1], sys.argv[2]
    for model in (sys.argv[3:] or IDS):
        cut(raw, out, model)
    print("ROCKS_DONE")

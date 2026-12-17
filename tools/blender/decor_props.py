# Purpose: (depth pass 2026-12-17, zombie-island decorations) cuts Poly Haven's CC0 prop models (crates, barrels, lanterns,
# tools, furniture, a stump, dry branches) down to game models. Reads the raw 2k glTF downloads
# (assets/cc0/_zips/raw/models/<id>/, outside git) and writes assets/cc0/models/<id>/<id>_game.glb: every object
# decimated to at most TRIS triangles and all joined into one mesh in place (the detail stays in the normal map), its maps scaled to 1024 px (props are small;
# the repo stays light). Godot makes the distance LODs on import.
# Run: python3 tools/blender/decor_props.py <raw models dir> <out models dir> [id ...]
# Dependencies: Blender's Python module (bpy).
import os
import sys

import bpy

TRIS = {"wooden_crate_01": 2000, "wooden_crate_02": 2000, "barrel_03": 1500, "wine_barrel_01": 2500,
        "wooden_barrels_01": 2500, "wooden_bucket_01": 1500, "wooden_lantern_01": 2000, "vintage_oil_lamp": 1500,
        "old_military_crate": 2500, "wooden_military_crate": 2500, "wicker_basket_02": 2500, "wooden_ladder": 1500,
        "rusted_spade_01": 800, "wooden_picnic_table": 2500, "folding_wooden_stool": 1200, "painted_wooden_chair_01": 800,
        "tree_stump_01": 3000, "dry_branches_medium_01": 3000, "wooden_axe": 600, "sledgehammer_01": 600}
MAP_PX = 1024


def tri_count(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def cut(raw_dir, out_dir, model_id):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(raw_dir, model_id, "%s_2k.gltf" % model_id))
    want = TRIS[model_id]
    report = []
    for obj in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        have = tri_count(obj)
        if have > want * 1.05:
            if obj.data.users > 1:  # (old_military_crate shares one mesh between its parts)
                obj.data = obj.data.copy()
            mod = obj.modifiers.new("cut", "DECIMATE")
            mod.ratio = want / have
            mod.use_collapse_triangulate = True
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.modifier_apply(modifier="cut")
        report.append("%s %d->%d" % (obj.name, have, tri_count(obj)))
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]  # one mesh, parts where they stand (the game reads meshes without their nodes)
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        if o.data.users > 1:
            o.data = o.data.copy()
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(parts) > 1:
        bpy.ops.object.join()
    for img in bpy.data.images:
        if img.size[0] > MAP_PX:
            img.scale(MAP_PX, MAP_PX)
    os.makedirs(os.path.join(out_dir, model_id), exist_ok=True)
    out = os.path.join(out_dir, model_id, "%s_game.glb" % model_id)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88, export_yup=True)
    print("PROP %s: %s (%d KB)" % (model_id, ", ".join(report), os.path.getsize(out) // 1024))


if __name__ == "__main__":
    raw, out = sys.argv[1], sys.argv[2]
    for model in (sys.argv[3:] or list(TRIS)):
        cut(raw, out, model)
    print("PROPS_DONE")

# Purpose: (depth pass 2026-12-17) turns Poly Haven's scanned CC0 trees and grass (every leaf and blade real
# geometry, 0.3-5 million triangles) into game models made of cut-out CARDS:
#   grass  -> assets/cc0/models/grass_cards/grass_cards_game.glb: one node per grass clump picture of the scan's own
#             atlas, each three crossed cards (6 triangles), normals pointing up so a field shades softly.
#   trees  -> assets/cc0/models/<id>/<id>_game.glb: the scanned trunk and limbs cut down to TRUNK_TRIS, the twigs
#             dropped, and the canopy as CARDS leaf-cluster cards placed where the scan's leaves are densest; the cards
#             show four clusters of the scan's own leaves rendered from outside (a 2 x 2 RGBA atlas) and carry normals
#             pointing out from the canopy's middle, so the crown is lit like a volume, not like flat planes.
# The downloaded JPEG atlases have no alpha (black background): it is rebuilt from the black.
# Run: python3 tools/blender/nature_cards.py <raw models dir> <out models dir> grass|<tree id> ...
# Dependencies: Blender's Python module (bpy), numpy, scipy, Pillow.
import math
import os
import random
import sys

import bpy
import numpy as np
from PIL import Image, ImageFilter
from scipy.cluster.vq import kmeans2

TRUNK_TRIS = 7000
CARDS = 900          # leaf clusters per tree (two crossed cards each)
SPRITE = 1024        # pixels per leaf-cluster picture (a 2048 atlas)
# (geometry pass) per tree: which of the scan's meshes to use (fir_tree_01 holds three trees side by side), which
# materials are the foliage and which are dropped
MESHES = {"fir_tree_01": [0]}
LEAF_WORDS = {"fir_tree_01": ("twig",)}
DROP_WORDS = {"fir_tree_01": ("dead",)}
TRUNK_MAP_PX = {"fir_tree_01": 1024}  # the fir's two bark sets at 2k made a 24 MB model
GRASS_RECTS = [      # the clump pictures in grass_medium_01's atlas, pixels (x0, y0, x1, y1) of 2048
    (401, 1520, 1025, 1853), (1197, 1550, 1873, 1770), (1180, 1766, 1617, 2042), (56, 1784, 413, 2042), (489, 1819, 1023, 2042)]


def alpha_from_black(src, dst, threshold=16, shrink=1):
    """An RGBA PNG of a JPEG atlas on black: alpha where any channel is above the threshold, edges pulled in."""
    im = Image.open(src).convert("RGB")
    a = np.asarray(im).max(axis=2) > threshold
    mask = Image.fromarray((a * 255).astype(np.uint8))
    for _ in range(shrink):
        mask = mask.filter(ImageFilter.MinFilter(3))
    rgba = im.copy()
    rgba.putalpha(mask)
    # bleed colour into the transparent pixels so mipmaps do not darken the edges
    base = np.asarray(im).astype(np.float32)
    blur = np.asarray(im.filter(ImageFilter.GaussianBlur(6))).astype(np.float32)
    wsum = np.asarray(mask.filter(ImageFilter.GaussianBlur(6))).astype(np.float32)[..., None] / 255.0
    fill = np.where(wsum > 0.01, blur / np.maximum(wsum, 0.01), base)
    keep = (np.asarray(mask) > 0)[..., None]
    out = np.where(keep, base, np.clip(fill, 0, 255)).astype(np.uint8)
    final = Image.fromarray(out)
    final.putalpha(mask)
    final.save(dst)
    return dst


COMP = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


class Gltf:
    """Reads a glTF's accessors straight from its .bin (memory-mapped), so a scan of several million triangles is
    never loaded whole into Blender (8 GB of memory is not enough for the jacaranda that way)."""

    def __init__(self, path):
        import json
        self.json = json.load(open(path))
        self.dir = os.path.dirname(path)
        self.bins = [np.memmap(os.path.join(self.dir, b["uri"]), dtype=np.uint8, mode="r") for b in self.json["buffers"]]

    def accessor(self, index):
        acc = self.json["accessors"][index]
        view = self.json["bufferViews"][acc["bufferView"]]
        dtype = np.dtype(COMP[acc["componentType"]])
        width = WIDTH[acc["type"]]
        start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        stride = view.get("byteStride", 0) or dtype.itemsize * width
        raw = self.bins[view["buffer"]]
        if stride == dtype.itemsize * width:
            arr = np.frombuffer(raw, dtype=dtype, count=acc["count"] * width, offset=start).reshape(acc["count"], width)
        else:
            arr = np.lib.stride_tricks.as_strided(np.frombuffer(raw, dtype=np.uint8, offset=start),
                                                  shape=(acc["count"], width * dtype.itemsize), strides=(stride, 1))
            arr = arr.copy().view(dtype).reshape(acc["count"], width)
        return arr

    def primitives(self, meshes=None):
        """(material name, primitive dict) for every primitive of every mesh (or of the meshes listed), with the node's transform applied later."""
        out = []
        for k, mesh in enumerate(self.json["meshes"]):
            if meshes is not None and k not in meshes:
                continue
            for prim in mesh["primitives"]:
                out.append((self.json["materials"][prim["material"]]["name"], prim))
        return out

    def base_colour(self, mat_name):
        """The file of a material's colour map."""
        mat = next(x for x in self.json["materials"] if x["name"] == mat_name)
        ref = mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]
        return os.path.join(self.dir, self.json["images"][self.json["textures"][ref]["source"]]["uri"])


def mesh_from_arrays(name, pos, uv, tris):
    """A Blender mesh from glTF arrays (glTF y-up -> Blender z-up, v flipped)."""
    me = bpy.data.meshes.new(name)
    verts = np.stack([pos[:, 0], -pos[:, 2], pos[:, 1]], axis=1)
    me.vertices.add(len(verts))
    me.vertices.foreach_set("co", verts.astype(np.float32).ravel())
    me.loops.add(len(tris) * 3)
    me.polygons.add(len(tris))
    me.loops.foreach_set("vertex_index", tris.astype(np.int32).ravel())
    me.polygons.foreach_set("loop_start", np.arange(0, len(tris) * 3, 3, dtype=np.int32))
    me.update()
    layer = me.uv_layers.new(name="UVMap")
    loop_uv = uv[tris.ravel()].astype(np.float32).copy()
    loop_uv[:, 1] = 1.0 - loop_uv[:, 1]
    layer.data.foreach_set("uv", loop_uv.ravel())
    return bpy.data.objects.new(name, me)


def card_material(name, png):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    bsdf = nodes["Principled BSDF"]
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(png)
    links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 0.75
    m.use_backface_culling = False  # exported as alpha BLEND; game/model_library.gd turns it into a cut-out (alpha scissor)
    return m


def export(path, objects):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_image_format="AUTO", export_yup=True)


def quad_mesh(name, quads, uvs, normals):
    """quads: list of 4 corner points; uvs: list of 4 (u, v); normals: list of 4 vectors."""
    me = bpy.data.meshes.new(name)
    verts, faces = [], []
    for q in quads:
        base = len(verts)
        verts.extend(q)
        faces.append((base, base + 1, base + 2, base + 3))
    me.from_pydata(verts, [], faces)
    uv = me.uv_layers.new(name="UVMap")
    for i, loop in enumerate(me.loops):
        uv.data[i].uv = uvs[loop.vertex_index]
    me.normals_split_custom_set_from_vertices([tuple(n) for n in normals])
    me.update()
    return bpy.data.objects.new(name, me)


def grass(raw, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    src = os.path.join(raw, "grass_medium_01", "textures", "grass_medium_01_diff_2k.jpg")
    folder = os.path.join(out, "grass_cards")
    os.makedirs(folder, exist_ok=True)
    png = alpha_from_black(src, os.path.join(folder, "grass_cards_rgba.png"), threshold=18, shrink=0)
    # only each clump's own pixels: stray pieces of the atlas inside a clump's rectangle are cut away
    from scipy import ndimage
    img = Image.open(png)
    arr = np.array(img)
    for (x0, y0, x1, y1) in GRASS_RECTS:
        a = arr[y0:y1, x0:x1, 3] > 0
        lab, count = ndimage.label(ndimage.binary_dilation(a, iterations=4))
        if count > 1:
            sizes = ndimage.sum(np.ones_like(lab), lab, index=range(1, count + 1))
            main = 1 + int(np.argmax(sizes))
            arr[y0:y1, x0:x1, 3] = np.where(lab == main, arr[y0:y1, x0:x1, 3], 0)
        # solid blocks (soil chips, swatches): a piece that fills most of its own box is no grass blade
        lab2, n2 = ndimage.label(arr[y0:y1, x0:x1, 3] > 0)
        for k, box in enumerate(ndimage.find_objects(lab2)):
            piece = lab2[box] == k + 1
            if piece.sum() > 40 and piece.mean() > 0.55:
                region = arr[y0:y1, x0:x1, 3][box]
                region[piece] = 0
        # the clump's own foot: the last rows of its rectangle hold cut stems and soil chips (they read as small squares)
        foot = int((y1 - y0) * 0.12)
        arr[y1 - foot:y1, x0:x1, 3] = 0
    Image.fromarray(arr, "RGBA").save(png)
    mat = card_material("grass_cards", png)
    objs = []
    for i, (x0, y0, x1, y1) in enumerate(GRASS_RECTS):
        w_px, h_px = x1 - x0, y1 - y0
        height = 0.55
        width = height * w_px / h_px
        u0, u1 = x0 / 2048.0, x1 / 2048.0
        v0, v1 = 1.0 - y1 / 2048.0, 1.0 - y0 / 2048.0
        sink = height * 0.12  # the cleared foot sits in the ground
        quads, uvs, normals = [], [], []
        for k in range(3):
            a = math.pi * k / 3.0
            dx, dy = math.cos(a) * width * 0.5, math.sin(a) * width * 0.5
            quads.append([(-dx, -dy, -sink), (dx, dy, -sink), (dx, dy, height - sink), (-dx, -dy, height - sink)])
            uvs.extend([(u0, v0), (u1, v0), (u1, v1), (u0, v1)])
            normals.extend([(0, 0, 1)] * 4)  # soft: lit as the ground under it
        o = quad_mesh("grass_clump_%d" % i, quads, uvs, normals)
        o.data.materials.append(mat)
        bpy.context.scene.collection.objects.link(o)
        o.location.x = i * 1.5
        objs.append(o)
    path = os.path.join(folder, "grass_cards_game.glb")
    export(path, objs)
    print("GRASS %d clumps -> %s (%d KB)" % (len(objs), path, os.path.getsize(path) // 1024))


def tri_count(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def render_sprites(leaves, centres, radius, axis_xy, png_leaf, atlas_path):
    """Four pictures of the scan's leaves round four canopy spots, seen from outside, into a 2 x 2 RGBA atlas."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.device = "CPU"
    scene.render.film_transparent = True
    scene.render.resolution_x = SPRITE
    scene.render.resolution_y = SPRITE
    scene.view_settings.view_transform = "Standard"
    # unlit leaf colour: the rendered card is lit again in the game
    emit = bpy.data.materials.new("leaf_emit")
    emit.use_nodes = True
    nt = emit.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(png_leaf)
    em = nt.nodes.new("ShaderNodeBsdfPrincipled")  # lit: leaves shade each other, the depth stays in the picture
    em.inputs["Roughness"].default_value = 0.7
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix = nt.nodes.new("ShaderNodeMixShader")
    outn = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(tex.outputs["Color"], em.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], mix.inputs["Fac"])
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], outn.inputs["Surface"])
    leaves.data.materials.clear()
    leaves.data.materials.append(emit)
    world = bpy.data.worlds.new("sprite_sky")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.82, 0.9, 1.0)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.45  # dim: the game lights the cards again
    key = bpy.data.lights.new("sprite_key", "SUN")
    key.energy = 1.3
    key_obj = bpy.data.objects.new("sprite_key", key)
    scene.collection.objects.link(key_obj)
    cam_data = bpy.data.cameras.new("sprite_cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = radius * 2.2
    cam = bpy.data.objects.new("sprite_cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    tiles = []
    for i, c in enumerate(centres):
        out_dir = np.array([c[0] - axis_xy[0], c[1] - axis_xy[1], 0.35])
        out_dir /= np.linalg.norm(out_dir)
        cam.location = tuple(np.array(c) + out_dir * radius * 6.0)
        direction = -out_dir
        cam.rotation_euler = direction_to_euler(direction)
        key_obj.rotation_euler = direction_to_euler(-out_dir + np.array([0.3, 0.2, -0.8]))  # light from above, beside the camera
        cam_data.clip_start = radius * 4.6  # only the cluster in front: leaves behind the spot are cut away
        cam_data.clip_end = radius * 7.4
        path = atlas_path + ".tile%d.png" % i
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        tiles.append(Image.open(path).convert("RGBA"))
    atlas = Image.new("RGBA", (SPRITE * 2, SPRITE * 2))
    yy, xx = np.mgrid[0:SPRITE, 0:SPRITE].astype(np.float32)
    rr = np.hypot(xx - SPRITE * 0.5, yy - SPRITE * 0.5) / (SPRITE * 0.5)
    ang = np.arctan2(yy - SPRITE * 0.5, xx - SPRITE * 0.5)
    for i, t in enumerate(tiles):
        # a ragged round edge instead of the square the camera cut: the card's outline is lost among the leaves
        rough = 0.78 + 0.1 * np.sin(ang * 7 + i) + 0.06 * np.sin(ang * 13 + 2 * i)
        keep = (rr < rough).astype(np.float32)
        arr = np.asarray(t).astype(np.float32)
        arr[..., 3] *= keep
        atlas.paste(Image.fromarray(arr.astype(np.uint8), "RGBA"), ((i % 2) * SPRITE, (i // 2) * SPRITE))
    # bleed colour under transparent pixels (mipmaps)
    arr = np.asarray(atlas).astype(np.float32)
    rgb, a = arr[..., :3], arr[..., 3:4] / 255.0
    blur_rgb = np.asarray(Image.fromarray((rgb * a).astype(np.uint8)).filter(ImageFilter.GaussianBlur(8))).astype(np.float32)
    blur_a = np.asarray(Image.fromarray((a[..., 0] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(8))).astype(np.float32)[..., None] / 255.0
    fill = blur_rgb / np.maximum(blur_a, 0.02)
    out_rgb = np.where(a > 0.5, rgb, np.clip(fill, 0, 255))
    final = Image.fromarray(np.concatenate([out_rgb, arr[..., 3:4]], axis=2).astype(np.uint8), "RGBA")
    final.save(atlas_path)
    for i in range(len(tiles)):
        os.remove(atlas_path + ".tile%d.png" % i)
    bpy.data.objects.remove(cam)
    return atlas_path


def direction_to_euler(d):
    from mathutils import Vector
    return Vector(tuple(d)).to_track_quat("-Z", "Y").to_euler()


def tree(raw, out, model_id):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    src = os.path.join(raw, model_id, "%s_2k.gltf" % model_id)
    g = Gltf(src)
    folder = os.path.join(out, model_id)
    os.makedirs(folder, exist_ok=True)
    trunk_prims, leaf_prims = [], []
    leaf_mat = None
    for mat_name, prim in g.primitives(MESHES.get(model_id)):
        low = mat_name.lower()
        if any(w in low for w in LEAF_WORDS.get(model_id, ("leaves", "leaf"))):
            leaf_prims.append(prim)
            leaf_mat = mat_name
        elif any(w in low for w in DROP_WORDS.get(model_id, ("branch", "twig"))):
            continue  # twigs are lost inside the canopy cards
        else:
            trunk_prims.append((mat_name, prim))
    # leaf faces: centre of each triangle, gathered prim by prim (memory-mapped)
    leaf_parts = []
    for prim in leaf_prims:
        pos = g.accessor(prim["attributes"]["POSITION"])
        idx = g.accessor(prim["indices"]).reshape(-1, 3)
        leaf_parts.append((pos, g.accessor(prim["attributes"]["TEXCOORD_0"]), idx))
    rng = np.random.default_rng(7)
    samples = []
    for pos, uv, idx in leaf_parts:
        pick = idx[rng.choice(len(idx), size=min(len(idx), 60000), replace=False)]
        c = (pos[pick[:, 0]] + pos[pick[:, 1]] + pos[pick[:, 2]]) / 3.0
        samples.append(np.stack([c[:, 0], -c[:, 2], c[:, 1]], axis=1))  # Blender axes
    centres = np.concatenate(samples).astype(np.float64)
    lo, hi = centres.min(axis=0), centres.max(axis=0)
    height = hi[2]
    axis_xy = ((lo[0] + hi[0]) * 0.5, (lo[1] + hi[1]) * 0.5)
    canopy_mid = np.array([axis_xy[0], axis_xy[1], (lo[2] + hi[2]) * 0.5])
    clusters, labels = kmeans2(centres, CARDS, minit="++", seed=7)
    counts = np.bincount(labels, minlength=CARDS)
    spread = np.linalg.norm(hi[:2] - lo[:2]) * 0.5
    radius = max(spread * 0.085, 0.25)
    outer = sorted(range(CARDS), key=lambda k: -np.linalg.norm(clusters[k] - canopy_mid))
    picks = [clusters[k] for k in outer[:CARDS // 3:max(1, CARDS // 12)]][:4]
    # only the leaves round the four picture spots go into Blender
    near_pos, near_uv, near_tri = [], [], []
    base = 0
    for pos, uv, idx in leaf_parts:
        c = (pos[idx[:, 0]] + pos[idx[:, 1]] + pos[idx[:, 2]]) / 3.0
        cb = np.stack([c[:, 0], -c[:, 2], c[:, 1]], axis=1)
        keep = np.zeros(len(idx), dtype=bool)
        for p in picks:
            keep |= np.linalg.norm(cb - p, axis=1) < radius * 3.0
        sel = idx[keep]
        used, inverse = np.unique(sel.ravel(), return_inverse=True)
        near_pos.append(pos[used])
        near_uv.append(uv[used])
        near_tri.append(inverse.reshape(-1, 3) + base)
        base += len(used)
    leaves = mesh_from_arrays("%s_leafpatch" % model_id, np.concatenate(near_pos), np.concatenate(near_uv), np.concatenate(near_tri))
    bpy.context.scene.collection.objects.link(leaves)
    leaf_src = g.base_colour(leaf_mat)
    cutout = leaf_src.replace("_diff_", "_alpha_")
    if os.path.exists(cutout):  # (geometry pass) the fir's needles: their own alpha map (the colour map is not on black)
        rgba_leaf = os.path.join(folder, "_leaf_rgba_tmp.png")
        im = Image.open(leaf_src).convert("RGB")
        im.putalpha(Image.open(cutout).convert("L").point(lambda v: 255 if v > 127 else 0))
        im.save(rgba_leaf)
    else:
        rgba_leaf = alpha_from_black(leaf_src, os.path.join(folder, "_leaf_rgba_tmp.png"), threshold=14, shrink=1)
    atlas = render_sprites(leaves, picks, radius, axis_xy, rgba_leaf, os.path.join(folder, "%s_leafcards.png" % model_id))
    os.remove(rgba_leaf)
    bpy.data.objects.remove(leaves)
    del leaf_parts, near_pos, near_uv, near_tri
    # the trunk and limbs: their own small glTF (the scan's trunk material and textures), cut down
    trunk_objs = []
    for mat_name, prim in trunk_prims:
        pos = g.accessor(prim["attributes"]["POSITION"])
        uv = g.accessor(prim["attributes"]["TEXCOORD_0"])
        idx = g.accessor(prim["indices"]).reshape(-1, 3)
        o = mesh_from_arrays("%s_trunk" % model_id, pos, uv, idx)
        bpy.context.scene.collection.objects.link(o)
        o.data.materials.append(trunk_material(g, mat_name))
        trunk_objs.append(o)
    trunk = trunk_objs[0]
    if len(trunk_objs) > 1:
        bpy.ops.object.select_all(action="DESELECT")
        for o in trunk_objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = trunk
        bpy.ops.object.join()
    bpy.context.view_layer.objects.active = trunk
    bpy.ops.object.shade_smooth()
    have = tri_count(trunk)
    for _ in range(3):
        now = tri_count(trunk)
        if now <= TRUNK_TRIS * 1.05:
            break
        mod = trunk.modifiers.new("cut", "DECIMATE")
        mod.ratio = TRUNK_TRIS / now
        mod.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier="cut")
    # the canopy cards
    quads, uvs, normals = [], [], []
    random.seed(11)
    for k in range(CARDS):
        if counts[k] == 0:
            continue
        c = clusters[k]
        size = radius * 2.2 * random.uniform(0.85, 1.25)
        out_dir = c - canopy_mid
        out_dir = out_dir / max(np.linalg.norm(out_dir), 1e-3)
        tile = random.randrange(4)
        tu, tv = (tile % 2) * 0.5, 0.5 - (tile // 2) * 0.5
        for cross in range(2):
            yaw = math.atan2(out_dir[1], out_dir[0]) + (math.pi * 0.5 if cross == 0 else 0.0) + random.uniform(-0.5, 0.5)
            tilt = random.uniform(-0.35, 0.35)
            right = np.array([math.cos(yaw), math.sin(yaw), 0.0])
            up = np.array([0.0, 0.0, 1.0]) * math.cos(tilt) + np.cross(right, [0, 0, 1]) * math.sin(tilt)
            h = size * 0.5
            corners = [c - right * h - up * h, c + right * h - up * h, c + right * h + up * h, c - right * h + up * h]
            quads.append([tuple(p) for p in corners])
            uvs.extend([(tu, tv), (tu + 0.5, tv), (tu + 0.5, tv + 0.5), (tu, tv + 0.5)])
            for p in corners:
                nrm = (p - canopy_mid) * np.array([1.0, 1.0, 0.6])
                nrm = nrm / max(np.linalg.norm(nrm), 1e-3)
                normals.append(tuple(nrm))
    cards = quad_mesh("%s_leaves" % model_id, quads, uvs, normals)
    cards.data.materials.append(card_material("%s_leafcards" % model_id, atlas))
    bpy.context.scene.collection.objects.link(cards)
    if model_id in TRUNK_MAP_PX:
        for img in bpy.data.images:
            if img.size[0] > TRUNK_MAP_PX[model_id] and "leafcards" not in img.name:
                img.scale(TRUNK_MAP_PX[model_id], TRUNK_MAP_PX[model_id])
    path = os.path.join(folder, "%s_game.glb" % model_id)
    export(path, [trunk, cards])
    os.remove(atlas)  # packed into the glb
    print("TREE %s: height %.1f m, trunk %d -> %d tris, %d leaf cards (%d tris), %d KB" % (
        model_id, height, have, tri_count(trunk), len(quads), len(quads) * 2, os.path.getsize(path) // 1024))


def trunk_material(g, mat_name):
    """The scan's own bark material: colour, normal and occlusion/roughness maps from its textures folder."""
    m = bpy.data.materials.new(mat_name)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    bsdf = nodes["Principled BSDF"]
    mat = next(x for x in g.json["materials"] if x["name"] == mat_name)
    def image(tex_ref):
        uri = g.json["images"][g.json["textures"][tex_ref["index"]]["source"]]["uri"]
        return bpy.data.images.load(os.path.join(g.dir, uri))
    pbr = mat.get("pbrMetallicRoughness", {})
    if "baseColorTexture" in pbr:
        t = nodes.new("ShaderNodeTexImage"); t.image = image(pbr["baseColorTexture"])
        links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    if "metallicRoughnessTexture" in pbr:
        t = nodes.new("ShaderNodeTexImage"); t.image = image(pbr["metallicRoughnessTexture"]); t.image.colorspace_settings.name = "Non-Color"
        sep = nodes.new("ShaderNodeSeparateColor")
        links.new(t.outputs["Color"], sep.inputs["Color"])
        links.new(sep.outputs[1], bsdf.inputs["Roughness"])
    if "normalTexture" in mat:
        t = nodes.new("ShaderNodeTexImage"); t.image = image(mat["normalTexture"]); t.image.colorspace_settings.name = "Non-Color"
        nm = nodes.new("ShaderNodeNormalMap")
        links.new(t.outputs["Color"], nm.inputs["Color"])
        links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Metallic"].default_value = 0.0
    return m


if __name__ == "__main__":
    raw_dir, out_dir = sys.argv[1], sys.argv[2]
    for what in sys.argv[3:]:
        if what == "grass":
            grass(raw_dir, out_dir)
        else:
            tree(raw_dir, out_dir, what)
    print("CARDS_DONE")

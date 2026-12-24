#!/usr/bin/env python3
"""
Clawmancer 12k-15k Low-Poly + 50k High-to-Low PBR Bake + Mixamo 42-Bone Pipeline
================================================================================
Runs inside Blender 4.2+ (Windows / macOS / Linux, NVIDIA GPU or CPU).

Two-stage workflow:
  1. `prep`:
     Raw 40k-50k .glb (out_raw) ->
       - Weld & clean geometry, normalize to 1.80m Mixamo height (feet at Z=0)
       - Decimate to 12k-15k tris (default 14,000) + Smart UV unwrap
       - High-to-Low Cycles bake:
           * Albedo (2048px for *_3star*, 1024px for 1star/2star; overridable)
           * Tangent-space OpenGL Normal (1024px)
           * glTF 2.0 ORM packed texture (512px: R=AO, G=Roughness, B=Metallic)
       - Export clean Mixamo-ready FBX (<work_dir>/<unit>/<unit>_for_mixamo.fbx)

  2. `merge`:
     After auto-rigging in Mixamo web (42-bone skeleton with clavicles & fingers)
     and dropping FBX clips into <work_dir>/<unit>/mixamo/:
       - skin.fbx (With Skin) + idle/walk/attack/skill/hit/death.fbx (Without Skin)
       - Merges all animations into lowercase NLA tracks (idle, walk, attack, skill, hit, death)
       - Sanitizes horizontal root drift on in-place clips (preserves death collapse)
       - Normalizes final rigged character to Clawmancer 1.00m height (feet at Z=0)
       - Rebuilds glTF 2.0 PBR material (WebP Albedo + 1K Normal + 512 ORM)
       - Exports final game-ready .glb directly to godot/assets/battle_rigged/<unit>.glb

Examples:
  blender --background --python tools/build_15k_mixamo_units.py -- prep \
      --raw-dir "C:\\Users\\cheon\\Downloads\\project\\clawmancer\\Hunyuan3D-2\\clawmancer_3d_work\\out_raw" \
      --work-dir "./mixamo_work" \
      --target-tris 14000

  blender --background --python tools/build_15k_mixamo_units.py -- merge \
      --work-dir "./mixamo_work" \
      --out-dir "./godot/assets/battle_rigged"
"""

import argparse
import glob
import math
import os
import sys
import time
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Vector

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
EXPECTED_CLIPS = ("idle", "walk", "attack", "skill", "hit", "death")
MIXAMO_UPLOAD_HEIGHT = 1.80   # Ideal humanoid height (meters) for Mixamo auto-rigger
CLAWMANCER_GAME_HEIGHT = 1.00 # Exact normalized height of godot/assets/battle_rigged/*.glb


def parse_args():
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = []

    parser = argparse.ArgumentParser(
        description="Clawmancer 12k-15k + 50k PBR Bake + Mixamo 42-bone Pipeline"
    )
    sub = parser.add_subparsers(dest="mode", required=True)

    # --- PREP ---
    p_prep = sub.add_parser("prep", help="Decimate raw 50k GLBs to 12k-15k, bake PBR, export Mixamo FBX")
    p_prep.add_argument("--raw-dir", type=str, default="", help="Folder containing *_raw.glb or *.glb files")
    p_prep.add_argument("--raw-file", type=str, default="", help="Single raw .glb file to process")
    p_prep.add_argument("--work-dir", type=str, default="./mixamo_work", help="Working folder for textures & Mixamo FBX")
    p_prep.add_argument("--target-tris", type=int, default=14000, help="Target low-poly triangle count (12000-15000 recommended)")
    p_prep.add_argument("--albedo-size", type=int, default=0, help="Force albedo resolution (0 = auto: 2048 for 3star, 1024 for others)")
    p_prep.add_argument("--albedo-3star", type=int, default=2048, help="Auto albedo size for *_3star* units")
    p_prep.add_argument("--albedo-default", type=int, default=1024, help="Auto albedo size for 1star/2star/enemy units")
    p_prep.add_argument("--normal-size", type=int, default=1024, help="Tangent-space normal map resolution")
    p_prep.add_argument("--orm-size", type=int, default=512, help="Packed ORM (AO/Roughness/Metallic) resolution")
    p_prep.add_argument("--samples", type=int, default=16, help="Cycles bake samples (16-32 recommended)")
    p_prep.add_argument("--device", type=str, default="AUTO", choices=["AUTO", "CUDA", "OPTIX", "CPU"], help="Cycles compute device")
    p_prep.add_argument("--only", type=str, default="", help="Comma-separated unit name filter (e.g. hero_tesla_archmage_3star)")
    p_prep.add_argument("--skip-existing", action="store_true", help="Skip units whose *_for_mixamo.fbx already exists")

    # --- MERGE ---
    p_merge = sub.add_parser("merge", help="Merge Mixamo 42-bone FBXs + baked PBR textures into Godot GLBs")
    p_merge.add_argument("--work-dir", type=str, default="./mixamo_work", help="Working folder created by prep")
    p_merge.add_argument("--out-dir", type=str, default="./godot/assets/battle_rigged", help="Output folder for final .glb files")
    p_merge.add_argument("--target-height", type=float, default=CLAWMANCER_GAME_HEIGHT, help="Final normalized height in meters (Clawmancer default: 1.0)")
    p_merge.add_argument("--webp-quality", type=int, default=82, help="Embedded WebP texture quality (75-88)")
    p_merge.add_argument("--only", type=str, default="", help="Comma-separated unit name filter")
    p_merge.add_argument("--keep-root-motion", action="store_true", help="Do not zero horizontal Hips XY drift on non-death clips")
    p_merge.add_argument("--no-rigid-helmet", action="store_true", help="Disable automatic rigid Head=1.0 helmet weight lock during merge")

    return parser.parse_args(argv)


# ---------------------------------------------------------------------------
# Scene & Cycles Utilities
# ---------------------------------------------------------------------------
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = 30
    scene.render.fps_base = 1.0


def configure_cycles(device_pref: str = "AUTO", samples: int = 16):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = max(4, samples)
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.use_denoising = False  # Cleaner for tangent normal / ORM bakes
    scene.cycles.max_bounces = 4
    scene.cycles.diffuse_bounces = 2
    scene.cycles.glossy_bounces = 1

    chosen_device = "CPU"
    if device_pref != "CPU":
        prefs = bpy.context.preferences.addons.get("cycles")
        if prefs is not None:
            cprefs = prefs.preferences
            backends = ["OPTIX", "CUDA"] if device_pref == "AUTO" else [device_pref]
            for backend in backends:
                try:
                    cprefs.compute_device_type = backend
                    cprefs.get_devices()
                    gpu_found = False
                    for dev in cprefs.devices:
                        if dev.type == backend:
                            dev.use = True
                            gpu_found = True
                        else:
                            dev.use = False
                    if gpu_found:
                        chosen_device = "GPU"
                        print(f"[Cycles] Using {backend} GPU acceleration")
                        break
                except Exception:
                    continue

    scene.cycles.device = chosen_device
    if chosen_device == "CPU":
        print("[Cycles] Using CPU baking")


def clean_unit_name(filepath: str) -> str:
    stem = Path(filepath).stem
    for suffix in ("_raw", "_highpoly", "_hp", "_hunyuan"):
        if stem.lower().endswith(suffix):
            stem = stem[: -len(suffix)]
            break
    return stem


def get_mesh_world_bounds(obj):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(depsgraph)
    mesh = eval_obj.to_mesh()
    try:
        mat = obj.matrix_world
        xs, ys, zs = [], [], []
        for v in mesh.vertices:
            co = mat @ v.co
            xs.append(co.x)
            ys.append(co.y)
            zs.append(co.z)
        if not xs:
            return Vector((0, 0, 0)), Vector((0, 0, 0))
        return Vector((min(xs), min(ys), min(zs))), Vector((max(xs), max(ys), max(zs)))
    finally:
        eval_obj.to_mesh_clear()


def count_tris(obj) -> int:
    depsgraph = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(depsgraph)
    mesh = eval_obj.to_mesh()
    try:
        mesh.calc_loop_triangles()
        return len(mesh.loop_triangles)
    finally:
        eval_obj.to_mesh_clear()


def import_and_join_raw_glb(glb_path: str):
    bpy.ops.import_scene.gltf(filepath=glb_path)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError(f"No mesh found in {glb_path}")

    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]

    # Bake object transforms before joining
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(meshes) > 1:
        bpy.ops.object.join()

    obj = bpy.context.view_layer.objects.active
    obj.name = "HighPoly"

    # Remove non-mesh empties/cameras/lights
    for o in list(bpy.context.scene.objects):
        if o != obj:
            bpy.data.objects.remove(o, do_unlink=True)

    # Weld split vertices so decimation never tears seams/holes
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()

    # Normalize to MIXAMO_UPLOAD_HEIGHT, centered X/Y, feet at Z=0
    bmin, bmax = get_mesh_world_bounds(obj)
    height = max(1e-5, bmax.z - bmin.z)
    scale = MIXAMO_UPLOAD_HEIGHT / height
    cx = 0.5 * (bmin.x + bmax.x)
    cy = 0.5 * (bmin.y + bmax.y)
    for v in obj.data.vertices:
        v.co.x = (v.co.x - cx) * scale
        v.co.y = (v.co.y - cy) * scale
        v.co.z = (v.co.z - bmin.z) * scale
    obj.data.update()
    return obj


def ensure_bake_image(name: str, width: int, height: int, colorspace: str = "sRGB"):
    img = bpy.data.images.new(name=name, width=width, height=height, alpha=False, float_buffer=False)
    img.colorspace_settings.name = colorspace
    return img


def setup_bake_target_material(low_obj, target_img):
    low_obj.data.materials.clear()
    mat = bpy.data.materials.new(name="BakeTargetMat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = target_img
    tex.select = True
    nt.nodes.active = tex
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    low_obj.data.materials.append(mat)
    return mat, tex


def bake_pass(high_obj, low_obj, pass_type: str, target_img, margin: int = 8):
    setup_bake_target_material(low_obj, target_img)
    bpy.ops.object.select_all(action="DESELECT")
    high_obj.select_set(True)
    low_obj.select_set(True)
    bpy.context.view_layer.objects.active = low_obj

    scene = bpy.context.scene
    bk = scene.render.bake
    bk.use_selected_to_active = True
    bk.use_cage = False
    bk.cage_extrusion = 0.035
    bk.max_ray_distance = 0.09
    bk.margin = margin
    bk.margin_type = "EXTEND"

    if pass_type == "ALBEDO_EMIT":
        # Temporarily route each HighPoly material's Base Color into Emission
        # so Metallic=1.0 materials (common in glTF defaults) never bake black.
        saved_links = []
        for mat in high_obj.data.materials:
            if not mat or not mat.use_nodes:
                continue
            nt = mat.node_tree
            out_node = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None)
            bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if not out_node or not bsdf:
                continue
            orig_surf_links = [(l.from_socket, l.to_socket) for l in out_node.inputs["Surface"].links]
            emit = nt.nodes.new("ShaderNodeEmission")
            bc_in = bsdf.inputs.get("Base Color")
            if bc_in and bc_in.is_linked:
                nt.links.new(bc_in.links[0].from_socket, emit.inputs["Color"])
            elif bc_in:
                emit.inputs["Color"].default_value = bc_in.default_value
            for l in list(out_node.inputs["Surface"].links):
                nt.links.remove(l)
            nt.links.new(emit.outputs["Emission"], out_node.inputs["Surface"])
            saved_links.append((nt, out_node, emit, orig_surf_links))
        try:
            bpy.ops.object.bake(type="EMIT")
        finally:
            for nt, out_node, emit, orig_surf_links in saved_links:
                for l in list(out_node.inputs["Surface"].links):
                    nt.links.remove(l)
                for frm, to in orig_surf_links:
                    nt.links.new(frm, to)
                nt.nodes.remove(emit)
    elif pass_type == "NORMAL":
        bk.normal_space = "TANGENT"
        bk.normal_r = "POS_X"
        bk.normal_g = "POS_Y"  # OpenGL +Y for glTF / Godot
        bk.normal_b = "POS_Z"
        bpy.ops.object.bake(type="NORMAL")
    elif pass_type == "AO":
        bpy.ops.object.bake(type="AO")
    elif pass_type == "ROUGHNESS":
        bpy.ops.object.bake(type="ROUGHNESS")
    else:
        raise ValueError(f"Unsupported bake pass: {pass_type}")


def get_source_metallic_scalar(high_obj) -> float:
    for mat in high_obj.data.materials:
        if mat and mat.use_nodes:
            for node in mat.node_tree.nodes:
                if node.type == "BSDF_PRINCIPLED":
                    m_in = node.inputs.get("Metallic")
                    if m_in is not None and not m_in.is_linked:
                        val = float(m_in.default_value)
                        # glTF 2.0 defaults omitted metallicFactor to 1.0 (untextured chrome);
                        # treat uniform >=0.99 as missing metallic data -> realistic 0.12 base.
                        return 0.12 if val >= 0.99 else val
    return 0.12


def pack_orm_image(ao_img, rough_img, metallic_scalar: float, orm_path: str):
    """Packs R=AO, G=Roughness, B=Metallic into a 512x512 glTF 2.0 ORM PNG."""
    w, h = ao_img.size
    ao_px = np.array(ao_img.pixels[:], dtype=np.float32).reshape((h, w, 4))
    rg_px = np.array(rough_img.pixels[:], dtype=np.float32).reshape((h, w, 4))

    ao_ch = np.clip(ao_px[:, :, 0], 0.0, 1.0)
    # Slightly lift AO floor so crevices look crisp rather than crushed black in WebGL2
    ao_ch = np.clip(0.18 + 0.82 * ao_ch, 0.0, 1.0)

    # Clamp roughness into a realistic PBR range (raw Hunyuan often defaults to 0.90 matte)
    rough_ch = np.clip(rg_px[:, :, 0], 0.28, 0.88)
    metal_ch = np.full((h, w), np.clip(metallic_scalar, 0.0, 1.0), dtype=np.float32)
    alpha_ch = np.ones((h, w), dtype=np.float32)

    orm = np.stack([ao_ch, rough_ch, metal_ch, alpha_ch], axis=-1).ravel()
    orm_img = ensure_bake_image("ORM_Packed", w, h, colorspace="Non-Color")
    orm_img.pixels.foreach_set(orm)
    orm_img.filepath_raw = orm_path
    orm_img.file_format = "PNG"
    orm_img.save()
    return orm_img


def get_or_create_gltf_settings_group():
    """Creates the standard 'glTF Material Output' node group recognized by Blender's glTF 2.0 exporter."""
    group_name = "glTF Material Output"
    if group_name in bpy.data.node_groups:
        return bpy.data.node_groups[group_name]
    ng = bpy.data.node_groups.new(group_name, "ShaderNodeTree")
    ng.interface.new_socket(name="Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
    return ng


def build_pbr_gltf_material(mat_name: str, albedo_path: str, normal_path: str, orm_path: str):
    mat = bpy.data.materials.new(name=mat_name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (500, 0)

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (180, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    # 1. Albedo (sRGB)
    if os.path.isfile(albedo_path):
        tex_alb = nt.nodes.new("ShaderNodeTexImage")
        tex_alb.location = (-420, 260)
        tex_alb.image = bpy.data.images.load(albedo_path, check_existing=True)
        tex_alb.image.colorspace_settings.name = "sRGB"
        nt.links.new(tex_alb.outputs["Color"], bsdf.inputs["Base Color"])

    # 2. Normal (Non-Color, Tangent Space)
    if os.path.isfile(normal_path):
        tex_nrm = nt.nodes.new("ShaderNodeTexImage")
        tex_nrm.location = (-420, -260)
        tex_nrm.image = bpy.data.images.load(normal_path, check_existing=True)
        tex_nrm.image.colorspace_settings.name = "Non-Color"

        nrm_map = nt.nodes.new("ShaderNodeNormalMap")
        nrm_map.location = (-120, -260)
        nrm_map.inputs["Strength"].default_value = 1.0
        nt.links.new(tex_nrm.outputs["Color"], nrm_map.inputs["Color"])
        nt.links.new(nrm_map.outputs["Normal"], bsdf.inputs["Normal"])

    # 3. ORM (Non-Color: R=AO, G=Roughness, B=Metallic)
    if os.path.isfile(orm_path):
        tex_orm = nt.nodes.new("ShaderNodeTexImage")
        tex_orm.location = (-420, 0)
        tex_orm.image = bpy.data.images.load(orm_path, check_existing=True)
        tex_orm.image.colorspace_settings.name = "Non-Color"

        sep = nt.nodes.new("ShaderNodeSeparateColor")
        sep.location = (-140, 0)
        nt.links.new(tex_orm.outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
        nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])

        gltf_out = nt.nodes.new("ShaderNodeGroup")
        gltf_out.node_tree = get_or_create_gltf_settings_group()
        gltf_out.location = (180, -320)
        nt.links.new(sep.outputs["Red"], gltf_out.inputs["Occlusion"])

    return mat


# ---------------------------------------------------------------------------
# Stage 1: PREP (Raw 50k -> 12k-15k + Bake Albedo/Normal/ORM + Mixamo FBX)
# ---------------------------------------------------------------------------
def process_prep_unit(raw_glb: str, args):
    t0 = time.time()
    unit_name = clean_unit_name(raw_glb)
    unit_dir = Path(args.work_dir) / unit_name
    tex_dir = unit_dir / "textures"
    mixamo_dir = unit_dir / "mixamo"
    fbx_out = unit_dir / f"{unit_name}_for_mixamo.fbx"

    if args.skip_existing and fbx_out.is_file():
        print(f"[SKIP] {unit_name} already prepped: {fbx_out}")
        return

    tex_dir.mkdir(parents=True, exist_ok=True)
    mixamo_dir.mkdir(parents=True, exist_ok=True)

    if args.albedo_size > 0:
        albedo_res = args.albedo_size
    elif "_3star" in unit_name.lower():
        albedo_res = args.albedo_3star
    else:
        albedo_res = args.albedo_default

    print(f"\n=== [PREP] {unit_name} ===")
    print(f"  Source  : {raw_glb}")
    print(f"  Spec    : target={args.target_tris} tris | Albedo={albedo_res} | Normal={args.normal_size} | ORM={args.orm_size}")

    reset_scene()
    configure_cycles(args.device, args.samples)

    high_obj = import_and_join_raw_glb(raw_glb)
    high_tris = count_tris(high_obj)
    metallic_scalar = get_source_metallic_scalar(high_obj)
    print(f"  HighPoly: {high_tris:,} tris (normalized to {MIXAMO_UPLOAD_HEIGHT:.2f}m)")

    # Duplicate HighPoly -> LowPoly
    low_obj = high_obj.copy()
    low_obj.data = high_obj.data.copy()
    low_obj.name = unit_name
    bpy.context.collection.objects.link(low_obj)

    bpy.ops.object.select_all(action="DESELECT")
    low_obj.select_set(True)
    bpy.context.view_layer.objects.active = low_obj

    if high_tris > args.target_tris:
        ratio = max(0.02, min(1.0, args.target_tris / float(high_tris)))
        dec = low_obj.modifiers.new(name="Decimate", type="DECIMATE")
        dec.decimate_type = "COLLAPSE"
        dec.ratio = ratio
        dec.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=dec.name)

    # Smooth shading so tangent-space normal map renders seamlessly
    bpy.ops.object.shade_smooth()
    low_tris = count_tris(low_obj)
    print(f"  LowPoly : {low_tris:,} tris")

    # Clean Smart UV Project on LowPoly
    while low_obj.data.uv_layers:
        low_obj.data.uv_layers.remove(low_obj.data.uv_layers[0])
    low_obj.data.uv_layers.new(name="UVMap")

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(
        angle_limit=math.radians(66.0),
        margin_method="SCALED",
        island_margin=0.004,
        area_weight=0.0,
        correct_aspect=True,
        scale_to_bounds=False,
    )
    bpy.ops.object.mode_set(mode="OBJECT")

    # Bake 1: Albedo
    albedo_path = str((tex_dir / "albedo.png").resolve())
    alb_img = ensure_bake_image("BakeAlbedo", albedo_res, albedo_res, colorspace="sRGB")
    bake_pass(high_obj, low_obj, "ALBEDO_EMIT", alb_img, margin=8)
    alb_img.filepath_raw = albedo_path
    alb_img.file_format = "PNG"
    alb_img.save()
    print(f"  Baked   : albedo.png ({albedo_res}x{albedo_res})")

    # Bake 2: Normal
    normal_path = str((tex_dir / "normal.png").resolve())
    nrm_img = ensure_bake_image("BakeNormal", args.normal_size, args.normal_size, colorspace="Non-Color")
    bake_pass(high_obj, low_obj, "NORMAL", nrm_img, margin=8)
    nrm_img.filepath_raw = normal_path
    nrm_img.file_format = "PNG"
    nrm_img.save()
    print(f"  Baked   : normal.png ({args.normal_size}x{args.normal_size})")

    # Bake 3: ORM (AO + Roughness + Metallic)
    orm_path = str((tex_dir / "orm.png").resolve())
    ao_img = ensure_bake_image("BakeAO", args.orm_size, args.orm_size, colorspace="Non-Color")
    bake_pass(high_obj, low_obj, "AO", ao_img, margin=4)
    rough_img = ensure_bake_image("BakeRough", args.orm_size, args.orm_size, colorspace="Non-Color")
    bake_pass(high_obj, low_obj, "ROUGHNESS", rough_img, margin=4)
    pack_orm_image(ao_img, rough_img, metallic_scalar, orm_path)
    print(f"  Baked   : orm.png ({args.orm_size}x{args.orm_size}, R=AO G=Rough B=Metal)")

    # Assign clean PBR material to LowPoly & export lightweight FBX for Mixamo web
    low_obj.data.materials.clear()
    low_obj.data.materials.append(build_pbr_gltf_material(f"{unit_name}_Mat", albedo_path, normal_path, orm_path))

    bpy.ops.object.select_all(action="DESELECT")
    low_obj.select_set(True)
    bpy.context.view_layer.objects.active = low_obj

    bpy.ops.export_scene.fbx(
        filepath=str(fbx_out.resolve()),
        use_selection=True,
        object_types={"MESH"},
        use_mesh_modifiers=True,
        mesh_smooth_type="FACE",
        path_mode="AUTO",
        embed_textures=False,
        axis_forward="-Z",
        axis_up="Y",
    )

    # Drop a helpful reminder inside mixamo/ folder
    readme = mixamo_dir / "README_MIXAMO_FILES.txt"
    if not readme.exists():
        readme.write_text(
            f"Upload ../{unit_name}_for_mixamo.fbx to https://www.mixamo.com\n"
            "1. Auto-Rig with 42-bone Standard Skeleton (clavicles & fingers).\n"
            "2. Download 1st clip WITH SKIN (FBX Binary, 30fps, Keyframe Reduction: none) -> save as skin.fbx (or idle.fbx)\n"
            "3. Download animations WITHOUT SKIN (In Place ON for walk) -> save in this folder as:\n"
            "   idle.fbx, walk.fbx, attack.fbx, skill.fbx, hit.fbx, death.fbx\n"
            "4. Run: run_15k_mixamo_pipeline.bat merge\n",
            encoding="utf-8",
        )

    fbx_kb = fbx_out.stat().st_size / 1024.0
    print(f"  Exported: {fbx_out} ({fbx_kb:.1f} KB) in {time.time() - t0:.1f}s")


# ---------------------------------------------------------------------------
# Stage 2: MERGE (Mixamo 42-bone FBXs + Baked PBR -> Final Godot GLB)
# ---------------------------------------------------------------------------
def sanitize_action_root_motion(action, is_death: bool):
    """Zeros horizontal XY Hips translation drift on in-place clips while preserving vertical bob and death collapse."""
    if is_death or action is None:
        return
    for fc in action.fcurves:
        dp = fc.data_path.lower()
        if "hips" in dp and dp.endswith(".location"):
            # Mixamo FBX Hips location: index 0 (X) and index 2 (Z in Mixamo / Y in Blender)
            # Zero horizontal drift relative to frame 0; keep vertical bounce intact.
            if fc.array_index in (0, 2) and len(fc.keyframe_points) > 0:
                base_val = fc.keyframe_points[0].co[1]
                for kp in fc.keyframe_points:
                    kp.co[1] = base_val
                    kp.handle_left[1] = base_val
                    kp.handle_right[1] = base_val


def normalize_rig_height(arm_obj, mesh_objs, target_height: float):
    """Scales the entire Mixamo rig + mesh to exact Clawmancer game height (1.0m, feet at Z=0)."""
    min_z = 1e9
    max_z = -1e9
    min_x, max_x = 1e9, -1e9
    min_y, max_y = 1e9, -1e9
    for m in mesh_objs:
        bmin, bmax = get_mesh_world_bounds(m)
        min_x = min(min_x, bmin.x)
        max_x = max(max_x, bmax.x)
        min_y = min(min_y, bmin.y)
        max_y = max(max_y, bmax.y)
        min_z = min(min_z, bmin.z)
        max_z = max(max_z, bmax.z)

    cur_h = max(1e-5, max_z - min_z)
    scale_factor = target_height / cur_h
    arm_obj.scale = (
        arm_obj.scale.x * scale_factor,
        arm_obj.scale.y * scale_factor,
        arm_obj.scale.z * scale_factor,
    )
    bpy.context.view_layer.update()

    # Re-measure after scaling to seat feet cleanly at Z=0
    min_z2 = 1e9
    for m in mesh_objs:
        bmin, _ = get_mesh_world_bounds(m)
        min_z2 = min(min_z2, bmin.z)
    arm_obj.location.z -= min_z2
    bpy.context.view_layer.update()


def find_clip_fbx(mixamo_dir: Path, clip_name: str):
    for f in mixamo_dir.iterdir():
        if f.suffix.lower() == ".fbx" and f.stem.lower() == clip_name.lower():
            return f
    return None



# ---------------------------------------------------------------------------
# Rigid Helmet / Head Weight Lock (Zero Visor/Face Stretching on Mixamo Rigs)
# ---------------------------------------------------------------------------
HELMETED_UNITS = {
    "hero_warrior",
    "hero_sentinel_2star",
    "hero_sentinel_3star",
    "hero_paladin_2star",
    "hero_paladin_3star",
    "hero_cavalry",
    "hero_lancer_knight_2star",
    "hero_lancer_knight_3star",
    "hero_clockwork_rider_2star",
    "hero_clockwork_rider_3star",
    "hero_dragoon_2star",
    "hero_dragoon_3star",
    "hero_spearman",
    "hero_blademaster_2star",
    "hero_blademaster_3star",
    "hero_berserker_2star",
    "hero_berserker_3star",
    "hero_assassin_2star",
    "hero_assassin_3star",
    "boss_red_stamp",
    "boss_shred_roller",
    "enemy_collector",
    "enemy_screw",
    "enemy_vac",
}


def _find_bone(bones, exact_suffixes, exclude_substrs=()):
    """Find a Mixamo or standard bone by case-insensitive suffix match."""
    for b in bones:
        nl = b.name.lower()
        if any(ex in nl for ex in exclude_substrs):
            continue
        for suf in exact_suffixes:
            if nl == suf or nl.endswith(":" + suf) or nl.endswith("_" + suf) or nl.endswith("." + suf):
                return b
    return None


def enforce_rigid_helmet_weights(arm_obj, mesh_objs, unit_name: str):
    """
    Eliminate Mixamo visor/helmet stretching by locking helmet/head vertices to
    100% rigid Head weight (1.0) and stripping Neck/Spine2/Shoulder/Arm bleed.

    - Helmeted units (HELMETED_UNITS): cut line drops to the collar seam
      (neck_z + 20% of neck->head span) so low visors & chin guards stay 100%
      rigid while shoulder pauldrons outside the horizontal head cylinder stay
      untouched.
    - Non-helmeted units: rigid upper head/hat above head_z + arm-bleed cleanup
      with a smooth neck collar transition.
    """
    bones = arm_obj.data.bones
    head_bone = _find_bone(bones, ("head",), exclude_substrs=("end", "top"))
    neck_bone = _find_bone(bones, ("neck",))
    if head_bone is None:
        print(f"  [RIGID-HELM] Skip {unit_name}: Head bone not found.")
        return

    l_arm = _find_bone(bones, ("leftarm", "upper_arm.l", "arm.l"))
    r_arm = _find_bone(bones, ("rightarm", "upper_arm.r", "arm.r"))
    l_sh = _find_bone(bones, ("leftshoulder", "shoulder.l"))
    r_sh = _find_bone(bones, ("rightshoulder", "shoulder.r"))

    arm_mw = arm_obj.matrix_world
    head_pos = arm_mw @ head_bone.head_local
    head_tail = arm_mw @ head_bone.tail_local
    neck_pos = (arm_mw @ neck_bone.head_local) if neck_bone else Vector((head_pos.x, head_pos.y, head_pos.z - 0.08))

    # Determine horizontal shoulder half-width to strictly protect shoulder pauldrons
    if l_arm and r_arm:
        la_p = arm_mw @ l_arm.head_local
        ra_p = arm_mw @ r_arm.head_local
        shoulder_half_x = 0.5 * (abs(la_p.x - head_pos.x) + abs(ra_p.x - head_pos.x))
    elif l_sh and r_sh:
        ls_p = arm_mw @ l_sh.tail_local
        rs_p = arm_mw @ r_sh.tail_local
        shoulder_half_x = 0.5 * (abs(ls_p.x - head_pos.x) + abs(rs_p.x - head_pos.x))
    else:
        shoulder_half_x = 0.16

    neck_span = max(0.03, head_pos.z - neck_pos.z)
    head_len = max(0.08, head_tail.z - head_pos.z)
    is_helmeted = unit_name.lower() in HELMETED_UNITS

    # Helmeted units: rigid cut starts right above the chestplate collar seam
    # Non-helmeted units: rigid cut starts near the jawline, smooth collar below
    if is_helmeted:
        rigid_z = neck_pos.z + neck_span * 0.20
        collar_low_z = neck_pos.z - neck_span * 0.15
        xy_limit = max(0.06, shoulder_half_x * 0.82)
        crest_z = head_pos.z + head_len * 0.35
    else:
        rigid_z = head_pos.z + neck_span * 0.05
        collar_low_z = neck_pos.z - neck_span * 0.10
        xy_limit = max(0.06, shoulder_half_x * 0.80)
        crest_z = head_pos.z + head_len * 0.45

    head_vg_name = head_bone.name
    neck_vg_name = neck_bone.name if neck_bone else None
    arm_group_keywords = ("arm", "hand", "shoulder", "clavicle", "weapon_grip")

    rigid_count = 0
    collar_count = 0

    for m in mesh_objs:
        vg_head = m.vertex_groups.get(head_vg_name)
        if vg_head is None:
            vg_head = m.vertex_groups.new(name=head_vg_name)
        head_gid = vg_head.index

        neck_gid = m.vertex_groups[neck_vg_name].index if (neck_vg_name and neck_vg_name in m.vertex_groups) else -1
        arm_gids = {
            vg.index for vg in m.vertex_groups
            if any(kw in vg.name.lower() for kw in arm_group_keywords)
        }
        all_vgs = list(m.vertex_groups)
        mw = m.matrix_world

        for v in m.data.vertices:
            wp = mw @ v.co
            dx = wp.x - head_pos.x
            dy = wp.y - head_pos.y
            dist_xy = math.hypot(dx, dy)

            # Check if vertex is predominantly arm/shoulder weighted (pauldron guard)
            arm_w = sum(g.weight for g in v.groups if g.group in arm_gids)

            # Zone A: 100% Rigid Helmet / Head / Plume / Crest
            in_helmet_core = (wp.z >= rigid_z and dist_xy <= xy_limit and arm_w < 0.55)
            in_high_crest = (wp.z >= crest_z and dist_xy <= xy_limit * 1.45 and arm_w < 0.45)

            if in_helmet_core or in_high_crest:
                for vg in all_vgs:
                    if vg.index != head_gid:
                        vg.remove([v.index])
                vg_head.add([v.index], 1.0, "REPLACE")
                rigid_count += 1

            # Zone B: Thin collar seam transition (strip arm/shoulder bleed, blend cleanly)
            elif collar_low_z <= wp.z < rigid_z and dist_xy <= xy_limit * 0.92 and arm_w < 0.50:
                span = max(1e-5, rigid_z - collar_low_z)
                t = max(0.0, min(1.0, (wp.z - collar_low_z) / span))
                s = t * t * (3.0 - 2.0 * t)

                rem = {}
                for g in v.groups:
                    if g.weight > 0.0 and g.group != head_gid and g.group not in arm_gids:
                        rem[g.group] = rem.get(g.group, 0.0) + g.weight
                rem_sum = sum(rem.values())

                for vg in all_vgs:
                    vg.remove([v.index])

                if rem_sum > 1e-6:
                    for gid, w in rem.items():
                        m.vertex_groups[gid].add([v.index], (w / rem_sum) * (1.0 - s), "REPLACE")
                elif neck_gid >= 0:
                    m.vertex_groups[neck_gid].add([v.index], 1.0 - s, "REPLACE")
                vg_head.add([v.index], s, "REPLACE")
                collar_count += 1

    mode_tag = "HELMET-RIGID" if is_helmeted else "HEAD-CLEAN"
    print(f"  [{mode_tag}] {unit_name}: locked {rigid_count} verts -> {head_vg_name}=1.0 (collar={collar_count}, xy_lim={xy_limit:.3f}m)")


def process_merge_unit(unit_dir: Path, args):
    t0 = time.time()
    unit_name = unit_dir.name
    tex_dir = unit_dir / "textures"
    mixamo_dir = unit_dir / "mixamo"
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    out_glb = out_dir / f"{unit_name}.glb"

    if not mixamo_dir.is_dir():
        return

    fbx_files = sorted([f for f in mixamo_dir.iterdir() if f.suffix.lower() == ".fbx"])
    if not fbx_files:
        print(f"[SKIP] {unit_name}: no .fbx files in {mixamo_dir}")
        return

    # Locate base skinned FBX (prefer skin.fbx -> idle.fbx -> first fbx)
    base_fbx = find_clip_fbx(mixamo_dir, "skin") or find_clip_fbx(mixamo_dir, "idle") or fbx_files[0]
    print(f"\n=== [MERGE] {unit_name} ===")
    print(f"  Base Skin: {base_fbx.name}")

    reset_scene()
    bpy.ops.import_scene.fbx(
        filepath=str(base_fbx.resolve()),
        automatic_bone_orientation=False,
        ignore_leaf_bones=True,
        use_anim=True,
    )

    arm_objs = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    mesh_objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not arm_objs or not mesh_objs:
        raise RuntimeError(f"{base_fbx} must be exported WITH SKIN from Mixamo (missing Armature or Mesh).")

    main_arm = arm_objs[0]
    main_arm.name = "Armature"
    bone_count = len(main_arm.data.bones)
    print(f"  Skeleton : {bone_count} bones")

    # Clear initial active action on main_arm; we will push every clip cleanly as NLA tracks
    collected_actions = {}
    if base_fbx.stem.lower() in EXPECTED_CLIPS and main_arm.animation_data and main_arm.animation_data.action:
        act = main_arm.animation_data.action
        act.name = base_fbx.stem.lower()
        collected_actions[act.name] = act
    if main_arm.animation_data:
        main_arm.animation_data.action = None

    # Import remaining clip FBXs
    for clip_name in EXPECTED_CLIPS:
        if clip_name in collected_actions:
            continue
        clip_fbx = find_clip_fbx(mixamo_dir, clip_name)
        if clip_fbx is None:
            continue

        before_objs = set(bpy.context.scene.objects)
        before_acts = set(bpy.data.actions)
        bpy.ops.import_scene.fbx(
            filepath=str(clip_fbx.resolve()),
            automatic_bone_orientation=False,
            ignore_leaf_bones=True,
            use_anim=True,
        )
        new_objs = [o for o in bpy.context.scene.objects if o not in before_objs]
        new_acts = [a for a in bpy.data.actions if a not in before_acts]

        chosen_act = None
        for o in new_objs:
            if o.type == "ARMATURE" and o.animation_data and o.animation_data.action:
                chosen_act = o.animation_data.action
                break
        if chosen_act is None and new_acts:
            chosen_act = new_acts[0]

        if chosen_act is not None:
            chosen_act.name = clip_name
            chosen_act.use_fake_user = True
            collected_actions[clip_name] = chosen_act

        # Clean up temporary imported objects
        for o in new_objs:
            bpy.data.objects.remove(o, do_unlink=True)

    if not collected_actions:
        print(f"  [WARN] No named clips found in {mixamo_dir} (expected: {', '.join(EXPECTED_CLIPS)})")

    # Push all collected actions into NLA tracks on main_arm
    if main_arm.animation_data is None:
        main_arm.animation_data_create()
    for track in list(main_arm.animation_data.nla_tracks):
        main_arm.animation_data.nla_tracks.remove(track)

    for clip_name, act in collected_actions.items():
        if not args.keep_root_motion:
            sanitize_action_root_motion(act, is_death=(clip_name == "death"))
        f_start = int(round(act.frame_range[0]))
        track = main_arm.animation_data.nla_tracks.new()
        track.name = clip_name
        strip = track.strips.new(name=clip_name, start=f_start, action=act)
        strip.name = clip_name
        track.mute = False

    # Normalize scale to Clawmancer 1.00m height
    normalize_rig_height(main_arm, mesh_objs, args.target_height)

    # Enforce 100% rigid Head=1.0 weights on helmeted units (zero Mixamo visor stretching)
    if not args.no_rigid_helmet:
        enforce_rigid_helmet_weights(main_arm, mesh_objs, unit_name)

    # Re-apply baked PBR textures (Albedo + 1K Normal + 512 ORM)
    albedo_path = str((tex_dir / "albedo.png").resolve())
    normal_path = str((tex_dir / "normal.png").resolve())
    orm_path = str((tex_dir / "orm.png").resolve())
    pbr_mat = build_pbr_gltf_material(f"{unit_name}_PBR", albedo_path, normal_path, orm_path)
    total_tris = 0
    for m in mesh_objs:
        m.data.materials.clear()
        m.data.materials.append(pbr_mat)
        total_tris += count_tris(m)

    # Export final GLB with WebP compression
    bpy.ops.object.select_all(action="DESELECT")
    main_arm.select_set(True)
    for m in mesh_objs:
        m.select_set(True)
    bpy.context.view_layer.objects.active = main_arm

    bpy.ops.export_scene.gltf(
        filepath=str(out_glb.resolve()),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_texcoords=True,
        export_normals=True,
        export_tangents=True,
        export_materials="EXPORT",
        export_image_format="WEBP",
        export_image_quality=args.webp_quality,
        export_skins=True,
        export_all_influences=False,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_nla_strips=True,
        export_force_sampling=True,
        export_optimize_animation_size=True,
    )

    glb_kb = out_glb.stat().st_size / 1024.0
    print(f"  QA Result: {total_tris:,} tris | {bone_count} bones | clips={list(collected_actions.keys())} | {glb_kb:.1f} KB")
    print(f"  Exported : {out_glb} in {time.time() - t0:.1f}s")


# ---------------------------------------------------------------------------
# Entrypoint
# ---------------------------------------------------------------------------
def main():
    args = parse_args()
    only_filter = {s.strip().lower() for s in args.only.split(",") if s.strip()} if args.only else set()

    if args.mode == "prep":
        files = []
        if args.raw_file:
            files = [args.raw_file]
        elif args.raw_dir:
            files = sorted(glob.glob(os.path.join(args.raw_dir, "*.glb")))
        else:
            raise SystemExit("ERROR: Provide --raw-dir or --raw-file for prep mode.")

        if only_filter:
            files = [f for f in files if clean_unit_name(f).lower() in only_filter]

        if not files:
            raise SystemExit("ERROR: No matching .glb files found.")

        print(f"[PREP] Found {len(files)} raw model(s).")
        for f in files:
            process_prep_unit(f, args)
        print("\n[DONE] Prep complete. Upload *_for_mixamo.fbx files to Mixamo web.")

    elif args.mode == "merge":
        work_root = Path(args.work_dir)
        if not work_root.is_dir():
            raise SystemExit(f"ERROR: work-dir not found: {work_root}")
        unit_dirs = sorted([d for d in work_root.iterdir() if d.is_dir()])
        if only_filter:
            unit_dirs = [d for d in unit_dirs if d.name.lower() in only_filter]

        for ud in unit_dirs:
            process_merge_unit(ud, args)
        print("\n[DONE] Merge complete.")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""
Clawmancer Local Weapon 2D-to-3D Pipeline (Hunyuan3D-2.1 / 2.0 + Auto-Split + Normalize)

Reads the 24 studio-rendered weapon references in docs/concept_art/weapons_2d/{2star,3star}/,
splits paired images (weapon+shield / bow+quiver) into separate weapon & offhand PNG cutouts,
removes the flat #E0DED9 background to centered 1024x1024 RGBA, runs local Hunyuan3D GPU inference
(or accepts manual Tripo/Meshy/Hunyuan web GLBs), optionally normalizes scale & grip origin
with Blender 4.2+, and outputs a manifest ready for clawmancer_weapon_tuner.html and Godot.

Usage examples:
  # Dry-run: split & cutout all 24 weapon PNGs to ./out/cutouts/ and inspect manifest
  python tools/weapon_pipeline/build_weapons_local.py --dry-run

  # Local GPU (24GB+ VRAM: Hunyuan3D-2.1 native 2K PBR) - single hero branch
  python tools/weapon_pipeline/build_weapons_local.py --only paladin --version 2.1 --low-vram

  # Local GPU (8-12GB VRAM: Hunyuan3D-2.0) - all 24 weapons
  python tools/weapon_pipeline/build_weapons_local.py --all --version 2.0 --low-vram

  # Normalize a manually downloaded GLB (from Tripo/Meshy/Hunyuan web UI) and copy to Godot
  python tools/weapon_pipeline/build_weapons_local.py --only paladin --slot weapon \
    --from-glb ./downloaded_paladin_sword.glb --normalize-blender --install-godot
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parents[2]
WEAPON_ART_DIR = REPO_ROOT / "docs" / "concept_art" / "weapons_2d"
GODOT_WEAPON_DIR = REPO_ROOT / "godot" / "assets" / "battle_weapons"

# Exact mapping of all 24 weapons (12x 2star + 12x 3star)
# paired=True splits left (weapon) and right (offhand) along the vertical whitespace gap.
WEAPON_MANIFEST: list[dict[str, Any]] = [
    # ★2 전직 (12)
    {"id": "paladin", "tier": 2, "base": "hero_warrior", "name_ko": "수호기사", "file": "2star/01_paladin_sword_shield.png", "paired": True, "weapon_glb": "weapon_t2_paladin_sword", "offhand_glb": "weapon_t2_paladin_shield", "weapon_origin": "grip", "offhand_origin": "center"},
    {"id": "berserker", "tier": 2, "base": "hero_warrior", "name_ko": "광전사", "file": "2star/02_berserker_greataxe.png", "paired": False, "weapon_glb": "weapon_t2_berserker_axe", "offhand_glb": "", "weapon_origin": "grip"},
    {"id": "dragoon", "tier": 2, "base": "hero_spearman", "name_ko": "장창병", "file": "2star/03_dragoon_halberd.png", "paired": False, "weapon_glb": "weapon_t2_dragoon_spear", "offhand_glb": "", "weapon_origin": "center"},
    {"id": "sentinel", "tier": 2, "base": "hero_spearman", "name_ko": "방진병", "file": "2star/04_sentinel_spear_shield.png", "paired": True, "weapon_glb": "weapon_t2_sentinel_spear", "offhand_glb": "weapon_t2_sentinel_shield", "weapon_origin": "center", "offhand_origin": "center"},
    {"id": "lancer_knight", "tier": 2, "base": "hero_cavalry", "name_ko": "심판자", "file": "2star/05_lancer_knight_mace.png", "paired": False, "weapon_glb": "weapon_t2_lancer_mace", "offhand_glb": "", "weapon_origin": "grip"},
    {"id": "clockwork_rider", "tier": 2, "base": "hero_cavalry", "name_ko": "지휘관", "file": "2star/06_clockwork_rider_mace_shield.png", "paired": True, "weapon_glb": "weapon_t2_commander_mace", "offhand_glb": "weapon_t2_commander_shield", "weapon_origin": "grip", "offhand_origin": "center"},
    {"id": "assassin", "tier": 2, "base": "hero_duelist", "name_ko": "암살자", "file": "2star/07_assassin_dagger.png", "paired": False, "weapon_glb": "weapon_t2_assassin_dagger", "offhand_glb": "", "weapon_origin": "grip"},
    {"id": "blademaster", "tier": 2, "base": "hero_duelist", "name_ko": "검성", "file": "2star/08_blademaster_rapier.png", "paired": False, "weapon_glb": "weapon_t2_blademaster_rapier", "offhand_glb": "", "weapon_origin": "grip"},
    {"id": "marksman", "tier": 2, "base": "hero_archer", "name_ko": "명사수", "file": "2star/09_marksman_bow_quiver.png", "paired": True, "weapon_glb": "weapon_t2_marksman_bow", "offhand_glb": "weapon_t2_marksman_quiver", "weapon_origin": "center", "offhand_origin": "center"},
    {"id": "storm_ranger", "tier": 2, "base": "hero_archer", "name_ko": "속사수", "file": "2star/10_storm_ranger_bow_quiver.png", "paired": True, "weapon_glb": "weapon_t2_storm_bow", "offhand_glb": "weapon_t2_storm_quiver", "weapon_origin": "center", "offhand_origin": "center"},
    {"id": "pyromancer", "tier": 2, "base": "hero_mage", "name_ko": "대마도사", "file": "2star/11_pyromancer_staff.png", "paired": False, "weapon_glb": "weapon_t2_pyromancer_staff", "offhand_glb": "", "weapon_origin": "center"},
    {"id": "tesla_archmage", "tier": 2, "base": "hero_mage", "name_ko": "비전 마도사", "file": "2star/12_tesla_archmage_staff.png", "paired": False, "weapon_glb": "weapon_t2_arcane_staff", "offhand_glb": "", "weapon_origin": "center"},
    # ★3 최종형 (12)
    {"id": "immortal_shield", "tier": 3, "branch_of": "paladin", "base": "hero_warrior", "name_ko": "불멸의 방패", "file": "3star/01_immortal_shield_sword_shield.png", "paired": True, "weapon_glb": "weapon_t3_immortal_sword", "offhand_glb": "weapon_t3_immortal_shield", "weapon_origin": "grip", "offhand_origin": "center"},
    {"id": "blood_warrior", "tier": 3, "branch_of": "berserker", "base": "hero_warrior", "name_ko": "혈전사", "file": "3star/02_blood_warrior_greataxe.png", "paired": False, "weapon_glb": "weapon_t3_blood_axe", "offhand_glb": "", "weapon_origin": "grip"},
    {"id": "piercing_lancer", "tier": 3, "branch_of": "dragoon", "base": "hero_spearman", "name_ko": "관통창성", "file": "3star/03_piercing_lancer_spear.png", "paired": False, "weapon_glb": "weapon_t3_piercing_spear", "offhand_glb": "", "weapon_origin": "center"},
    {"id": "iron_bulwark", "tier": 3, "branch_of": "sentinel", "base": "hero_spearman", "name_ko": "강철 성벽", "file": "3star/04_iron_bulwark_spear_shield.png", "paired": True, "weapon_glb": "weapon_t3_bulwark_spear", "offhand_glb": "weapon_t3_bulwark_shield", "weapon_origin": "center", "offhand_origin": "center"},
    {"id": "executioner", "tier": 3, "branch_of": "lancer_knight", "base": "hero_cavalry", "name_ko": "처형자", "file": "3star/05_executioner_mace.png", "paired": False, "weapon_glb": "weapon_t3_executioner_mace", "offhand_glb": "", "weapon_origin": "grip"},
    {"id": "holy_monarch", "tier": 3, "branch_of": "clockwork_rider", "base": "hero_cavalry", "name_ko": "성군", "file": "3star/06_holy_monarch_scepter_shield.png", "paired": True, "weapon_glb": "weapon_t3_monarch_scepter", "offhand_glb": "weapon_t3_monarch_shield", "weapon_origin": "grip", "offhand_origin": "center"},
    {"id": "shadow_lord", "tier": 3, "branch_of": "assassin", "base": "hero_duelist", "name_ko": "그림자 군주", "file": "3star/07_shadow_lord_dirk.png", "paired": False, "weapon_glb": "weapon_t3_shadow_dirk", "offhand_glb": "", "weapon_origin": "grip"},
    {"id": "peerless_blademaster", "tier": 3, "branch_of": "blademaster", "base": "hero_duelist", "name_ko": "무쌍 검성", "file": "3star/08_peerless_blademaster_rapier.png", "paired": False, "weapon_glb": "weapon_t3_peerless_rapier", "offhand_glb": "", "weapon_origin": "grip"},
    {"id": "divine_archer", "tier": 3, "branch_of": "marksman", "base": "hero_archer", "name_ko": "신궁", "file": "3star/09_divine_archer_bow_quiver.png", "paired": True, "weapon_glb": "weapon_t3_divine_bow", "offhand_glb": "weapon_t3_divine_quiver", "weapon_origin": "center", "offhand_origin": "center"},
    {"id": "meteor_bow", "tier": 3, "branch_of": "storm_ranger", "base": "hero_archer", "name_ko": "유성궁", "file": "3star/10_meteor_bow_set.png", "paired": True, "weapon_glb": "weapon_t3_meteor_bow", "offhand_glb": "weapon_t3_meteor_quiver", "weapon_origin": "center", "offhand_origin": "center"},
    {"id": "grand_sage", "tier": 3, "branch_of": "pyromancer", "base": "hero_mage", "name_ko": "현자", "file": "3star/11_grand_sage_staff.png", "paired": False, "weapon_glb": "weapon_t3_sage_staff", "offhand_glb": "", "weapon_origin": "center"},
    {"id": "archmage", "tier": 3, "branch_of": "tesla_archmage", "base": "hero_mage", "name_ko": "아크메이지", "file": "3star/12_archmage_staff.png", "paired": False, "weapon_glb": "weapon_t3_archmage_staff", "offhand_glb": "", "weapon_origin": "center"},
]


def detect_blender(explicit: str | None) -> str | None:
    if explicit and os.path.isfile(explicit):
        return explicit
    found = shutil.which("blender")
    if found:
        return found
    for c in [
        os.path.expanduser("~/.local/blender-4.2/blender"),
        "/Applications/Blender.app/Contents/MacOS/Blender",
        r"C:\Program Files\Blender Foundation\Blender 4.2\blender.exe",
    ]:
        if os.path.isfile(c):
            return c
    return None


def cutout_flat_bg_to_rgba(img, bg_tol: int = 24, size: int = 1024):
    """Remove flat studio background (#E0DED9 or sampled corner color) and center in 1024x1024 RGBA."""
    import numpy as np
    from PIL import Image

    arr = np.array(img.convert("RGB"), dtype=np.int16)
    h, w, _ = arr.shape
    corners = np.vstack([
        arr[0:12, 0:12].reshape(-1, 3),
        arr[0:12, w - 12:w].reshape(-1, 3),
        arr[h - 12:h, 0:12].reshape(-1, 3),
        arr[h - 12:h, w - 12:w].reshape(-1, 3),
    ])
    bg_rgb = np.median(corners, axis=0)
    dist = np.linalg.norm(arr - bg_rgb[None, None, :], axis=2)
    mask = (dist > bg_tol).astype(np.uint8) * 255

    # Ignore tiny watermark star in bottom-right corner if present
    mask[int(h * 0.90):h, int(w * 0.90):w] = 0

    ys, xs = np.where(mask > 0)
    if len(xs) == 0:
        raise RuntimeError("No foreground pixels detected after background removal.")
    x0, x1 = int(xs.min()), int(xs.max())
    y0, y1 = int(ys.min()), int(ys.max())
    crop_rgb = arr[y0:y1 + 1, x0:x1 + 1].astype(np.uint8)
    crop_a = mask[y0:y1 + 1, x0:x1 + 1]
    rgba = Image.fromarray(np.dstack([crop_rgb, crop_a]), mode="RGBA")

    # Fit inside size * 0.84 keeping aspect ratio
    max_side = int(size * 0.84)
    scale = min(max_side / max(1, rgba.width), max_side / max(1, rgba.height))
    nw = max(1, int(round(rgba.width * scale)))
    nh = max(1, int(round(rgba.height * scale)))
    rgba = rgba.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(rgba, ((size - nw) // 2, (size - nh) // 2), rgba)
    return canvas


def split_paired_image(img_path: Path, bg_tol: int = 24) -> tuple[Any, Any]:
    """Split a side-by-side weapon + offhand image along its vertical whitespace valley."""
    import numpy as np
    from PIL import Image

    img = Image.open(img_path).convert("RGB")
    arr = np.array(img, dtype=np.int16)
    h, w, _ = arr.shape
    corners = np.vstack([
        arr[0:12, 0:12].reshape(-1, 3),
        arr[0:12, w - 12:w].reshape(-1, 3),
    ])
    bg_rgb = np.median(corners, axis=0)
    fg = (np.linalg.norm(arr - bg_rgb[None, None, :], axis=2) > bg_tol).astype(np.int32)
    fg[int(h * 0.90):h, int(w * 0.90):w] = 0

    col_sum = fg.sum(axis=0)
    search_l, search_r = int(w * 0.30), int(w * 0.70)
    split_x = search_l + int(np.argmin(col_sum[search_l:search_r]))
    left = img.crop((0, 0, split_x, h))
    right = img.crop((split_x, 0, w, h))
    return left, right


def prepare_cutouts(entry: dict[str, Any], out_dir: Path, bg_tol: int) -> dict[str, Path]:
    from PIL import Image

    src = WEAPON_ART_DIR / entry["file"]
    if not src.exists():
        raise FileNotFoundError(f"Weapon reference not found: {src}")
    cut_dir = out_dir / "cutouts"
    cut_dir.mkdir(parents=True, exist_ok=True)
    result: dict[str, Path] = {}
    if entry["paired"]:
        left_img, right_img = split_paired_image(src, bg_tol=bg_tol)
        wp = cut_dir / f"{entry['weapon_glb']}.png"
        op = cut_dir / f"{entry['offhand_glb']}.png"
        cutout_flat_bg_to_rgba(left_img, bg_tol=bg_tol).save(wp)
        cutout_flat_bg_to_rgba(right_img, bg_tol=bg_tol).save(op)
        result["weapon"] = wp
        result["offhand"] = op
    else:
        img = Image.open(src).convert("RGB")
        wp = cut_dir / f"{entry['weapon_glb']}.png"
        cutout_flat_bg_to_rgba(img, bg_tol=bg_tol).save(wp)
        result["weapon"] = wp
    return result


def run_hunyuan_local(cutout_png: Path, out_glb: Path, version: str, low_vram: bool) -> None:
    """Invoke local Hunyuan3D-2.1 (24GB+ PBR) or 2.0 (8-12GB low-VRAM)."""
    runner = Path.home() / ".local" / "share" / "hunyuan3d"
    # Defer to user's installed hy3dgen python package
    code = f"""
import torch
from PIL import Image
image = Image.open({str(cutout_png)!r}).convert('RGBA')
if {version!r} == '2.1':
    from hy3dshape.pipelines import Hunyuan3DDiTFlowMatchingPipeline
    from hy3dpaint.textureGenPipeline import Hunyuan3DPaintPipeline
    pipe_s = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained('tencent/Hunyuan3D-2.1')
    mesh = pipe_s(image=image, num_inference_steps=30, octree_resolution=256)[0]
    if {low_vram!r}:
        del pipe_s
        torch.cuda.empty_cache()
    pipe_t = Hunyuan3DPaintPipeline.from_pretrained('tencent/Hunyuan3D-2.1')
    mesh = pipe_t(mesh, image=image)
    mesh.export({str(out_glb)!r})
else:
    from hy3dgen.shapegen import Hunyuan3DDiTFlowMatchingPipeline
    from hy3dgen.texgen import Hunyuan3DPaintPipeline
    pipe_s = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained('tencent/Hunyuan3D-2')
    mesh = pipe_s(image=image, num_inference_steps=25, octree_resolution=256)[0]
    if {low_vram!r}:
        del pipe_s
        torch.cuda.empty_cache()
    pipe_t = Hunyuan3DPaintPipeline.from_pretrained('tencent/Hunyuan3D-2')
    mesh = pipe_t(mesh, image=image)
    mesh.export({str(out_glb)!r})
"""
    print(f"[GPU {version}] {cutout_png.name} -> {out_glb.name} (low_vram={low_vram})")
    subprocess.run([sys.executable, "-c", code], check=True)


def normalize_glb_blender(src_glb: Path, dst_glb: Path, blender_bin: str, origin_mode: str = "grip", target_tris: int = 3200, tex_size: int = 512) -> None:
    """Normalize weapon GLB to 1.0m longest axis, origin at grip (20% height) or center, WebP/JPEG compact."""
    origin_frac = 0.20 if origin_mode == "grip" else 0.50
    script = f"""
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath={str(src_glb)!r})

meshes = [o for o in bpy.data.objects if o.type == 'MESH']
if not meshes:
    raise RuntimeError('No meshes found in GLB')

# Join into single mesh for clean normalization
bpy.ops.object.select_all(action='DESELECT')
for m in meshes:
    m.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
obj = bpy.context.view_layer.objects.active

# Weld & decimate cleanly
n_tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
if n_tris > {target_tris}:
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=0.0005)
    bpy.ops.object.mode_set(mode='OBJECT')
    mod = obj.modifiers.new(name='Dec', type='DECIMATE')
    mod.decimate_type = 'COLLAPSE'
    mod.ratio = float({target_tris}) / float(n_tris)
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=0)
    bpy.ops.object.modifier_apply(modifier=mod.name)

# Downscale oversized textures
for img in bpy.data.images:
    if img.size[0] > {tex_size} or img.size[1] > {tex_size}:
        img.scale({tex_size}, {tex_size})
        img.pack()

# Measure world bbox and normalize longest axis to 1.0m
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
corners = [Vector(c) for c in obj.bound_box]
xs = [c.x for c in corners]
ys = [c.y for c in corners]
zs = [c.z for c in corners]
size = Vector((max(xs)-min(xs), max(ys)-min(ys), max(zs)-min(zs)))
longest = max(size.x, size.y, size.z, 1e-5)
scale_f = 1.0 / longest
pivot = Vector(((min(xs)+max(xs))*0.5, (min(ys)+max(ys))*0.5, min(zs) + size.z * {origin_frac}))

for v in obj.data.vertices:
    v.co = (v.co - pivot) * scale_f
obj.data.update()

bpy.ops.export_scene.gltf(
    filepath={str(dst_glb)!r},
    export_format='GLB',
    export_image_format='WEBP',
    export_webp_fallback=False,
    export_tangents=False,
    export_vertex_color='NONE',
    export_draco_mesh_compression_enable=False,
)
"""
    with tempfile.NamedTemporaryFile("w", suffix=".py", delete=False, encoding="utf-8") as tf:
        tf.write(script)
        sp = tf.name
    try:
        res = subprocess.run([blender_bin, "--background", "--python", sp], capture_output=True, text=True)
        if res.returncode != 0 or not dst_glb.exists():
            raise RuntimeError(f"Blender normalize failed:\n{res.stderr[-1200:]}")
    finally:
        if os.path.exists(sp):
            os.unlink(sp)


def main() -> None:
    parser = argparse.ArgumentParser(description="Clawmancer Local Weapon 2D-to-3D Pipeline")
    parser.add_argument("--only", type=str, default="", help="Single branch ID (e.g. paladin, meteor_bow)")
    parser.add_argument("--all", action="store_true", help="Process all 24 weapon sets")
    parser.add_argument("--slot", choices=["weapon", "offhand"], default="weapon", help="Used with --from-glb")
    parser.add_argument("--from-glb", type=Path, default=None, help="Normalize an existing manually-generated GLB")
    parser.add_argument("--out", type=Path, default=REPO_ROOT / "tools" / "weapon_pipeline" / "out", help="Output directory")
    parser.add_argument("--version", choices=["2.0", "2.1"], default="2.0", help="Local Hunyuan3D version (default: 2.0 for 8-12GB VRAM)")
    parser.add_argument("--low-vram", action="store_true", help="Unload shape model before paint model")
    parser.add_argument("--bg-tol", type=int, default=24, help="Background color distance tolerance for #E0DED9 removal")
    parser.add_argument("--normalize-blender", action="store_true", help="Run Blender 1.0m + grip/center normalization")
    parser.add_argument("--install-godot", action="store_true", help="Copy final normalized GLBs into godot/assets/battle_weapons/")
    parser.add_argument("--blender", type=str, default=None, help="Explicit path to Blender binary")
    parser.add_argument("--dry-run", action="store_true", help="Only split & generate 1024x1024 RGBA cutouts and manifest.json")
    parser.add_argument("--skip-existing", action="store_true", help="Skip slots whose final GLB already exists")
    args = parser.parse_args()

    if not args.only and not args.all and not args.from_glb:
        parser.error("Pass --only <id>, --all, or --dry-run --all")

    selected = WEAPON_MANIFEST
    if args.only:
        selected = [w for w in WEAPON_MANIFEST if w["id"] == args.only]
        if not selected:
            raise SystemExit(f"Unknown weapon id: {args.only}. Valid: {[w['id'] for w in WEAPON_MANIFEST]}")

    args.out.mkdir(parents=True, exist_ok=True)
    raw_dir = args.out / "raw_glb"
    final_dir = args.out / "final_glb"
    raw_dir.mkdir(exist_ok=True)
    final_dir.mkdir(exist_ok=True)

    blender_bin = detect_blender(args.blender) if args.normalize_blender else None
    if args.normalize_blender and not blender_bin:
        raise SystemExit("Blender not found. Install Blender 4.2+ or pass --blender /path/to/blender.")

    # Direct single-GLB normalize mode (browser Tripo/Meshy/Hunyuan web output)
    if args.from_glb:
        if len(selected) != 1:
            raise SystemExit("--from-glb requires --only <id>")
        entry = selected[0]
        glb_name = entry["weapon_glb"] if args.slot == "weapon" else entry["offhand_glb"]
        if not glb_name:
            raise SystemExit(f"{entry['id']} has no {args.slot} slot")
        dst = final_dir / f"{glb_name}.glb"
        origin_mode = entry.get(f"{args.slot}_origin", "center")
        if args.normalize_blender:
            normalize_glb_blender(args.from_glb.resolve(), dst, blender_bin, origin_mode=origin_mode)
        else:
            shutil.copy2(args.from_glb, dst)
        print(f"Ready: {dst}")
        if args.install_godot:
            gdst = GODOT_WEAPON_DIR / dst.name
            shutil.copy2(dst, gdst)
            print(f"Installed to Godot: {gdst}")
        return

    summary = []
    for entry in selected:
        cutouts = prepare_cutouts(entry, args.out, bg_tol=args.bg_tol)
        rec = {
            "id": entry["id"],
            "name_ko": entry["name_ko"],
            "tier": entry["tier"],
            "base": entry["base"],
            "cutouts": {k: str(v.relative_to(REPO_ROOT)) for k, v in cutouts.items()},
            "glbs": {},
        }
        if not args.dry_run:
            for slot_key, png_path in cutouts.items():
                glb_name = entry[f"{slot_key}_glb"]
                raw_glb = raw_dir / f"{glb_name}.glb"
                final_glb = final_dir / f"{glb_name}.glb"
                if args.skip_existing and final_glb.exists():
                    print(f"[SKIP] {final_glb.name} already exists")
                else:
                    run_hunyuan_local(png_path, raw_glb, version=args.version, low_vram=args.low_vram)
                    if args.normalize_blender:
                        origin_mode = entry.get(f"{slot_key}_origin", "center")
                        normalize_glb_blender(raw_glb, final_glb, blender_bin, origin_mode=origin_mode)
                    else:
                        shutil.copy2(raw_glb, final_glb)
                if args.install_godot:
                    shutil.copy2(final_glb, GODOT_WEAPON_DIR / final_glb.name)
                rec["glbs"][slot_key] = str(final_glb.relative_to(REPO_ROOT))
        summary.append(rec)
        print(f"[OK] {entry['id']} ({entry['name_ko']}) -> {list(cutouts.keys())}")

    manifest_path = args.out / "manifest.json"
    manifest_path.write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Wrote {manifest_path} ({len(summary)} entries)")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""
Lossy-compress embedded opaque PNG textures inside GLB files to JPEG (quality 86)
while preserving exact glTF 2.0 bufferViews, alignment, and any transparent PNGs.
Reduces stage_modular/*.glb from ~25.4 MiB to ~4 MiB for <36.5 MiB Web PCK compliance.
"""
import io
import json
import os
import struct
import glob
from PIL import Image


def compress_glb(path: str, quality: int = 86, max_dim: int = 1024) -> tuple[int, int]:
    orig_size = os.path.getsize(path)
    with open(path, "rb") as f:
        data = f.read()

    magic, version, length = struct.unpack_from("<III", data, 0)
    assert magic == 0x46546C67 and version == 2, f"Invalid GLB: {path}"

    # Chunk 0: JSON
    json_len, json_type = struct.unpack_from("<II", data, 12)
    assert json_type == 0x4E4F534A
    gltf = json.loads(data[20 : 20 + json_len].decode("utf-8"))

    # Chunk 1: BIN
    bin_off = 20 + json_len
    bin_len, bin_type = struct.unpack_from("<II", data, bin_off)
    assert bin_type == 0x004E4942
    bin_data = data[bin_off + 8 : bin_off + 8 + bin_len]

    images = gltf.get("images", [])
    bvs = gltf.get("bufferViews", [])
    if not images:
        return orig_size, orig_size

    # Collect ALL image indices per bufferView (handles shared baseColor/emissive images!)
    img_bv_map: dict[int, list[int]] = {}
    for idx, img_info in enumerate(images):
        bv_idx = img_info.get("bufferView")
        if bv_idx is not None:
            img_bv_map.setdefault(bv_idx, []).append(idx)

    # Rebuild BIN chunk keeping all non-image bufferViews intact, replacing opaque PNG image bufferViews with JPEG
    new_bin = bytearray()
    for bv_idx, bv in enumerate(bvs):
        off = bv.get("byteOffset", 0)
        blen = bv["byteLength"]
        raw = bin_data[off : off + blen]

        if bv_idx in img_bv_map:
            idx_list = img_bv_map[bv_idx]
            mimes = {images[i].get("mimeType", "") for i in idx_list}
            if "image/png" in mimes and raw[:4] == b"\x89PNG":
                im = Image.open(io.BytesIO(raw))
                has_alpha = False
                if im.mode in ("RGBA", "LA") or (im.mode == "P" and "transparency" in im.info):
                    rgba = im.convert("RGBA")
                    extrema = rgba.getextrema()[3]
                    has_alpha = extrema[0] < 250
                if not has_alpha:
                    rgb = im.convert("RGB")
                    if max(rgb.size) > max_dim:
                        rgb.thumbnail((max_dim, max_dim), Image.LANCZOS)
                    out_buf = io.BytesIO()
                    rgb.save(out_buf, format="JPEG", quality=quality, optimize=True)
                    cand = out_buf.getvalue()
                    if len(cand) < len(raw):
                        raw = cand
                        for i in idx_list:
                            images[i]["mimeType"] = "image/jpeg"
            elif raw[:2] == b"\xff\xd8":
                for i in idx_list:
                    images[i]["mimeType"] = "image/jpeg"

        # 4-byte align each bufferView
        while len(new_bin) % 4 != 0:
            new_bin.append(0)
        bv["byteOffset"] = len(new_bin)
        bv["byteLength"] = len(raw)
        new_bin.extend(raw)

    while len(new_bin) % 4 != 0:
        new_bin.append(0)

    if "buffers" in gltf and len(gltf["buffers"]) > 0:
        gltf["buffers"][0]["byteLength"] = len(new_bin)

    new_json = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(new_json) % 4 != 0:
        new_json += b" "

    total_len = 12 + 8 + len(new_json) + 8 + len(new_bin)
    out = bytearray()
    out.extend(struct.pack("<III", 0x46546C67, 2, total_len))
    out.extend(struct.pack("<II", len(new_json), 0x4E4F534A))
    out.extend(new_json)
    out.extend(struct.pack("<II", len(new_bin), 0x004E4942))
    out.extend(new_bin)

    with open(path, "wb") as f:
        f.write(out)
    return orig_size, len(out)


if __name__ == "__main__":
    total_before = 0
    total_after = 0
    for p in sorted(glob.glob("godot/assets/stage_modular/*.glb")):
        b, a = compress_glb(p, quality=86, max_dim=1024)
        total_before += b
        total_after += a
        print(f"{os.path.basename(p):30s} {b/1024:7.1f} KiB -> {a/1024:6.1f} KiB ({100.0*(1.0 - a/b):4.1f}% saved)")
    print(f"TOTAL stage_modular: {total_before/1024/1024:.2f} MiB -> {total_after/1024/1024:.2f} MiB")
    wb, wa = 0, 0
    for p in sorted(glob.glob("godot/assets/battle_weapons/*.glb")):
        b, a = compress_glb(p, quality=84, max_dim=512)
        wb += b
        wa += a
        print(f"{os.path.basename(p):30s} {b/1024:7.1f} KiB -> {a/1024:6.1f} KiB ({100.0*(1.0 - a/b):4.1f}% saved)")
    if wb > 0:
        print(f"TOTAL battle_weapons: {wb/1024/1024:.2f} MiB -> {wa/1024/1024:.2f} MiB")

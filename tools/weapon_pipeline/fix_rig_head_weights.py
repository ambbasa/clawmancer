#!/usr/bin/env python3
"""
Clean upper_arm/forearm/hand skinning weight bleed off head/helmet/hat/face vertices
across all 37 rigged unit GLBs in godot/assets/battle_rigged/*.glb.

Patches JOINTS_0 (uint8) and WEIGHTS_0 (float32) strictly in-place inside the GLB
BIN chunk, preserving 100% of geometry, UVs, WebP textures, materials, and all 6
AnimationPlayer clips.
"""

from __future__ import annotations

import argparse
import glob
import json
import struct
from pathlib import Path

import numpy as np

REPO_ROOT = Path(__file__).resolve().parents[2]
RIGGED_DIR = REPO_ROOT / "godot" / "assets" / "battle_rigged"
ARM_BONE_NAMES = (
    "upper_arm.L", "upper_arm.R",
    "forearm.L", "forearm.R",
    "hand.L", "hand.R",
    "weapon_grip.L", "weapon_grip.R",
)


def read_glb_chunks(path: Path) -> tuple[dict, bytearray, bytes]:
    raw = path.read_bytes()
    magic, version, total_len = struct.unpack_from("<4sII", raw, 0)
    if magic != b"glTF" or version != 2:
        raise ValueError(f"Unsupported GLB header in {path}: magic={magic!r}, version={version}")
    j_len, j_type = struct.unpack_from("<I4s", raw, 12)
    if j_type != b"JSON":
        raise ValueError(f"Expected JSON chunk first in {path}")
    json_bytes = raw[20 : 20 + j_len]
    gltf = json.loads(json_bytes.decode("utf-8"))
    b_off = 20 + j_len
    b_len, b_type = struct.unpack_from("<I4s", raw, b_off)
    if b_type != b"BIN\x00":
        raise ValueError(f"Expected BIN chunk second in {path}")
    bin_data = bytearray(raw[b_off + 8 : b_off + 8 + b_len])
    return gltf, bin_data, json_bytes


def write_glb_chunks(path: Path, json_bytes: bytes, bin_data: bytearray) -> None:
    assert len(json_bytes) % 4 == 0, "JSON chunk must stay 4-byte aligned"
    while len(bin_data) % 4 != 0:
        bin_data.append(0)
    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_data)
    out = (
        struct.pack("<4sII", b"glTF", 2, total_len)
        + struct.pack("<I4s", len(json_bytes), b"JSON")
        + json_bytes
        + struct.pack("<I4s", len(bin_data), b"BIN\x00")
        + bytes(bin_data)
    )
    path.write_bytes(out)


def accessor_view(gltf: dict, bin_data: bytearray, idx: int) -> tuple[np.ndarray, int, int]:
    acc = gltf["accessors"][idx]
    bv = gltf["bufferViews"][acc["bufferView"]]
    if bv.get("byteStride") is not None:
        raise ValueError(f"Interleaved bufferView byteStride not supported (accessor {idx})")
    ct_map = {
        5120: np.int8,
        5121: np.uint8,
        5122: np.int16,
        5123: np.uint16,
        5125: np.uint32,
        5126: np.float32,
    }
    cnt_map = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
    dt = np.dtype(ct_map[acc["componentType"]])
    nc = cnt_map[acc["type"]]
    off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    nbytes = acc["count"] * nc * dt.itemsize
    arr = np.frombuffer(bin_data, dtype=dt, count=acc["count"] * nc, offset=off).copy()
    arr = arr.reshape(acc["count"], nc) if nc > 1 else arr
    return arr, off, nbytes


def count_face_arm_bleed(pos: np.ndarray, j0: np.ndarray, w0: np.ndarray, ny: float, uax: float, ual: int, uar: int) -> int:
    fm = (pos[:, 1] > ny + 0.025) & (np.abs(pos[:, 0]) < uax * 0.85)
    if not fm.any():
        return 0
    aw = (np.where(j0[fm] == ual, w0[fm], 0.0) + np.where(j0[fm] == uar, w0[fm], 0.0)).sum(axis=1)
    return int((aw > 0.01).sum())


def fix_glb_head_weights(path: Path, dry_run: bool = False) -> dict:
    gltf, bin_data, json_bytes = read_glb_chunks(path)
    nodes = gltf.get("nodes", [])
    skins = gltf.get("skins", [])
    if not skins:
        raise ValueError(f"No skin found in {path}")
    skin = skins[0]
    joints = skin["joints"]
    jnames = [nodes[j].get("name", "") for j in joints]

    ibm, _, _ = accessor_view(gltf, bin_data, skin["inverseBindMatrices"])
    ibm = ibm.reshape(-1, 4, 4)
    jpos = {nm: np.linalg.inv(ibm[i].T)[:3, 3] for i, nm in enumerate(jnames)}

    ny = float(jpos["neck"][1])
    hy = float(jpos["head"][1])
    uax = 0.5 * (abs(float(jpos["upper_arm.L"][0])) + abs(float(jpos["upper_arm.R"][0])))

    head_idx = jnames.index("head")
    neck_idx = jnames.index("neck") if "neck" in jnames else jnames.index("chest")
    ual_idx = jnames.index("upper_arm.L")
    uar_idx = jnames.index("upper_arm.R")
    arm_indices = {jnames.index(n) for n in ARM_BONE_NAMES if n in jnames}

    zone_a_total = 0
    zone_b_total = 0
    bleed_before = 0
    bleed_after = 0
    max_sum_err = 0.0
    n_verts_total = 0
    n_joints = len(joints)

    for mesh in gltf.get("meshes", []):
        for prim in mesh.get("primitives", []):
            attrs = prim.get("attributes", {})
            if "JOINTS_0" not in attrs or "WEIGHTS_0" not in attrs:
                continue
            ja = gltf["accessors"][attrs["JOINTS_0"]]
            wa = gltf["accessors"][attrs["WEIGHTS_0"]]
            if ja["componentType"] != 5121 or wa["componentType"] != 5126:
                raise ValueError(
                    f"Unexpected skin attribute types in {path}: "
                    f"JOINTS_0={ja['componentType']}, WEIGHTS_0={wa['componentType']}"
                )

            pos, _, _ = accessor_view(gltf, bin_data, attrs["POSITION"])
            j0, j_off, j_nbytes = accessor_view(gltf, bin_data, attrs["JOINTS_0"])
            w0, w_off, w_nbytes = accessor_view(gltf, bin_data, attrs["WEIGHTS_0"])
            n_verts_total += len(pos)
            bleed_before += count_face_arm_bleed(pos, j0, w0, ny, uax, ual_idx, uar_idx)

            for i in range(len(pos)):
                x = float(pos[i, 0])
                y = float(pos[i, 1])
                ax = abs(x)

                # Zone A: Rigid Head / Helmet / Hat / Plume / Wings / Crown
                if (y >= ny + 0.025 and ax < uax * 0.92) or (y >= hy + 0.065):
                    j0[i] = [head_idx, 0, 0, 0]
                    w0[i] = [1.0, 0.0, 0.0, 0.0]
                    zone_a_total += 1
                # Zone B: Neck Collar Smooth Transition
                elif (ny - 0.018 <= y < ny + 0.025) and (ax < uax * 0.88):
                    t = max(0.0, min(1.0, (y - (ny - 0.018)) / 0.043))
                    s = t * t * (3.0 - 2.0 * t)
                    rem: dict[int, float] = {}
                    for k in range(4):
                        ji = int(j0[i, k])
                        wi = float(w0[i, k])
                        if wi > 0.0 and ji != head_idx and ji not in arm_indices:
                            rem[ji] = rem.get(ji, 0.0) + wi
                    rem_sum = sum(rem.values())
                    if rem_sum > 1e-6:
                        new_w: dict[int, float] = {ji: (wi / rem_sum) * (1.0 - s) for ji, wi in rem.items()}
                    else:
                        new_w = {neck_idx: 1.0 - s}
                    new_w[head_idx] = new_w.get(head_idx, 0.0) + s
                    top4 = sorted(new_w.items(), key=lambda kv: -kv[1])[:4]
                    top4_sum = sum(v for _, v in top4)
                    if top4_sum <= 1e-6:
                        j0[i] = [head_idx, 0, 0, 0]
                        w0[i] = [1.0, 0.0, 0.0, 0.0]
                    else:
                        out_j = [0, 0, 0, 0]
                        out_w = [0.0, 0.0, 0.0, 0.0]
                        for k, (ji, wi) in enumerate(top4):
                            out_j[k] = ji
                            out_w[k] = wi / top4_sum
                        j0[i] = out_j
                        w0[i] = out_w
                    zone_b_total += 1

            # Normalize check & index bounds check
            if (j0 < 0).any() or (j0 >= n_joints).any():
                raise ValueError(f"Invalid joint index in {path}")
            err = float(np.abs(w0.sum(axis=1) - 1.0).max())
            if err > max_sum_err:
                max_sum_err = err
            bleed_after += count_face_arm_bleed(pos, j0, w0, ny, uax, ual_idx, uar_idx)

            j_bytes = j0.astype(np.uint8).tobytes()
            w_bytes = w0.astype(np.float32).tobytes()
            assert len(j_bytes) == j_nbytes and len(w_bytes) == w_nbytes
            bin_data[j_off : j_off + j_nbytes] = j_bytes
            bin_data[w_off : w_off + w_nbytes] = w_bytes

    if not dry_run:
        write_glb_chunks(path, json_bytes, bin_data)

    return {
        "file": path.name,
        "verts": n_verts_total,
        "zone_a": zone_a_total,
        "zone_b": zone_b_total,
        "bleed_before": bleed_before,
        "bleed_after": bleed_after,
        "max_sum_err": max_sum_err,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Clean arm skinning bleed from head vertices across rigged GLBs")
    parser.add_argument("--dir", type=Path, default=RIGGED_DIR, help="Directory containing rigged *.glb files")
    parser.add_argument("--dry-run", action="store_true", help="Analyze and verify without modifying files")
    args = parser.parse_args()

    paths = sorted(args.dir.glob("*.glb"))
    if not paths:
        raise SystemExit(f"No .glb files found in {args.dir}")

    mode = "DRY-RUN" if args.dry_run else "PATCH"
    print(f"[{mode}] Processing {len(paths)} rigged GLBs in {args.dir}")
    bad = []
    tot_before = 0
    tot_after = 0
    for p in paths:
        res = fix_glb_head_weights(p, dry_run=args.dry_run)
        tot_before += res["bleed_before"]
        tot_after += res["bleed_after"]
        if res["bleed_after"] > 0 or res["max_sum_err"] >= 1e-4:
            bad.append(res)
        print(
            f"  {res['file']:32s} verts={res['verts']:4d} "
            f"zoneA={res['zone_a']:4d} zoneB={res['zone_b']:3d} "
            f"bleed={res['bleed_before']:3d}->{res['bleed_after']:2d} "
            f"sum_err={res['max_sum_err']:.2e}"
        )
    print(f"SUMMARY: {len(paths)} GLBs | total face arm_bleed {tot_before} -> {tot_after} | issues={len(bad)}")
    if bad:
        raise SystemExit(1)


if __name__ == "__main__":
    main()

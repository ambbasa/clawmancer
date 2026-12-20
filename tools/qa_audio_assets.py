#!/usr/bin/env python3
"""Lightweight stdlib audio asset QA auditor (`asset-qa-audio`).

Checks every `_preload_stream(...)` referenced in AudioManager.gd, verifies WAV
headers, duration, peak dBFS, and leading silence (< 25ms for one-shot SFX), and
reports OGG BGM presence (plus ffprobe duration if installed).
"""

from __future__ import annotations

import math
import pathlib
import re
import shutil
import struct
import subprocess
import sys
import wave

ROOT = pathlib.Path(__file__).resolve().parent.parent
AUDIO_MANAGER = ROOT / "godot" / "autoload" / "AudioManager.gd"
AUDIO_DIR = ROOT / "godot" / "assets" / "audio"

SILENCE_THRESHOLD_DBFS = -45.0
MAX_LEAD_SILENCE_MS = 25.0
MAX_PEAK_DBFS = -0.05


def _decode_samples_norm(raw: bytes, sampwidth: int) -> list[float]:
    if sampwidth == 1:
        return [((b - 128) / 128.0) for b in raw]
    if sampwidth == 2:
        count = len(raw) // 2
        return [s / 32768.0 for s in struct.unpack(f"<{count}h", raw[: count * 2])]
    if sampwidth == 3:
        out: list[float] = []
        for i in range(0, len(raw) - 2, 3):
            val = raw[i] | (raw[i + 1] << 8) | (raw[i + 2] << 16)
            if val & 0x800000:
                val -= 0x1000000
            out.append(val / 8388608.0)
        return out
    if sampwidth == 4:
        count = len(raw) // 4
        return [s / 2147483648.0 for s in struct.unpack(f"<{count}i", raw[: count * 4])]
    return []


def audit_wav(path: pathlib.Path) -> tuple[bool, list[str], str]:
    warnings: list[str] = []
    try:
        with wave.open(str(path), "rb") as wf:
            ch = wf.getnchannels()
            sr = wf.getframerate()
            sw = wf.getsampwidth()
            nf = wf.getnframes()
            raw = wf.readframes(nf)
    except Exception as exc:
        return False, [], f"CORRUPT: {exc}"

    if ch <= 0 or sr <= 0 or nf <= 0:
        return False, [], f"EMPTY: ch={ch} sr={sr} frames={nf}"

    dur_ms = (nf / sr) * 1000.0
    samples = _decode_samples_norm(raw, sw)
    if not samples:
        return False, [], f"UNSUPPORTED_WIDTH={sw}"

    peak = max(abs(s) for s in samples)
    peak_dbfs = 20.0 * math.log10(peak) if peak > 1e-9 else -120.0

    thresh_lin = 10.0 ** (SILENCE_THRESHOLD_DBFS / 20.0)
    lead_frame = nf
    for fi in range(nf):
        base = fi * ch
        frame_peak = 0.0
        for ci in range(ch):
            idx = base + ci
            if idx < len(samples):
                frame_peak = max(frame_peak, abs(samples[idx]))
        if frame_peak >= thresh_lin:
            lead_frame = fi
            break
    lead_ms = (lead_frame / sr) * 1000.0

    if peak_dbfs > MAX_PEAK_DBFS:
        warnings.append(f"peak={peak_dbfs:.2f}dBFS>{MAX_PEAK_DBFS}")
    if lead_ms > MAX_LEAD_SILENCE_MS:
        warnings.append(f"lead_silence={lead_ms:.1f}ms>{MAX_LEAD_SILENCE_MS}")

    info = f"sr={sr} ch={ch} dur={dur_ms:.0f}ms peak={peak_dbfs:.1f}dBFS lead={lead_ms:.1f}ms"
    return True, warnings, info


def audit_ogg(path: pathlib.Path, ffprobe: str | None) -> tuple[bool, str]:
    size = path.stat().st_size
    if size < 1024:
        return False, f"TOO_SMALL={size}B"
    if ffprobe:
        res = subprocess.run(
            [ffprobe, "-v", "error", "-show_entries", "format=duration", "-of", "default=noprint_wrappers=1:nokey=1", str(path)],
            capture_output=True,
            text=True,
            timeout=10,
        )
        if res.returncode == 0 and res.stdout.strip():
            return True, f"size={size // 1024}KB dur={float(res.stdout.strip()):.1f}s"
    return True, f"size={size // 1024}KB"


def main() -> int:
    text = AUDIO_MANAGER.read_text(encoding="utf-8")
    refs = re.findall(r'_preload_stream\("([^"]+)",\s*"res://([^"]+)"\)', text)
    if not refs:
        print("AUDIO_QA: FAIL no _preload_stream entries found")
        return 1

    ffprobe = shutil.which("ffprobe")
    failures: list[str] = []
    warnings: list[str] = []

    for key, rel in refs:
        asset_path = ROOT / "godot" / rel
        if not asset_path.is_file():
            failures.append(f"MISSING {key}: {asset_path}")
            continue
        if asset_path.suffix.lower() == ".wav":
            ok, warn_list, info = audit_wav(asset_path)
            if not ok:
                failures.append(f"BAD_WAV {key} ({asset_path.name}): {info}")
            else:
                for w in warn_list:
                    warnings.append(f"WARN {key} ({asset_path.name}): {w}")
                print(f"  [OK] {key:20s} {asset_path.name:28s} {info}")
        elif asset_path.suffix.lower() == ".ogg":
            ok, info = audit_ogg(asset_path, ffprobe)
            if not ok:
                failures.append(f"BAD_OGG {key} ({asset_path.name}): {info}")
            else:
                print(f"  [OK] {key:20s} {asset_path.name:28s} {info}")

    for w in warnings:
        print(f"  [{w}]")
    for f in failures:
        print(f"  [FAIL] {f}")

    print(f"AUDIO_QA: {len(refs) - len(failures)}/{len(refs)} valid, {len(warnings)} warning(s), {len(failures)} failure(s)")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())

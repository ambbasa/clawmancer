#!/usr/bin/env python3
"""Generate v5.6 Pillar 6 Audio Bible assets:
- 3rd adaptive BGM track: bgm_pusher_fever.ogg (16.0s seamless 120 BPM brass/chime arcade fever groove)
- 7 mastered 22050Hz 16-bit mono mechanical/tactile Foley SFX WAVs (0ms leading silence, <= -1.0 dBFS)
"""
from __future__ import annotations

import os
import subprocess
import tempfile
import wave
import numpy as np

SR_SFX = 22050
SR_BGM = 44100
OUT_DIR = "godot/assets/audio"
os.makedirs(OUT_DIR, exist_ok=True)


def save_wav(path: str, samples: np.ndarray, sr: int = SR_SFX, peak_db: float = -1.2, trim_lead: bool = True) -> None:
    s = np.asarray(samples, dtype=np.float64)
    if trim_lead:
        nz = np.where(np.abs(s) > 2e-3)[0]
        if len(nz) > 0:
            s = s[nz[0]:]
    peak = float(np.max(np.abs(s))) + 1e-9
    target = 10.0 ** (peak_db / 20.0)
    s = np.clip(s * (target / peak), -1.0, 1.0)
    # 2ms tail fade-out to prevent click
    fade_n = min(len(s), max(16, int(sr * 0.004)))
    s[-fade_n:] *= np.linspace(1.0, 0.0, fade_n)
    pcm = (s * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())
    print(f"BUILT {path}: {len(pcm)/sr:.3f}s, {os.path.getsize(path)/1024:.1f} KiB")


def gen_wood_clack() -> None:
    # Warm resonant walnut/maple figurine placement clack ('똑딱')
    dur = 0.11
    t = np.linspace(0.0, dur, int(SR_SFX * dur), endpoint=False)
    rng = np.random.default_rng(101)
    # Woody body formants (540Hz + 1180Hz + 2350Hz) with fast pitch drop
    f1 = 540.0 + 180.0 * np.exp(-t * 95.0)
    f2 = 1180.0 + 320.0 * np.exp(-t * 110.0)
    p1 = 2.0 * np.pi * np.cumsum(f1) / SR_SFX
    p2 = 2.0 * np.pi * np.cumsum(f2) / SR_SFX
    body = 0.62 * np.sin(p1) * np.exp(-t * 42.0) + 0.38 * np.sin(p2) * np.exp(-t * 68.0)
    tap = 0.28 * np.sin(2.0 * np.pi * 2420.0 * t) * np.exp(-t * 115.0)
    click = 0.25 * rng.normal(0.0, 1.0, len(t)) * np.exp(-t * 180.0)
    # Subtle micro double-bounce at 34ms (wooden base settling on felt board)
    t2 = np.maximum(0.0, t - 0.034)
    m2 = (t >= 0.034).astype(np.float64)
    settle = m2 * 0.26 * (np.sin(2.0 * np.pi * 610.0 * t2) * np.exp(-t2 * 65.0))
    save_wav(os.path.join(OUT_DIR, "sfx_wood_clack.wav"), body + tap + click + settle, peak_db=-1.2)


def gen_cascade_chime() -> None:
    # Bright brass-bell chime designed for pentatonic coin cascade pitch ladder
    dur = 0.24
    t = np.linspace(0.0, dur, int(SR_SFX * dur), endpoint=False)
    f0 = 880.0  # A5 base
    s = (
        0.58 * np.sin(2.0 * np.pi * f0 * t) * np.exp(-t * 13.0)
        + 0.28 * np.sin(2.0 * np.pi * (f0 * 2.003) * t) * np.exp(-t * 19.0)
        + 0.16 * np.sin(2.0 * np.pi * (f0 * 3.01) * t) * np.exp(-t * 28.0)
        + 0.12 * np.sin(2.0 * np.pi * (f0 * 4.52) * t) * np.exp(-t * 45.0)
    )
    ping = 0.18 * np.sin(2.0 * np.pi * 3950.0 * t) * np.exp(-t * 95.0)
    save_wav(os.path.join(OUT_DIR, "sfx_cascade_chime.wav"), s + ping, peak_db=-1.4)


def gen_pulley_strain() -> None:
    # Metallic cable-winch tension rattle / creak during tense claw lift
    dur = 0.21
    t = np.linspace(0.0, dur, int(SR_SFX * dur), endpoint=False)
    rng = np.random.default_rng(202)
    # Rising cable tension + ratcheting gear teeth
    freq = 210.0 + 130.0 * (t / dur) + 22.0 * np.sin(2.0 * np.pi * 38.0 * t)
    phase = 2.0 * np.pi * np.cumsum(freq) / SR_SFX
    ratchet = 0.5 + 0.5 * np.sign(np.sin(2.0 * np.pi * 46.0 * t))
    env = np.exp(-t * 6.5) * (0.65 + 0.35 * ratchet)
    wire = (0.55 * np.sin(phase) + 0.30 * np.sin(phase * 2.13) + 0.18 * np.sin(phase * 3.8)) * env
    grit = 0.20 * rng.normal(0.0, 1.0, len(t)) * np.exp(-t * 12.0) * ratchet
    save_wav(os.path.join(OUT_DIR, "sfx_pulley_strain.wav"), wire + grit, peak_db=-1.8)


def gen_ui_brass_hover() -> None:
    # Crisp 42ms miniature brass detent tick
    dur = 0.042
    t = np.linspace(0.0, dur, int(SR_SFX * dur), endpoint=False)
    s = (
        0.65 * np.sin(2.0 * np.pi * 1760.0 * t) * np.exp(-t * 95.0)
        + 0.35 * np.sin(2.0 * np.pi * 3120.0 * t) * np.exp(-t * 140.0)
    )
    save_wav(os.path.join(OUT_DIR, "sfx_ui_brass_hover.wav"), s, peak_db=-2.0)


def gen_ui_brass_close() -> None:
    # Warm 82ms damped brass latch close click
    dur = 0.082
    t = np.linspace(0.0, dur, int(SR_SFX * dur), endpoint=False)
    f_drop = 720.0 * np.exp(-t * 28.0) + 280.0
    phase = 2.0 * np.pi * np.cumsum(f_drop) / SR_SFX
    body = 0.68 * np.sin(phase) * np.exp(-t * 48.0)
    latch = 0.32 * np.sin(2.0 * np.pi * 1480.0 * t) * np.exp(-t * 95.0)
    save_wav(os.path.join(OUT_DIR, "sfx_ui_brass_close.wav"), body + latch, peak_db=-1.6)


def gen_tech_grab_bell() -> None:
    # Sparkling dual-strike arcade brass service bell for TECH GRAB / DOUBLE GRAB
    dur = 0.36
    t = np.linspace(0.0, dur, int(SR_SFX * dur), endpoint=False)
    def bell_hit(t_arr: np.ndarray, f_base: float) -> np.ndarray:
        return (
            0.55 * np.sin(2.0 * np.pi * f_base * t_arr) * np.exp(-t_arr * 9.5)
            + 0.28 * np.sin(2.0 * np.pi * (f_base * 2.01) * t_arr) * np.exp(-t_arr * 14.0)
            + 0.17 * np.sin(2.0 * np.pi * (f_base * 2.98) * t_arr) * np.exp(-t_arr * 22.0)
        )
    s1 = bell_hit(t, 1046.5)  # C6
    t2 = np.maximum(0.0, t - 0.075)
    m2 = (t >= 0.075).astype(np.float64)
    s2 = m2 * bell_hit(t2, 1568.0)  # G6
    save_wav(os.path.join(OUT_DIR, "sfx_tech_grab_bell.wav"), 0.72 * s1 + 0.85 * s2, peak_db=-1.1)


def gen_anvil_strike() -> None:
    # Resonant forged hammer-on-brass-anvil ring for Golden Anvil upgrades
    dur = 0.38
    t = np.linspace(0.0, dur, int(SR_SFX * dur), endpoint=False)
    rng = np.random.default_rng(303)
    impact = 0.55 * np.sin(2.0 * np.pi * 160.0 * t) * np.exp(-t * 36.0)
    clang = 0.35 * rng.normal(0.0, 1.0, len(t)) * np.exp(-t * 110.0)
    # Inharmonic anvil bell partials
    ring = (
        0.52 * np.sin(2.0 * np.pi * 920.0 * t) * np.exp(-t * 7.5)
        + 0.34 * np.sin(2.0 * np.pi * 1510.0 * t) * np.exp(-t * 9.5)
        + 0.22 * np.sin(2.0 * np.pi * 2460.0 * t) * np.exp(-t * 14.0)
        + 0.14 * np.sin(2.0 * np.pi * 3840.0 * t) * np.exp(-t * 24.0)
    )
    save_wav(os.path.join(OUT_DIR, "sfx_anvil_strike.wav"), impact + clang + ring, peak_db=-1.1)


def gen_bgm_pusher_fever() -> None:
    # 16.0s seamless 120 BPM upbeat brass-arcade fever loop (8 bars, 32 beats)
    bpm = 120.0
    beat_s = 60.0 / bpm  # 0.5s
    total_beats = 32
    dur = total_beats * beat_s  # 16.0s
    n = int(SR_BGM * dur)
    mix = np.zeros(n, dtype=np.float64)

    def midi_hz(m: int) -> float:
        return 440.0 * (2.0 ** ((m - 69) / 12.0))

    def add_note(start_beat: float, len_beats: float, midi: int, amp: float, voice: str) -> None:
        i0 = int(start_beat * beat_s * SR_BGM)
        ln = max(1, int(len_beats * beat_s * SR_BGM))
        t = np.arange(ln, dtype=np.float64) / SR_BGM
        f = midi_hz(midi)
        if voice == "bass":
            env = np.minimum(1.0, t / 0.012) * np.exp(-t * 5.2)
            sig = (0.70 * np.sin(2 * np.pi * f * t) + 0.30 * np.sin(4 * np.pi * f * t)) * env
        elif voice == "brass":
            env = np.minimum(1.0, t / 0.018) * np.exp(-t * 4.0)
            sig = (
                0.50 * np.sin(2 * np.pi * f * t)
                + 0.30 * np.sin(4 * np.pi * f * t)
                + 0.15 * np.sin(6 * np.pi * f * t)
                + 0.08 * np.sin(8 * np.pi * f * t)
            ) * env
        else:  # chime / glockenspiel
            env = np.minimum(1.0, t / 0.004) * np.exp(-t * 8.5)
            sig = (0.68 * np.sin(2 * np.pi * f * t) + 0.32 * np.sin(4 * np.pi * f * t)) * env
        # Wrap around end of loop seamlessly so tails never click at loop point
        idx = (i0 + np.arange(ln)) % n
        mix[idx] += amp * sig

    # Chord progression (8 bars of 4 beats): Cmaj7 - Am7 - Fmaj7 - G7 (x2 with upbeat turnaround)
    bass_roots = [48, 48, 45, 45, 41, 41, 43, 43]
    chords = [
        [60, 64, 67], [60, 64, 67],
        [57, 60, 64], [57, 60, 64],
        [53, 57, 60], [53, 57, 60],
        [55, 59, 62], [55, 59, 65],
    ]
    melody = [
        # Bar 1-2 (C)
        (0.0, 0.5, 72), (0.5, 0.5, 76), (1.0, 0.5, 79), (1.5, 0.5, 84), (2.0, 1.0, 81), (3.0, 0.5, 79), (3.5, 0.5, 76),
        (4.0, 0.5, 79), (4.5, 0.5, 76), (5.0, 0.5, 74), (5.5, 0.5, 72), (6.0, 1.5, 76),
        # Bar 3-4 (Am)
        (8.0, 0.5, 76), (8.5, 0.5, 79), (9.0, 0.5, 81), (9.5, 0.5, 84), (10.0, 1.0, 81), (11.0, 0.5, 79), (11.5, 0.5, 76),
        (12.0, 0.5, 72), (12.5, 0.5, 74), (13.0, 0.5, 76), (13.5, 0.5, 79), (14.0, 1.5, 81),
        # Bar 5-6 (F)
        (16.0, 0.5, 77), (16.5, 0.5, 81), (17.0, 0.5, 84), (17.5, 0.5, 81), (18.0, 1.0, 79), (19.0, 0.5, 77), (19.5, 0.5, 76),
        (20.0, 0.5, 77), (20.5, 0.5, 79), (21.0, 0.5, 81), (21.5, 0.5, 84), (22.0, 1.5, 86),
        # Bar 7-8 (G7 turnaround)
        (24.0, 0.5, 83), (24.5, 0.5, 79), (25.0, 0.5, 81), (25.5, 0.5, 83), (26.0, 1.0, 86), (27.0, 0.5, 83), (27.5, 0.5, 79),
        (28.0, 0.5, 81), (28.5, 0.5, 83), (29.0, 0.5, 84), (29.5, 0.5, 86), (30.0, 0.5, 88), (30.5, 0.5, 86), (31.0, 0.8, 83),
    ]

    for bar in range(8):
        b0 = bar * 4.0
        root = bass_roots[bar]
        # Bouncy arcade bassline (root - fifth - octave - fifth)
        add_note(b0 + 0.0, 0.45, root, 0.28, "bass")
        add_note(b0 + 1.0, 0.45, root + 7, 0.22, "bass")
        add_note(b0 + 2.0, 0.45, root + 12, 0.25, "bass")
        add_note(b0 + 3.0, 0.45, root + 7, 0.22, "bass")
        # Off-beat brass comping
        for off in (0.5, 1.5, 2.5, 3.5):
            for cm in chords[bar]:
                add_note(b0 + off, 0.32, cm, 0.085, "brass")

    for sb, lb, m in melody:
        add_note(sb, lb, m, 0.22, "chime")

    # Light percussion pulse (kick on 1/3, hi-hat tick on off-beats)
    rng = np.random.default_rng(777)
    for beat in range(total_beats):
        i0 = int(beat * beat_s * SR_BGM)
        if beat % 2 == 0:
            ln = int(0.11 * SR_BGM)
            tk = np.arange(ln) / SR_BGM
            fk = 130.0 * np.exp(-tk * 26.0) + 46.0
            kick = 0.24 * np.sin(2 * np.pi * np.cumsum(fk) / SR_BGM) * np.exp(-tk * 22.0)
            mix[(i0 + np.arange(ln)) % n] += kick
        # Offbeat coin-shaker hat
        ih = int((beat + 0.5) * beat_s * SR_BGM)
        lh = int(0.035 * SR_BGM)
        th = np.arange(lh) / SR_BGM
        hat = 0.06 * rng.normal(0.0, 1.0, lh) * np.exp(-th * 110.0)
        mix[(ih + np.arange(lh)) % n] += hat

    # Normalize to -1.5 dBFS and encode to compact Vorbis OGG
    peak = float(np.max(np.abs(mix))) + 1e-9
    mix = np.clip(mix * (10.0 ** (-1.5 / 20.0) / peak), -1.0, 1.0)
    pcm = (mix * 32767.0).astype(np.int16)

    ogg_path = os.path.join(OUT_DIR, "bgm_pusher_fever.ogg")
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        tmp_wav = tf.name
    try:
        with wave.open(tmp_wav, "wb") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(SR_BGM)
            wf.writeframes(pcm.tobytes())
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", tmp_wav, "-c:a", "libvorbis", "-q:a", "2", ogg_path],
            check=True,
        )
    finally:
        if os.path.exists(tmp_wav):
            os.remove(tmp_wav)
    print(f"BUILT {ogg_path}: {dur:.1f}s, {os.path.getsize(ogg_path)/1024:.1f} KiB")


if __name__ == "__main__":
    gen_wood_clack()
    gen_cascade_chime()
    gen_pulley_strain()
    gen_ui_brass_hover()
    gen_ui_brass_close()
    gen_tech_grab_bell()
    gen_anvil_strike()
    gen_bgm_pusher_fever()

#!/usr/bin/env python3
"""Generate 7 mastered 22050Hz 16-bit mono arcade mechanical SFX WAVs (zero leading silence, -1 dBFS)."""
import os
import wave
import numpy as np

SR = 22050
OUT_DIR = "godot/assets/audio"
os.makedirs(OUT_DIR, exist_ok=True)


def save_wav(name: str, samples: np.ndarray, peak_db: float = -1.0) -> None:
    s = np.asarray(samples, dtype=np.float64)
    # Trim any leading silence
    nz = np.where(np.abs(s) > 1e-4)[0]
    if len(nz) > 0:
        s = s[nz[0]:]
    peak = np.max(np.abs(s)) + 1e-9
    target = 10.0 ** (peak_db / 20.0)
    s = np.clip(s * (target / peak), -1.0, 1.0)
    pcm = (s * 32767.0).astype(np.int16)
    p = os.path.join(OUT_DIR, name)
    with wave.open(p, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"BUILT {p}: {len(pcm)/SR:.2f}s, {os.path.getsize(p)/1024:.1f} KiB")


def gen_motor_hum():
    # Crisp 0.14s stepper-motor mechanical pulse for claw gantry movement
    t = np.linspace(0.0, 0.14, int(SR * 0.14), endpoint=False)
    env = np.minimum(1.0, t / 0.008) * np.exp(-t * 9.0)
    s = (
        0.55 * np.sin(2 * np.pi * 168 * t)
        + 0.30 * np.sin(2 * np.pi * 336 * t)
        + 0.15 * np.sign(np.sin(2 * np.pi * 84 * t))
    ) * env
    save_wav("sfx_motor_hum.wav", s, peak_db=-4.0)


def gen_cable_drop():
    # 0.28s winch spool + downward solenoid release whirr
    t = np.linspace(0.0, 0.28, int(SR * 0.28), endpoint=False)
    freq = 620.0 * np.exp(-t * 4.5) + 140.0
    phase = 2 * np.pi * np.cumsum(freq) / SR
    click = np.exp(-t * 90.0) * np.random.default_rng(7).normal(0, 1, len(t))
    env = np.exp(-t * 5.2)
    s = 0.65 * np.sin(phase) * env + 0.35 * click
    save_wav("sfx_cable_drop.wav", s, peak_db=-2.0)


def gen_ceiling_thud():
    # 0.22s Korean claw machine ceiling '쿵' mechanical bump + metallic spring ring
    t = np.linspace(0.0, 0.22, int(SR * 0.22), endpoint=False)
    freq = 135.0 * np.exp(-t * 14.0) + 48.0
    phase = 2 * np.pi * np.cumsum(freq) / SR
    thump = np.sin(phase) * np.exp(-t * 15.0)
    clank = (np.sin(2 * np.pi * 410 * t) + 0.5 * np.sin(2 * np.pi * 685 * t)) * np.exp(-t * 28.0)
    noise = np.random.default_rng(13).normal(0, 1, len(t)) * np.exp(-t * 45.0)
    save_wav("sfx_ceiling_thud.wav", 0.72 * thump + 0.22 * clank + 0.18 * noise, peak_db=-1.0)


def gen_chute_win():
    # 0.62s celebratory bright arcade prize chute arpeggio (C5-E5-G5-C6)
    notes = [523.25, 659.25, 783.99, 1046.50]
    dur = 0.62
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    s = np.zeros_like(t)
    for i, f in enumerate(notes):
        t0 = i * 0.085
        mask = t >= t0
        dt = t[mask] - t0
        env = np.minimum(1.0, dt / 0.004) * np.exp(-dt * (6.0 if i < 3 else 4.2))
        s[mask] += (0.7 * np.sin(2 * np.pi * f * dt) + 0.25 * np.sin(2 * np.pi * f * 2 * dt) + 0.12 * np.sin(2 * np.pi * f * 3 * dt)) * env
    save_wav("sfx_chute_win.wav", s, peak_db=-1.0)


def gen_coin_clink():
    # 0.20s authentic bright brass/gold coin metallic clink
    t = np.linspace(0.0, 0.20, int(SR * 0.20), endpoint=False)
    partials = [(2480.0, 0.55, 18.0), (3910.0, 0.42, 22.0), (5420.0, 0.28, 28.0), (7150.0, 0.16, 35.0)]
    s = np.zeros_like(t)
    for f, amp, dec in partials:
        s += amp * np.sin(2 * np.pi * f * t) * np.exp(-t * dec)
    # Double-bounce micro-clink at +45ms
    t2 = np.maximum(0.0, t - 0.045)
    m2 = t >= 0.045
    s[m2] += 0.35 * np.sin(2 * np.pi * 2650.0 * t2[m2]) * np.exp(-t2[m2] * 26.0)
    save_wav("sfx_coin_clink.wav", s, peak_db=-1.5)


def gen_fever_fanfare():
    # 0.78s Golden Fever arcade brass-synth chord fanfare (G4-B4-D5-G5)
    dur = 0.78
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    s = np.zeros_like(t)
    steps = [(0.0, [392.0, 493.88]), (0.12, [493.88, 587.33]), (0.24, [587.33, 783.99, 987.77])]
    for t0, freqs in steps:
        m = t >= t0
        dt = t[m] - t0
        env = np.minimum(1.0, dt / 0.01) * np.exp(-dt * (5.5 if t0 < 0.2 else 3.2))
        for f in freqs:
            s[m] += (0.5 * np.sin(2 * np.pi * f * dt) + 0.28 * np.sin(2 * np.pi * f * 2 * dt) + 0.14 * np.sin(2 * np.pi * f * 3 * dt)) * env
    save_wav("sfx_fever_fanfare.wav", s, peak_db=-1.0)


def gen_merge_chime():
    # 0.50s crystalline 2★/3★ auto-merge sparkle chord (E5-G#5-B5-E6)
    dur = 0.50
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    s = np.zeros_like(t)
    for i, f in enumerate([659.25, 830.61, 987.77, 1318.51]):
        t0 = i * 0.045
        m = t >= t0
        dt = t[m] - t0
        env = np.minimum(1.0, dt / 0.005) * np.exp(-dt * 5.8)
        s[m] += (0.65 * np.sin(2 * np.pi * f * dt) + 0.30 * np.sin(2 * np.pi * f * 2.005 * dt)) * env
    save_wav("sfx_merge_chime.wav", s, peak_db=-1.0)


if __name__ == "__main__":
    gen_motor_hum()
    gen_cable_drop()
    gen_ceiling_thud()
    gen_chute_win()
    gen_coin_clink()
    gen_fever_fanfare()
    gen_merge_chime()

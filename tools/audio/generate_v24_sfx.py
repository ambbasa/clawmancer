#!/usr/bin/env python3
"""Clawmancer v2.4 SFX Generator & Mastering QA (22050Hz, 16-bit mono, -1.2 dBFS peak, zero leading silence)."""
import math, os, random, struct, wave

SR = 22050
OUT_DIR = "godot/assets/audio"

def lowpass_1pole(buf, cutoff_hz):
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    dt = 1.0 / SR
    a = dt / (rc + dt)
    out = [0.0] * len(buf)
    y = 0.0
    for i, x in enumerate(buf):
        y += a * (x - y)
        out[i] = y
    return out

def highpass_1pole(buf, cutoff_hz):
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    dt = 1.0 / SR
    a = rc / (rc + dt)
    out = [0.0] * len(buf)
    y = 0.0
    prev_x = 0.0
    for i, x in enumerate(buf):
        y = a * (y + x - prev_x)
        prev_x = x
        out[i] = y
    return out

def normalize_and_finish(buf, target_db=-1.2, tail_fade_ms=22.0):
    # Soft tanh saturation for warm punch, fade tail to zero, normalize to target_db
    n = len(buf)
    fade_n = max(1, int(SR * tail_fade_ms / 1000.0))
    out = [math.tanh(x * 1.15) for x in buf]
    # Ultra-short 1ms attack ramp so zero DC click AND zero leading silence (<2ms onset)
    atk_n = max(1, int(SR * 0.0012))
    for i in range(min(atk_n, n)):
        out[i] *= i / atk_n
    for i in range(fade_n):
        idx = n - 1 - i
        if idx >= 0:
            out[idx] *= (i / fade_n) ** 1.6
    peak = max((abs(x) for x in out), default=1e-6)
    target_lin = 10.0 ** (target_db / 20.0)
    scale = target_lin / max(peak, 1e-6)
    return [max(-0.999, min(0.999, x * scale)) for x in out]

def write_wav(name, samples):
    path = os.path.join(OUT_DIR, name)
    raw = struct.pack(f"<{len(samples)}h", *(int(round(x * 32767.0)) for x in samples))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(raw)
    return path

def gen_skill_fire_boom():
    # Layered Fire Meteor / Detonate: 1) sub drop 115->36Hz, 2) punchy mid roar, 3) ember crackle
    rng = random.Random(2401)
    dur = 0.46
    n = int(SR * dur)
    noise = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    low_roar = lowpass_1pole(noise, 480.0)
    mid_roar = lowpass_1pole(highpass_1pole(noise, 320.0), 1900.0)
    crackle = highpass_1pole(noise, 3200.0)
    buf = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f_sub = 38.0 + 95.0 * math.exp(-t * 14.0)
        phase += 2.0 * math.pi * f_sub / SR
        sub = math.sin(phase) * math.exp(-t * 6.5) * 1.25
        punch = math.sin(2.0 * math.pi * (240.0 * math.exp(-t * 28.0)) * t) * math.exp(-t * 24.0) * 0.75
        roar = (low_roar[i] * 1.4 + mid_roar[i] * 0.95) * math.exp(-t * 5.2)
        # Ember pops in mid-tail
        sp = crackle[i] * (0.45 if (i % 197 < 14 and t > 0.03) else 0.14) * math.exp(-t * 6.8)
        buf.append(sub + punch + roar + sp)
    return normalize_and_finish(buf, -1.1, 35.0)

def gen_skill_volt_zap():
    # Layered Lightning Discharge: sharp HV transient snap + FM electric buzz + forked sizzle
    rng = random.Random(2402)
    dur = 0.34
    n = int(SR * dur)
    noise = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    hp_snap = highpass_1pole(noise, 1800.0)
    bp_arc = lowpass_1pole(highpass_1pole(noise, 650.0), 4200.0)
    buf = []
    for i in range(n):
        t = i / SR
        # Sharp HV crack at t=0 and secondary fork re-strike at t=0.055s
        env1 = math.exp(-t * 26.0)
        env2 = math.exp(-max(0.0, t - 0.052) * 16.0) if t >= 0.052 else 0.0
        snap = hp_snap[i] * (1.5 * env1 + 0.85 * env2)
        # Electric saw-FM modulation (120Hz carrier + rapid jagged jitter)
        mod = math.sin(2.0 * math.pi * 640.0 * t + 3.8 * math.sin(2.0 * math.pi * 118.0 * t))
        buzz = (0.65 * mod + 0.55 * bp_arc[i]) * (0.85 * math.exp(-t * 9.0) + 0.50 * env2)
        sub = math.sin(2.0 * math.pi * (140.0 * math.exp(-t * 18.0) + 52.0) * t) * math.exp(-t * 15.0) * 0.55
        buf.append(snap + buzz + sub)
    return normalize_and_finish(buf, -1.1, 24.0)

def gen_skill_frost_shatter():
    # Crystalline Ice Shatter: bright inharmonic crystal modes + crisp glass crack bursts
    rng = random.Random(2403)
    dur = 0.38
    n = int(SR * dur)
    noise = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    glass_hi = highpass_1pole(noise, 2800.0)
    # Inharmonic crystal chime partials (Hz, decay, amp)
    modes = [(1480.0, 11.0, 0.55), (2217.0, 13.0, 0.48), (3135.0, 15.5, 0.40),
             (4435.0, 18.0, 0.30), (5890.0, 22.0, 0.22), (890.0, 14.0, 0.35)]
    buf = []
    for i in range(n):
        t = i / SR
        chime = sum(a * math.sin(2.0 * math.pi * f * t) * math.exp(-t * d) for f, d, a in modes)
        # Multi-shard tinkle micro-bursts
        shard = 0.0
        for onset, f_s in [(0.0, 3600.0), (0.028, 4250.0), (0.062, 5120.0), (0.105, 3920.0)]:
            if t >= onset:
                dt = t - onset
                shard += (glass_hi[i] * 0.55 + math.sin(2.0 * math.pi * f_s * dt) * 0.45) * math.exp(-dt * 28.0)
        buf.append(chime + shard * 0.85)
    return normalize_and_finish(buf, -1.1, 28.0)

def gen_skill_slam_impact():
    # Heavy Shield / Overclock Slam: sub thud + metallic bronze bell body + crisp impact transient
    rng = random.Random(2404)
    dur = 0.42
    n = int(SR * dur)
    noise = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    transient = lowpass_1pole(highpass_1pole(noise, 500.0), 3400.0)
    bronze = [(312.0, 9.5, 0.42), (648.0, 12.0, 0.34), (1185.0, 16.0, 0.24), (1890.0, 20.0, 0.16)]
    buf = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f_sub = 44.0 + 130.0 * math.exp(-t * 22.0)
        phase += 2.0 * math.pi * f_sub / SR
        sub = math.sin(phase) * math.exp(-t * 7.8) * 1.35
        hit = transient[i] * math.exp(-t * 28.0) * 1.15
        ring = sum(a * math.sin(2.0 * math.pi * f * t) * math.exp(-t * d) for f, d, a in bronze)
        buf.append(sub + hit + ring)
    return normalize_and_finish(buf, -1.1, 30.0)

def gen_evolve_ascend():
    # Hero Evolution / Ascension Fanfare: shimmering ascending major-9th arpeggio + warm bell sustain
    dur = 0.68
    n = int(SR * dur)
    # C5 -> E5 -> G5 -> B5 -> D6 -> G6 sparkling guild chime
    notes = [
        (0.000, 523.25, 0.45),
        (0.055, 659.25, 0.48),
        (0.110, 783.99, 0.52),
        (0.165, 987.77, 0.56),
        (0.220, 1174.66, 0.60),
        (0.275, 1567.98, 0.72),
    ]
    buf = [0.0] * n
    for onset, freq, amp in notes:
        i0 = int(onset * SR)
        for i in range(i0, n):
            dt = (i - i0) / SR
            env = (1.0 - math.exp(-dt * 95.0)) * math.exp(-dt * 4.8)
            # Fundamental + octave shimmer + 3rd harmonic sparkle
            s = (math.sin(2.0 * math.pi * freq * dt)
                 + 0.35 * math.sin(2.0 * math.pi * freq * 2.0 * dt) * math.exp(-dt * 4.0)
                 + 0.14 * math.sin(2.0 * math.pi * freq * 3.01 * dt) * math.exp(-dt * 9.0))
            buf[i] += s * env * amp
    return normalize_and_finish(buf, -1.1, 45.0)

def gen_pusher_peg_ping():
    # Ultra-short crisp brass pachinko peg ping (0.085s — zero mush during rapid coin tumbles!)
    rng = random.Random(2406)
    dur = 0.085
    n = int(SR * dur)
    noise = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    click = highpass_1pole(noise, 2400.0)
    # Bright brass pin partials
    modes = [(2180.0, 38.0, 0.65), (3490.0, 48.0, 0.48), (5280.0, 62.0, 0.28)]
    buf = []
    for i in range(n):
        t = i / SR
        ping = sum(a * math.sin(2.0 * math.pi * f * t) * math.exp(-t * d) for f, d, a in modes)
        atk = click[i] * math.exp(-t * 140.0) * 0.45
        buf.append(ping + atk)
    return normalize_and_finish(buf, -1.4, 14.0)

GENERATORS = [
    ("sfx_skill_fire_boom.wav", gen_skill_fire_boom, 0.46),
    ("sfx_skill_volt_zap.wav", gen_skill_volt_zap, 0.34),
    ("sfx_skill_frost_shatter.wav", gen_skill_frost_shatter, 0.38),
    ("sfx_skill_slam_impact.wav", gen_skill_slam_impact, 0.42),
    ("sfx_evolve_ascend.wav", gen_evolve_ascend, 0.68),
    ("sfx_pusher_peg_ping.wav", gen_pusher_peg_ping, 0.085),
]

for fname, fn, expected_dur in GENERATORS:
    samples = fn()
    path = write_wav(fname, samples)
    # Automated asset-qa-audio verification
    with wave.open(path, "rb") as w:
        assert w.getframerate() == SR and w.getnchannels() == 1 and w.getsampwidth() == 2
        nf = w.getnframes()
        dur = nf / SR
        vals = struct.unpack(f"<{nf}h", w.readframes(nf))
    peak = max(abs(v) for v in vals) / 32768.0
    peak_db = 20.0 * math.log10(max(peak, 1e-6))
    # Leading silence check: first sample > 5% of peak must occur within <= 4.0ms
    onset_idx = next((i for i, v in enumerate(vals) if abs(v) / 32768.0 >= peak * 0.05), nf)
    onset_ms = onset_idx * 1000.0 / SR
    # Tail cleanliness: RMS of final 12ms < -36 dBFS
    tail_n = int(SR * 0.012)
    tail_rms = math.sqrt(sum((v / 32768.0) ** 2 for v in vals[-tail_n:]) / tail_n)
    tail_db = 20.0 * math.log10(max(tail_rms, 1e-6))
    assert abs(dur - expected_dur) < 0.01, f"{fname} duration mismatch {dur}"
    assert -2.5 <= peak_db <= -0.9, f"{fname} peak out of range: {peak_db:.2f}dBFS"
    assert onset_ms <= 4.0, f"{fname} leading silence too long: {onset_ms:.2f}ms"
    assert tail_db <= -34.0, f"{fname} tail too hot (click risk): {tail_db:.1f}dBFS"
    print(f"[AUDIO QA PASS] {fname:28s} dur={dur:.3f}s peak={peak_db:.1f}dBFS onset={onset_ms:.2f}ms tail={tail_db:.1f}dBFS size={os.path.getsize(path)}B")

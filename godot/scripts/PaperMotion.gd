class_name PaperMotion
extends RefCounted

const MOOD_PRESETS: Dictionary = {
	"golden_hour": {
		"key": Color("#ffc890"),
		"fill": Color("#b9bcd8"),
		"leak": Color("#8f5034"),
		"bg": Color("#2c2d46"),
		"ambient": Color("#7e83a8"),
		"lamp_energy": 0.72,
		"shadow_lift": Vector3(1.02, 0.98, 0.94),
	},
	"dusk": {
		"key": Color("#ffb38a"),
		"fill": Color("#6f63a8"),
		"leak": Color("#6a4a8a"),
		"bg": Color("#221f3b"),
		"ambient": Color("#685f99"),
		"lamp_energy": 1.05,
		"shadow_lift": Vector3(0.98, 0.94, 1.05),
	},
	"night": {
		"key": Color("#c8d6ff"),
		"fill": Color("#7890d0"),
		"leak": Color("#26368a"),
		"bg": Color("#161d36"),
		"ambient": Color("#566ba6"),
		"lamp_energy": 1.45,
		"shadow_lift": Vector3(0.92, 0.96, 1.08),
	},
	"forge_boss": {
		"key": Color("#ffaa78"),
		"fill": Color("#6b5280"),
		"leak": Color("#5c2838"),
		"bg": Color("#241628"),
		"ambient": Color("#785068"),
		"lamp_energy": 1.60,
		"shadow_lift": Vector3(1.06, 0.92, 0.96),
	},
}

static func get_mood_for_wave(wave_num: int) -> Dictionary:
	if wave_num >= 10:
		return MOOD_PRESETS["forge_boss"]
	if wave_num >= 7:
		return MOOD_PRESETS["night"]
	if wave_num >= 4:
		return MOOD_PRESETS["dusk"]
	return MOOD_PRESETS["golden_hour"]

static func step_lean_spring(val: float, vel: float, target: float, dt: float) -> Vector2:
	# Sub-stepped 3.4 Hz under-damped spring (damping ratio 0.75) for settling standee lean
	var h := 1.0 / 240.0
	var rem := minf(dt, 1.0 / 20.0)
	var w := TAU * 3.4
	var k := w * w
	var c := 2.0 * 0.75 * w
	var x := val
	var v := vel
	var steps := 0
	while rem >= h and steps < 24:
		var a := k * (target - x) - c * v
		v += a * h
		x += v * h
		rem -= h
		steps += 1
	if rem > 0.0001:
		var a2 := k * (target - x) - c * v
		v += a2 * rem
		x += v * rem
	return Vector2(x, v)

class FlapSpring extends RefCounted:
	const K := 62.0
	const C := 5.0
	const C_LARGE := 0.5
	const HZ := 4.5
	const Z := 0.04
	const DRAG := 3.5
	const FRIC := 2.2
	const FRIC_LARGE := 1.8
	const K_DN := 10.0
	const C_DN := 4.5
	const PULL := 5.0
	const ANTIC := 1.2
	const BOUNCE := 0.25
	const MIN_BOUNCE := 0.5
	const EPS := 0.002
	const VEPS := 0.024
	const H := 1.0 / 240.0

	var fs := 1.0
	var m := 1.0
	var m_prev := 1.0
	var p := 1.0
	var v := 0.0
	var tgt := 1
	var next_tgt := 1
	var wait := -1.0
	var locked := true
	var still := true
	var acc := 0.0

	var k_up := 62.0
	var c_up := 5.0
	var w2 := 0.0
	var c_l := 0.0
	var drag_l := 3.5
	var fric_l := 2.2
	var k_dn := 10.0
	var c_dn := 4.5
	var g_dn := 5.0

	func init(size: float = 0.4, jitter: float = 0.0, wobble: float = 1.0, start_p: float = 1.0) -> void:
		var t := clampf((size - 0.12) / 0.58, 0.0, 1.0)
		fs = (1.14 - 0.26 * t) * (1.0 + 0.03 * jitter)
		var wob := (1.0 + t) * maxf(0.25, wobble)
		var w := TAU * HZ * (1.0 + 0.03 * jitter)
		k_up = K * fs * fs
		c_up = C * fs * (1.0 - (1.0 - C_LARGE) * t)
		w2 = w * w
		c_l = 2.0 * w * Z / sqrt(wob)
		drag_l = DRAG / sqrt(wob)
		fric_l = FRIC * fs * (1.0 + (FRIC_LARGE - 1.0) * t)
		k_dn = K_DN * fs * fs
		c_dn = C_DN * fs
		g_dn = PULL * fs * fs

		m = start_p
		m_prev = start_p
		p = start_p
		v = 0.0
		tgt = 1 if start_p >= 1.0 else 0
		next_tgt = tgt
		locked = (tgt == 1)
		still = true
		wait = -1.0
		acc = 0.0

	func set_target(t: int, delay: float = 0.0) -> void:
		next_tgt = t
		wait = maxf(0.0, delay)

	func impulse(vel: float) -> void:
		v += vel
		still = false
		if tgt == 1:
			locked = true

	func _start(t: int) -> void:
		wait = -1.0
		if t == tgt:
			return
		if t == 0 and still and m >= 1.0:
			v = ANTIC * fs
		tgt = t
		locked = false
		still = false

	func _step_one() -> void:
		if still:
			m_prev = m
			return
		var av := absf(v)
		var a := 0.0
		if tgt == 1:
			if not locked and m >= 1.0:
				locked = true
			if locked:
				a = -w2 * (m - 1.0) - (c_l + drag_l * av + fric_l / (av + 0.05)) * v
			else:
				a = k_up * (1.0 - m) - c_up * v
		else:
			a = -k_dn * m - c_dn * v - g_dn
			if v > 0.0:
				a -= c_up * v * minf(m, 1.0)
			if m > 1.0:
				a -= w2 * (m - 1.0) + c_l * v

		m_prev = m
		v += a * H
		m += v * H
		if m <= 0.0 and tgt == 0:
			m = 0.0
			v = -v * BOUNCE if v < -MIN_BOUNCE * fs else 0.0
			still = (v == 0.0)
		elif m < 0.0:
			m = 0.0
			if v < 0.0:
				v = 0.0
		if tgt == 1 and absf(m - 1.0) < EPS and absf(v) < VEPS:
			m = 1.0
			v = 0.0
			still = true

	func step_dt(dt: float) -> float:
		acc += minf(dt, 1.0 / 20.0)
		var n := 0
		while acc >= H and n < 30:
			if wait >= 0.0:
				wait -= H
				if wait < 0.0:
					_start(next_tgt)
			_step_one()
			acc -= H
			n += 1
		var al := acc / H
		p = m_prev + (m - m_prev) * al
		return p

	func get_fold_angle(flat_rad: float = -PI * 0.5) -> float:
		return flat_rad * (1.0 - p)

	func get_twist_angle(twist_rad: float = 0.08) -> float:
		if locked and p != 1.0:
			return twist_rad * (p - 1.0)
		return 0.0

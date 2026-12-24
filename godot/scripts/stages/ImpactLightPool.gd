class_name ImpactLightPool
extends Node3D

## WebGL2-safe 4-slot pooled dynamic OmniLight3D impact rig.
## Zero per-frame node allocation, shadowless for locked 60fps mobile WebGL2,
## priority-stealing so Ultimates/Bosses/Jackpots always illuminate the diorama floor & units.

const MAX_LIGHTS := 4

var _slots: Array[Dictionary] = []


func _init() -> void:
	name = "ImpactLightPool"


func _ready() -> void:
	_ensure_slots()


func _ensure_slots() -> void:
	if not _slots.is_empty():
		return
	for i in range(MAX_LIGHTS):
		var light := OmniLight3D.new()
		light.name = "ImpactLight_%d" % i
		light.shadow_enabled = false
		light.omni_attenuation = 1.55
		light.light_energy = 0.0
		light.omni_range = 3.2
		light.visible = false
		add_child(light)
		_slots.append({
			"node": light,
			"age": 0.0,
			"dur": 0.22,
			"peak_energy": 0.0,
			"base_range": 3.2,
			"priority": 0,
			"active": false,
		})


func pulse(local_pos: Vector3, col: Color, energy: float = 3.4, radius: float = 3.6, duration: float = 0.24, priority: int = 1) -> void:
	_ensure_slots()
	if SaveManager != null and SaveManager.get_reduce_flashing():
		energy *= 0.52
	var chosen_idx := -1
	var worst_score := 1e9
	for i in range(_slots.size()):
		var s: Dictionary = _slots[i]
		if not bool(s["active"]):
			chosen_idx = i
			break
		var rem: float = maxf(0.0, 1.0 - float(s["age"]) / maxf(0.01, float(s["dur"])))
		var score := float(s["priority"]) * 10.0 + rem
		if score < worst_score and priority >= int(s["priority"]):
			worst_score = score
			chosen_idx = i
	if chosen_idx < 0:
		return
	var slot: Dictionary = _slots[chosen_idx]
	var light := slot["node"] as OmniLight3D
	if light == null:
		return
	light.position = local_pos + Vector3(0.0, 0.42, 0.0)
	light.light_color = col
	light.light_energy = energy
	light.omni_range = radius * 0.78
	light.visible = true
	slot["age"] = 0.0
	slot["dur"] = maxf(0.06, duration)
	slot["peak_energy"] = energy * 1.38
	slot["base_range"] = radius * 1.22
	slot["priority"] = priority
	slot["active"] = true


func update_lights(dt: float) -> void:
	for s in _slots:
		if not bool(s["active"]):
			continue
		var age := float(s["age"]) + dt
		var dur := float(s["dur"])
		var light := s["node"] as OmniLight3D
		if age >= dur or light == null:
			s["active"] = false
			s["priority"] = 0
			if light != null:
				light.light_energy = 0.0
				light.visible = false
			continue
		s["age"] = age
		var t := clampf(age / dur, 0.0, 1.0)
		var falloff := (1.0 - t) * (1.0 - t)
		light.light_energy = float(s["peak_energy"]) * falloff
		light.omni_range = float(s["base_range"]) * (0.78 + 0.36 * t)


func clear_all() -> void:
	for s in _slots:
		s["active"] = false
		s["priority"] = 0
		var light := s["node"] as OmniLight3D
		if light != null:
			light.light_energy = 0.0
			light.visible = false


func get_active_count() -> int:
	var c := 0
	for s in _slots:
		if bool(s["active"]):
			c += 1
	return c

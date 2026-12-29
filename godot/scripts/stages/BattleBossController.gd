class_name BattleBossController
extends RefCounted

## Sprint C: Boss Encounter & 3-Channel Attack-Tell Controller (`boss-design` + `attack-tell`).
## Separates distinct boss exams for Wave 3 (`boss_red_stamp`) and Wave 5 (`boss_shred_roller`),
## enforces idempotent Phase 2 transitions, drives pooled `aoe_telegraph_ring.gdshader` ground zones
## (0 draws when idle, <= +1 draw during active telegraph), and logs explicit tell/activation timing
## and redundant channel availability (spatial mark + pose + text/icon + audio).

const BOSS_CONTRACTS := {
	"boss_red_stamp": {
		"boss_encounter_id": "boss_red_stamp_v1",
		"revision": 1,
		"exam": "2x2_stamp_crush_and_phase2_enrage",
		"pattern_id": "stamp_2x2",
		"shape_mode": 0,
		"windup_p1": 0.75,
		"windup_p2": 0.60,
		"recover_s": 0.30,
		"atk_cadence": 3,
		"phase2_hp_ratio": 0.50,
		"dmg_mult_p1": 1.35,
		"dmg_mult_p2": 1.55,
		"warn_label": "[!] 2×2 도장 낙하!",
		"warn_toast": "[경고] 붉은 도장 — 2×2 강타 예고!",
		"enrage_toast": "[경고] 붉은 도장 2페이즈 광폭화! 2×2 강타 준비!",
		"warn_sfx": "tilt_alarm",
		"warn_pitch": 0.72,
		"impact_sfx": "crit",
		"impact_pitch": 0.74,
		"states": ["IDLE_APPROACH", "BASIC_CYCLE", "TELEGRAPH", "ACTIVATE", "RECOVER", "STAGGERED", "PHASE2_TRANSITION", "PHASE2_ENRAGED"],
		"channels": ["spatial_mark", "pose", "text_icon", "audio"],
		"risk_readability_policy": "spatial_mark + elevated_stamp_pose + warning_tag + low_horn; color-independent hatch & progress sweep",
		"max_poise": 145.0,
		"break_duration_s": 1.75,
		"break_vuln_mult": 1.30,
		"poise_refill_delay_s": 3.5,
		"poise_refill_rate": 14.0,
		"poise_break_immunity_s": 4.0,
		"armored_poise_mult": 0.50,
		"poise_presentation": "visible-bar",
	},
	"boss_shred_roller": {
		"boss_encounter_id": "boss_shred_roller_v1",
		"revision": 1,
		"exam": "row_sweep_charge_and_phase2_overdrive",
		"pattern_id": "row_charge",
		"shape_mode": 1,
		"windup_p1": 0.80,
		"windup_p2": 0.65,
		"recover_s": 0.35,
		"atk_cadence": 3,
		"phase2_hp_ratio": 0.50,
		"dmg_mult_p1": 1.30,
		"dmg_mult_p2": 1.50,
		"warn_label": "[!] 열 관통 파쇄 돌진!",
		"warn_toast": "[경고] 파쇄 롤러 — 전열 관통 돌진 예고!",
		"enrage_toast": "[경고] 파쇄 롤러 2페이즈 과부하! 열 파쇄 돌진 준비!",
		"warn_sfx": "motor_hum",
		"warn_pitch": 0.68,
		"impact_sfx": "crit",
		"impact_pitch": 0.84,
		"states": ["IDLE_APPROACH", "BASIC_CYCLE", "TELEGRAPH", "ACTIVATE", "RECOVER", "STAGGERED", "PHASE2_TRANSITION", "PHASE2_ENRAGED"],
		"channels": ["spatial_mark", "pose", "text_icon", "audio"],
		"risk_readability_policy": "chevron_row_lane + rev_coil_pose + warning_tag + motor_rev_beep; color-independent directional chevrons",
		"max_poise": 190.0,
		"break_duration_s": 1.75,
		"break_vuln_mult": 1.30,
		"poise_refill_delay_s": 3.5,
		"poise_refill_rate": 18.0,
		"poise_break_immunity_s": 4.0,
		"armored_poise_mult": 0.50,
		"poise_presentation": "visible-bar",
	},
}

const POISE_DAMAGE_BY_KIND := {
	"normal": 3.0,
	"ally": 3.0,
	"crit": 10.0,
	"fire": 12.0,
	"frost": 12.0,
	"volt": 12.0,
	"skill": 18.0,
	"parry_riposte": 12.0,
	"thorns": 0.0,
	"guard_redirect": 0.0,
	"boss_sw": 0.0,
}

var _vfx_root: Node3D = null
var _combat_vfx: BattleCombatVfx = null
var _tile_size_x: float = 0.715
var _tile_size_z: float = 0.780
var _cols: int = 6
var _rows: int = 4
var _board_scale: float = 1.30

var _telegraph_shader: Shader = null
var _pooled_quad: MeshInstance3D = null
var _pooled_mat: ShaderMaterial = null
var _pooled_label: Label3D = null

var _active_state: Dictionary = {}  # Active boss telegraph/recover record
var _tell_log: Array[Dictionary] = []
var _poise_log: Array[Dictionary] = []
var _seq_counter: int = 0
var _phase2_transitions_seen: Dictionary = {}
var _poise_breaks_seen: Dictionary = {}



static func _autoload(node_name: String) -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("/root/" + node_name)
	return null


static func get_boss_contract(boss_id: String) -> Dictionary:
	return BOSS_CONTRACTS.get(boss_id, BOSS_CONTRACTS["boss_red_stamp"]).duplicate(true)


static func get_secondary_pattern_id(boss_id: String) -> String:
	if boss_id == "boss_shred_roller":
		return "gear_barrage"
	return "ink_seal_mark"


static func init_boss_variant(boss: Dictionary, act_id: int) -> void:
	if act_id < 3:
		return
	var boss_id := String(boss.get("id", "boss_red_stamp"))
	if boss_id == "boss_red_stamp":
		boss["boss_variant"] = "prism_stamp"
		boss["shield"] = int(boss.get("shield", 0)) + maxi(60, int(roundf(float(boss.get("max_hp", 400)) * 0.22)))
		boss["thorns"] = int(boss.get("thorns", 0)) + 10
	elif boss_id == "boss_shred_roller":
		boss["boss_variant"] = "overclock_roller"
		boss["stagger_vuln_mult"] = 2.20
		boss["base_aps"] = float(boss.get("aps", 0.86))
		boss["overclock_accum_t"] = 0.0


static func get_poise_damage_for_kind(dmg_kind: String) -> float:
	return float(POISE_DAMAGE_BY_KIND.get(dmg_kind, 4.0))


func bind(vfx_root: Node3D, combat_vfx: BattleCombatVfx, tile_size_x: float, tile_size_z: float, cols: int, rows: int, board_scale: float) -> void:
	_vfx_root = vfx_root
	_combat_vfx = combat_vfx
	_tile_size_x = tile_size_x
	_tile_size_z = tile_size_z
	_cols = cols
	_rows = rows
	_board_scale = board_scale
	if ResourceLoader.exists("res://scripts/shaders/aoe_telegraph_ring.gdshader"):
		_telegraph_shader = load("res://scripts/shaders/aoe_telegraph_ring.gdshader") as Shader


func reset_battle() -> void:
	_active_state = {}
	_tell_log.clear()
	_poise_log.clear()
	_phase2_transitions_seen.clear()
	_poise_breaks_seen.clear()
	_hide_pooled_telegraph()


func clear_visuals() -> void:
	_active_state = {}
	_hide_pooled_telegraph()


func get_tell_log() -> Array[Dictionary]:
	return _tell_log


func get_poise_log() -> Array[Dictionary]:
	return _poise_log


func init_boss_poise(boss: Dictionary) -> void:
	var boss_id := String(boss.get("id", "boss_red_stamp"))
	var contract: Dictionary = BOSS_CONTRACTS.get(boss_id, BOSS_CONTRACTS["boss_red_stamp"])
	var max_p := float(contract.get("max_poise", 100.0))
	boss["max_poise"] = max_p
	boss["poise"] = max_p
	boss["staggered"] = false
	boss["stagger_t"] = 0.0
	boss["stagger_vuln_mult"] = float(contract.get("break_vuln_mult", 1.35))
	boss["poise_idle_t"] = 0.0
	boss["poise_resist_t"] = 0.0
	boss["poise_break_count"] = 0
	boss["last_poise_break_id"] = ""


func apply_poise_damage(boss: Dictionary, base_poise_dmg: float, dmg_kind: String, battle_t: float, floater_cb: Callable = Callable(), skip_hit_stop: bool = false) -> Dictionary:
	if bool(boss.get("ally", true)) or not bool(boss.get("is_boss", false)) or not bool(boss.get("alive", false)) or base_poise_dmg <= 0.0:
		return {}
	if not boss.has("max_poise"):
		init_boss_poise(boss)
	var boss_id := String(boss.get("id", "boss_red_stamp"))
	var contract: Dictionary = BOSS_CONTRACTS.get(boss_id, BOSS_CONTRACTS["boss_red_stamp"])
	var max_p := float(boss["max_poise"])
	if bool(boss.get("staggered", false)):
		var noop := {
			"t": battle_t, "boss_id": boss_id, "kind": dmg_kind,
			"before": float(boss.get("poise", 0.0)), "eff_dmg": 0.0,
			"after": float(boss.get("poise", 0.0)), "armored": false,
			"broken": false, "break_id": "", "reason": "already_staggered",
		}
		if _poise_log.size() < 96:
			_poise_log.append(noop)
		return noop

	var armored := String(boss.get("boss_state", "")) == "TELEGRAPH"
	var mult := float(contract.get("armored_poise_mult", 0.50)) if armored else 1.0
	if float(boss.get("poise_resist_t", 0.0)) > 0.0:
		mult *= 0.50
	var eff_dmg := base_poise_dmg * mult
	var before := float(boss.get("poise", max_p))
	var after := maxf(0.0, before - eff_dmg)
	boss["poise"] = after
	boss["poise_idle_t"] = 0.0

	var entry := {
		"t": battle_t, "boss_id": boss_id, "kind": dmg_kind,
		"before": before, "eff_dmg": eff_dmg, "after": after,
		"armored": armored, "broken": false, "break_id": "",
	}
	if before > 0.0 and after <= 0.0:
		var break_cnt := int(boss.get("poise_break_count", 0)) + 1
		var break_id := "%s:brk:%d:%d" % [String(contract["boss_encounter_id"]), int(boss.get("uid", 0)), break_cnt]
		if not _poise_breaks_seen.has(break_id):
			_poise_breaks_seen[break_id] = true
			boss["poise_break_count"] = break_cnt
			boss["last_poise_break_id"] = break_id
			boss["staggered"] = true
			boss["stagger_t"] = float(contract.get("break_duration_s", 2.0))
			boss["boss_state"] = "STAGGERED"
			boss["telegraph_t"] = 0.0
			boss["pending_atk"] = {}
			boss["windup_t"] = 0.0
			entry["broken"] = true
			entry["break_id"] = break_id
			if not _active_state.is_empty() and _active_state.get("boss_ref") == boss:
				_active_state = {}
				_hide_pooled_telegraph()
			BattleWeaponSockets.play_rig_anim(boss, "hit", true, 0.75)
			var bnode: Node3D = boss.get("node") as Node3D
			var bpos: Vector3 = bnode.position if is_instance_valid(bnode) else Vector3.ZERO
			if _combat_vfx != null:
				_combat_vfx.spawn_ring_burst(bpos + Vector3(0.0, 0.25, 0.0), Color("#f59e0b"), 0.45, 2.35, 0.36)
			if floater_cb.is_valid():
				floater_cb.call(bpos + Vector3(0.0, float(boss.get("hp_bar_y", 1.25)) + 0.34, 0.0), "★ BREAK! (+30%)", "crit")
			var eb := _autoload("EventBus")
			if eb != null:
				eb.toast_requested.emit("★ 보스 브레이크! 아군 마나 +18 · 피해 +30%!", Color("#f59e0b"))
				eb.boss_poise_broken.emit(entry.duplicate(false))
				if DisplayServer.get_name() != "headless":
					eb.camera_zoom_punch_requested.emit(-4.2, 0.28)
			var am_brk := _autoload("AudioManager")
			if am_brk != null and am_brk.has_method("play_combat_sfx"):
				am_brk.play_combat_sfx("poise_break")
			var fb := _autoload("FeedbackBus")
			if fb != null:
				fb.trigger("large", bpos, {
					"hit_stop": 0.06, "slow_scale": 0.20, "trauma_scale": 0.72, "ult_dim": 0.36, "flash_color": Color("#ffb86c"),
					"skip_hit_stop": skip_hit_stop,
				})
			if _combat_vfx != null and _combat_vfx.has_method("spawn_poise_break_burst"):
				_combat_vfx.spawn_poise_break_burst(bpos)
			var eb_brk := _autoload("EventBus")
			if eb_brk != null:
				eb_brk.camera_finisher_push_requested.emit(bpos, 0.28, 0.14, 2.4)
	if _poise_log.size() < 96:
		_poise_log.append(entry)
	return entry


func get_active_telegraph() -> Dictionary:
	return _active_state


func owns_node(n: Node) -> bool:
	return n != null and (n == _pooled_quad or n == _pooled_label)


func is_telegraph_visible() -> bool:
	return is_instance_valid(_pooled_quad) and _pooled_quad.visible


func get_active_telegraph_shape_mode() -> int:
	if is_instance_valid(_pooled_mat):
		return int(_pooled_mat.get_shader_parameter("shape_mode"))
	return -1


func get_active_telegraph_progress() -> float:
	if is_instance_valid(_pooled_mat):
		return float(_pooled_mat.get_shader_parameter("progress"))
	return 0.0


func get_active_reduce_flashing_uniform() -> float:
	if is_instance_valid(_pooled_mat):
		return float(_pooled_mat.get_shader_parameter("reduce_flashing"))
	return 0.0


func is_boss_locked(boss: Dictionary) -> bool:
	var st := String(boss.get("boss_state", "BASIC_CYCLE"))
	return st == "TELEGRAPH" or st == "RECOVER" or st == "STAGGERED" or bool(boss.get("staggered", false))


func check_phase2_transition(boss: Dictionary, actors: Array[Dictionary], battle_t: float, floater_cb: Callable) -> bool:
	if bool(boss.get("ally", true)) or not bool(boss.get("is_boss", false)) or not bool(boss.get("alive", false)) or bool(boss.get("staggered", false)):
		return false
	var boss_id := String(boss.get("id", "boss_red_stamp"))
	var contract: Dictionary = BOSS_CONTRACTS.get(boss_id, BOSS_CONTRACTS["boss_red_stamp"])
	var threshold := int(floor(float(boss["max_hp"]) * float(contract["phase2_hp_ratio"])))
	if int(boss["hp"]) > threshold:
		return false

	# Strictly idempotent transition identity so duplicate hits/callbacks can never fire Phase 2 twice.
	var trans_id := "%s:p2:%d" % [String(contract["boss_encounter_id"]), int(boss.get("uid", 0))]
	if bool(boss.get("phase2_triggered", false)) or _phase2_transitions_seen.has(trans_id):
		return false
	_phase2_transitions_seen[trans_id] = true
	boss["phase2_triggered"] = true
	boss["boss_phase"] = 2
	boss["boss_phase2_transition_id"] = trans_id
	boss["aps"] = float(boss["aps"]) * 1.22

	var bpos := (boss["node"] as Node3D).position
	if floater_cb.is_valid():
		floater_cb.call(bpos + Vector3(0.0, float(boss.get("hp_bar_y", 1.25)) + 0.34, 0.0), "광폭화!", "enrage")
	var am := _autoload("AudioManager")
	var eb := _autoload("EventBus")
	if am != null and am.has_method("play_combat_sfx"):
		am.play_combat_sfx("boss_phase2_roar")
	elif am != null:
		am.play_sfx("tilt_alarm", 1.18)
	if DisplayServer.get_name() != "headless":
		var fb_p2 := _autoload("FeedbackBus")
		if fb_p2 != null:
			fb_p2.trigger("large", bpos, {"hit_stop": 0.16, "slow_scale": 0.22, "trauma_scale": 1.0, "ult_dim": 0.46, "flash_color": Color("#ff9d5c")})
		if eb != null:
			eb.camera_zoom_punch_requested.emit(-4.5, 0.32)
	if eb != null:
		eb.boss_phase2_lighting_changed.emit(true)
		eb.toast_requested.emit(String(contract["enrage_toast"]), Color("#ef4444"))

	# Immediately start the boss's signature Phase 2 telegraph (replacing any pending basic swing)
	boss["pending_atk"] = {}
	boss["windup_t"] = 0.0
	start_signature_telegraph(boss, actors, battle_t, true)
	return true


func maybe_start_cycle_special(boss: Dictionary, actors: Array[Dictionary], battle_t: float) -> bool:
	if bool(boss.get("ally", true)) or not bool(boss.get("is_boss", false)) or not bool(boss.get("alive", false)):
		return false
	if is_boss_locked(boss):
		return false
	var boss_id := String(boss.get("id", "boss_red_stamp"))
	var contract: Dictionary = BOSS_CONTRACTS.get(boss_id, BOSS_CONTRACTS["boss_red_stamp"])
	var rs_bc := _autoload("RunState")
	var asc_cad: int = int(rs_bc.call("get_ascension_boss_special_hits")) if (rs_bc != null and rs_bc.has_method("get_ascension_boss_special_hits")) else 3
	var cadence := maxi(2, mini(int(contract.get("atk_cadence", 3)), asc_cad))
	var atk_cnt := int(boss.get("atk_count", 0))
	var last_cycle := int(boss.get("boss_last_special_atk", -1))
	if atk_cnt > 0 and atk_cnt % cadence == 0 and atk_cnt != last_cycle:
		boss["boss_last_special_atk"] = atk_cnt
		start_signature_telegraph(boss, actors, battle_t, false)
		return true
	return false


func start_signature_telegraph(boss: Dictionary, actors: Array[Dictionary], battle_t: float, from_phase2: bool = false, pattern_override: String = "") -> Dictionary:
	var boss_id := String(boss.get("id", "boss_red_stamp"))
	var contract: Dictionary = BOSS_CONTRACTS.get(boss_id, BOSS_CONTRACTS["boss_red_stamp"])
	var phase := 2 if bool(boss.get("phase2_triggered", false)) else 1
	var cycle_idx := int(boss.get("boss_special_cycle_idx", 0))
	var pat_id := String(contract["pattern_id"])
	if pattern_override != "":
		pat_id = pattern_override
	elif not from_phase2 and cycle_idx % 2 == 1:
		pat_id = get_secondary_pattern_id(boss_id)
	boss["boss_special_cycle_idx"] = cycle_idx + 1
	var is_secondary := (pat_id == "ink_seal_mark" or pat_id == "gear_barrage")
	var windup := (0.70 if phase >= 2 else 0.85) if is_secondary else float(contract["windup_p2"] if phase >= 2 else contract["windup_p1"])
	var shape_mode := int(contract["shape_mode"])
	var bnode: Node3D = boss["node"] as Node3D
	var bpos: Vector3 = bnode.position if is_instance_valid(bnode) else Vector3.ZERO
	var warn_lbl := String(contract["warn_label"])
	var warn_tst := String(contract["warn_toast"])
	if pat_id == "ink_seal_mark":
		warn_lbl = "[!] 먹물 마나 봉인!"
		warn_tst = "[경고] 붉은 도장 — 최고 화력 마나 봉인 예고!"
	elif pat_id == "gear_barrage":
		warn_lbl = "[!] 톱니 장판 + 증원!"
		warn_tst = "[경고] 파쇄 롤러 — 톱니바퀴 포격 예고!"

	_seq_counter += 1
	var zone := _compute_target_zone(boss_id, bpos, actors)
	if pat_id == "ink_seal_mark":
		var best_ally: Dictionary = {}
		var best_atk := -1
		for al_s in actors:
			if bool(al_s.get("ally", false)) and bool(al_s.get("alive", false)) and not bool(al_s.get("bench_preview", false)):
				if int(al_s.get("atk", 0)) > best_atk:
					best_atk = int(al_s.get("atk", 0))
					best_ally = al_s
		if not best_ally.is_empty():
			var san: Node3D = best_ally.get("node") as Node3D
			var sp: Vector3 = san.position if is_instance_valid(san) else Vector3(-_tile_size_x, 0.0, 0.0)
			zone = {
				"center": Vector3(sp.x, 0.0, sp.z),
				"size": Vector2(_tile_size_x * 1.6, _tile_size_z * 1.6),
				"half_x": _tile_size_x * 0.8,
				"half_z": _tile_size_z * 0.8,
				"charge_dir": -1.0,
				"seal_target_ref": best_ally,
			}
	var reduced_flash: bool = (_autoload("SaveManager").get_reduce_flashing() if _autoload("SaveManager") != null else false)
	var is_muted := (bool(_autoload("AudioManager").muted) if _autoload("AudioManager") != null else false)

	boss["boss_state"] = "TELEGRAPH"
	boss["telegraph_t"] = windup
	boss["boss_recover_t"] = 0.0
	boss["boss_home_pos"] = bpos

	_show_pooled_telegraph(shape_mode, zone, warn_lbl, reduced_flash)

	# Audio tell channel (redundant with spatial mark + pose + warning text/icon)
	var am := _autoload("AudioManager")
	if am != null:
		am.play_sfx(String(contract["warn_sfx"]), float(contract["warn_pitch"]))
		if boss_id == "boss_shred_roller":
			am.play_sfx("countdown_beep", 0.75)

	var eb_t := _autoload("EventBus")
	if not from_phase2 and eb_t != null:
		eb_t.toast_requested.emit(warn_tst, Color("#f97316"))

	var record := {
		"seq": _seq_counter,
		"boss_id": boss_id,
		"boss_encounter_id": String(contract["boss_encounter_id"]),
		"pattern_id": pat_id,
		"shape_mode": shape_mode,
		"phase": phase,
		"from_phase2": from_phase2,
		"transition_id": String(boss.get("boss_phase2_transition_id", "")),
		"tell_start_t": battle_t,
		"authored_lead_s": windup,
		"activation_t": -1.0,
		"lead_time_s": 0.0,
		"zone": zone,
		"boss_ref": boss,
		"elapsed": 0.0,
		"duration": windup,
		"just_started": true,
		"activated": false,
		"damage_before_activation": false,
		"hits_landed": 0,
		"channels": {
			"spatial_mark": true,
			"pose": true,
			"text_icon": true,
			"audio": not is_muted,
		},
		"non_audio_channel_count": 3,
		"muted": is_muted,
		"reduce_flashing": reduced_flash,
	}
	_active_state = record
	_tell_log.append(record)
	var eb := _autoload("EventBus")
	if eb != null:
		eb.boss_tell_started.emit(record.duplicate(false))
	return record


func update_boss(dt: float, boss: Dictionary, actors: Array[Dictionary], battle_t: float, damage_cb: Callable, skip_hit_stop: bool = false, spawn_add_cb: Callable = Callable()) -> bool:
	## Advances telegraph or recovery for a boss actor. Returns true when boss is busy (skips normal AI).
	if bool(boss.get("ally", true)) or not bool(boss.get("is_boss", false)):
		return false
	if not bool(boss.get("alive", false)):
		if not _active_state.is_empty() and _active_state.get("boss_ref") == boss:
			_active_state = {}
			_hide_pooled_telegraph()
		return false

	var boss_id := String(boss.get("id", "boss_red_stamp"))
	var contract: Dictionary = BOSS_CONTRACTS.get(boss_id, BOSS_CONTRACTS["boss_red_stamp"])
	if float(boss.get("poise_resist_t", 0.0)) > 0.0:
		boss["poise_resist_t"] = maxf(0.0, float(boss["poise_resist_t"]) - dt)
	if String(boss.get("boss_variant", "")) == "overclock_roller" and not bool(boss.get("staggered", false)):
		var oc_t := float(boss.get("overclock_accum_t", 0.0)) + dt
		if oc_t >= 4.0:
			oc_t -= 4.0
			boss["aps"] = minf(float(boss.get("base_aps", 0.86)) * 1.45, float(boss.get("aps", 0.86)) * 1.06)
		boss["overclock_accum_t"] = oc_t

	var st := String(boss.get("boss_state", "BASIC_CYCLE"))
	if bool(boss.get("staggered", false)) or st == "STAGGERED":
		var rem_s := maxf(0.0, float(boss.get("stagger_t", 0.0)) - dt)
		boss["stagger_t"] = rem_s
		_apply_stagger_pose(boss, rem_s)
		if rem_s <= 0.0:
			boss["staggered"] = false
			boss["poise"] = float(boss.get("max_poise", contract.get("max_poise", 100.0)))
			boss["poise_resist_t"] = float(contract.get("poise_break_immunity_s", 4.0))
			boss["poise_idle_t"] = 0.0
			boss["boss_state"] = "PHASE2_ENRAGED" if bool(boss.get("phase2_triggered", false)) else "BASIC_CYCLE"
			_reset_boss_pose(boss)
		return true

	if boss.has("max_poise") and float(boss.get("poise", boss["max_poise"])) < float(boss["max_poise"]):
		var idle_t := float(boss.get("poise_idle_t", 0.0)) + dt
		boss["poise_idle_t"] = idle_t
		if idle_t >= float(contract.get("poise_refill_delay_s", 3.5)):
			boss["poise"] = minf(float(boss["max_poise"]), float(boss["poise"]) + float(contract.get("poise_refill_rate", 12.0)) * dt)

	if st == "RECOVER":
		var rem_r := maxf(0.0, float(boss.get("boss_recover_t", 0.0)) - dt)
		boss["boss_recover_t"] = rem_r
		_apply_recover_pose(boss, rem_r)
		if rem_r <= 0.0:
			boss["boss_state"] = "PHASE2_ENRAGED" if bool(boss.get("phase2_triggered", false)) else "BASIC_CYCLE"
			_reset_boss_pose(boss)
		return true

	if st != "TELEGRAPH" or _active_state.is_empty() or _active_state.get("boss_ref") != boss:
		return false

	var dur := maxf(0.05, float(_active_state["duration"]))
	if bool(_active_state.get("just_started", false)):
		_active_state["just_started"] = false
		_apply_telegraph_pose(boss, String(_active_state["boss_id"]), 0.0, _active_state["zone"])
		return true
	var elapsed := float(_active_state["elapsed"]) + dt
	_active_state["elapsed"] = elapsed
	var prog := clampf(elapsed / dur, 0.0, 1.0)
	boss["telegraph_t"] = maxf(0.0, dur - elapsed)

	var reduced_flash: bool = (_autoload("SaveManager").get_reduce_flashing() if _autoload("SaveManager") != null else false)
	_active_state["reduce_flashing"] = reduced_flash
	if is_instance_valid(_pooled_mat):
		_pooled_mat.set_shader_parameter("progress", prog)
		_pooled_mat.set_shader_parameter("reduce_flashing", 1.0 if reduced_flash else 0.0)

	_apply_telegraph_pose(boss, String(_active_state["boss_id"]), prog, _active_state["zone"])

	if elapsed >= dur - 0.0001:
		_activate_signature(boss, actors, battle_t, damage_cb, skip_hit_stop, spawn_add_cb)
	return true


func _activate_signature(boss: Dictionary, actors: Array[Dictionary], battle_t: float, damage_cb: Callable, skip_hit_stop: bool = false, spawn_add_cb: Callable = Callable()) -> void:
	var boss_id := String(_active_state["boss_id"])
	var pat_id := String(_active_state.get("pattern_id", ""))
	var contract: Dictionary = BOSS_CONTRACTS.get(boss_id, BOSS_CONTRACTS["boss_red_stamp"])
	var zone: Dictionary = _active_state["zone"]
	var center: Vector3 = zone["center"]
	var half_x: float = float(zone["half_x"])
	var half_z: float = float(zone["half_z"])
	var phase := int(_active_state["phase"])
	var dmg_mult := float(contract["dmg_mult_p2"] if phase >= 2 else contract["dmg_mult_p1"])
	var dmg := maxi(8, int(roundf(float(boss["atk"]) * dmg_mult)))
	var bnode: Node3D = boss["node"] as Node3D

	_active_state["activated"] = true
	_active_state["activation_t"] = battle_t
	_active_state["lead_time_s"] = maxf(0.0, battle_t - float(_active_state["tell_start_t"]))
	boss["boss_state"] = "RECOVER"
	boss["boss_recover_t"] = float(contract["recover_s"])
	boss["telegraph_t"] = 0.0
	boss["cd"] = 0.85
	BattleWeaponSockets.play_rig_anim(boss, "skill2" if phase >= 2 else "skill", true, 1.0)

	var hits := 0
	if pat_id == "ink_seal_mark":
		var seal_dmg := maxi(6, int(roundf(float(boss["atk"]) * 1.15)))
		var seal_target: Variant = zone.get("seal_target_ref", null)
		for ally_i in actors:
			if not bool(ally_i.get("ally", false)) or not bool(ally_i.get("alive", false)) or bool(ally_i.get("bench_preview", false)):
				continue
			var ani: Node3D = ally_i.get("node") as Node3D
			var in_zone := is_instance_valid(ani) and absf(ani.position.x - center.x) <= half_x + 0.16 and absf(ani.position.z - center.z) <= half_z + 0.16
			var is_seal_ref: bool = (seal_target is Dictionary and ally_i == seal_target)
			if in_zone or is_seal_ref:
				ally_i["mana_lock_t"] = maxf(float(ally_i.get("mana_lock_t", 0.0)), 3.0)
				ally_i["burn_stacks"] = mini(4, int(ally_i.get("burn_stacks", 0)) + 2)
				if damage_cb.is_valid():
					damage_cb.call(ally_i, seal_dmg, "fire", Vector3.LEFT)
				hits += 1
	elif pat_id == "gear_barrage":
		var bar_dmg := maxi(6, int(roundf(float(boss["atk"]) * 0.95)))
		for ally_b in actors:
			if hits >= 3:
				break
			if not bool(ally_b.get("ally", false)) or not bool(ally_b.get("alive", false)) or bool(ally_b.get("bench_preview", false)):
				continue
			ally_b["stun_t"] = maxf(float(ally_b.get("stun_t", 0.0)), 0.45)
			if damage_cb.is_valid():
				damage_cb.call(ally_b, bar_dmg, "boss_sw", Vector3.LEFT)
			hits += 1
		if int(boss.get("_barrage_adds_spawned", 0)) < 2 and spawn_add_cb.is_valid():
			boss["_barrage_adds_spawned"] = int(boss.get("_barrage_adds_spawned", 0)) + 2
			spawn_add_cb.call(2, bnode.position if is_instance_valid(bnode) else Vector3(1.2, 0.0, 0.0))
	else:
		for ally in actors:
			if not bool(ally.get("ally", false)) or not bool(ally.get("alive", false)) or bool(ally.get("bench_preview", false)):
				continue
			var an: Node3D = ally["node"] as Node3D
			if not is_instance_valid(an):
				continue
			var dx := absf(an.position.x - center.x)
			var dz := absf(an.position.z - center.z)
			if dx <= half_x + 0.16 and dz <= half_z + 0.16:
				var push_dir: Vector3
				if boss_id == "boss_shred_roller":
					push_dir = Vector3(float(zone.get("charge_dir", -1.0)), 0.0, 0.25 if an.position.z >= center.z else -0.25).normalized()
				else:
					push_dir = (an.position - center)
					push_dir.y = 0.0
					push_dir = push_dir.normalized() if push_dir.length_squared() > 0.001 else Vector3(-1.0, 0.0, 0.0)
				if damage_cb.is_valid():
					damage_cb.call(ally, dmg, "boss_sw", push_dir)
				hits += 1

	_active_state["hits_landed"] = hits
	_hide_pooled_telegraph()

	# Distinct physical motion + layered impact VFX on activation frame
	if boss_id == "boss_red_stamp":
		if is_instance_valid(bnode):
			var vp: Node3D = boss.get("visual_pivot") as Node3D
			if is_instance_valid(vp):
				vp.position = Vector3(0.0, -0.05, 0.0)
				vp.scale = Vector3(1.24, 0.72, 1.24)
				vp.rotation = Vector3(0.18, 0.0, 0.0)
		if _combat_vfx != null:
			_combat_vfx.spawn_ring_burst(center + Vector3(0.0, 0.16, 0.0), Color("#ef4444"), 0.72, maxf(half_x, half_z) * 2.4, 0.46)
			_combat_vfx.spawn_ring_burst(center + Vector3(0.0, 0.18, 0.0), Color("#ffd859"), 0.35, maxf(half_x, half_z) * 1.65, 0.32)
			_combat_vfx.spawn_target_hit_sparks(center + Vector3(0.0, 0.35, 0.0), Vector3(-1.0, 0.0, 0.0), "boss_sw", true)
			_combat_vfx.spawn_cooling_crater(center + Vector3(0.0, 0.056, 0.0), maxf(half_x, half_z) * 1.75, Color("#ff6b35"), Color("#290e0a"), 1.85)
	else:
		# boss_shred_roller: surge visually across the row corridor & leave scorched lane sparks
		if is_instance_valid(bnode):
			var target_x := clampf(center.x + float(zone.get("charge_dir", -1.0)) * half_x * 0.48, -_tile_size_x * 2.2, _tile_size_x * 2.2)
			bnode.position = Vector3(target_x, 0.0, center.z)
			var vp2: Node3D = boss.get("visual_pivot") as Node3D
			if is_instance_valid(vp2):
				vp2.position = Vector3(0.0, 0.0, 0.12)
				vp2.scale = Vector3(0.92, 0.90, 1.22)
				vp2.rotation = Vector3(0.22, 0.0, 0.0)
		if _combat_vfx != null:
			for si in range(3):
				var frac := (float(si) - 1.0) * 0.65
				var sp_pos := Vector3(center.x + frac * half_x, 0.24, center.z)
				_combat_vfx.spawn_ring_burst(sp_pos, Color("#f97316"), 0.42, 1.85, 0.38)
				_combat_vfx.spawn_cooling_crater(Vector3(sp_pos.x, 0.056, sp_pos.z), 0.92, Color("#f97316"), Color("#290e0a"), 1.35)
				_combat_vfx.spawn_target_hit_sparks(sp_pos, Vector3(float(zone.get("charge_dir", -1.0)), 0.0, 0.0), "boss_sw", true)

	var fb := _autoload("FeedbackBus")
	if fb != null:
		fb.trigger("large", center, {
			"sfx": String(contract["impact_sfx"]),
			"pitch": float(contract["impact_pitch"]),
			"skip_hit_stop": true,
		})

	var snap := _active_state.duplicate(false)
	_active_state = {}
	var eb := _autoload("EventBus")
	if eb != null:
		if DisplayServer.get_name() != "headless":
			eb.camera_zoom_punch_requested.emit(-3.0, 0.22)
		eb.boss_tell_activated.emit(snap)


func _compute_target_zone(boss_id: String, boss_pos: Vector3, actors: Array[Dictionary]) -> Dictionary:
	var allies: Array[Vector3] = []
	for a in actors:
		if bool(a.get("ally", false)) and bool(a.get("alive", false)) and not bool(a.get("bench_preview", false)):
			var n: Node3D = a["node"] as Node3D
			if is_instance_valid(n):
				allies.append(n.position)

	if boss_id == "boss_shred_roller":
		# Pick the board row (0..ROWS-1) with the most living allies
		var best_row := clampi(int(roundf(boss_pos.z / _tile_size_z + float(_rows - 1) * 0.5)), 0, _rows - 1)
		var best_cnt := -1
		for r in range(_rows):
			var rz := (float(r) - float(_rows - 1) * 0.5) * _tile_size_z
			var cnt := 0
			for ap in allies:
				if absf(ap.z - rz) <= _tile_size_z * 0.58:
					cnt += 1
			if cnt > best_cnt:
				best_cnt = cnt
				best_row = r
		var lane_z := (float(best_row) - float(_rows - 1) * 0.5) * _tile_size_z
		var lane_w := float(_cols) * _tile_size_x * 0.96
		var lane_h := _tile_size_z * 0.94
		var cdir := -1.0 if boss_pos.x >= 0.0 else 1.0
		return {
			"center": Vector3(0.0, 0.0, lane_z),
			"size": Vector2(lane_w, lane_h),
			"half_x": lane_w * 0.5,
			"half_z": lane_h * 0.5,
			"row": best_row,
			"charge_dir": cdir,
		}

	# boss_red_stamp: pick the 2x2 tile window covering the most living allies
	var stamp_w := _tile_size_x * 2.05
	var stamp_h := _tile_size_z * 2.05
	var best_center := Vector3(-_tile_size_x * 0.9, 0.0, 0.0)
	if not allies.is_empty():
		var best_hits := -1
		var best_dist := 999.0
		for ap in allies:
			var cx := clampf(ap.x, -_tile_size_x * 2.0, _tile_size_x * 1.4)
			var cz := clampf(ap.z, -_tile_size_z * 1.0, _tile_size_z * 1.0)
			var hits := 0
			for other in allies:
				if absf(other.x - cx) <= stamp_w * 0.5 and absf(other.z - cz) <= stamp_h * 0.5:
					hits += 1
			var d := boss_pos.distance_to(Vector3(cx, 0.0, cz))
			if hits > best_hits or (hits == best_hits and d < best_dist):
				best_hits = hits
				best_dist = d
				best_center = Vector3(cx, 0.0, cz)
	return {
		"center": best_center,
		"size": Vector2(stamp_w, stamp_h),
		"half_x": stamp_w * 0.5,
		"half_z": stamp_h * 0.5,
		"charge_dir": -1.0,
	}


func _ensure_pooled_telegraph() -> void:
	if _vfx_root == null:
		return
	if not is_instance_valid(_pooled_quad):
		_pooled_quad = MeshInstance3D.new()
		_pooled_quad.name = "BossTelegraphZone"
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.0, 1.0)
		_pooled_quad.mesh = pm
		_pooled_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _telegraph_shader != null:
			_pooled_mat = ShaderMaterial.new()
			_pooled_mat.shader = _telegraph_shader
			_pooled_quad.material_override = _pooled_mat
		else:
			var fm := StandardMaterial3D.new()
			fm.albedo_color = Color(0.95, 0.24, 0.18, 0.55)
			fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_pooled_quad.material_override = fm
		_pooled_quad.visible = false
		_vfx_root.add_child(_pooled_quad)
	if not is_instance_valid(_pooled_label):
		_pooled_label = Label3D.new()
		_pooled_label.name = "BossTelegraphTag"
		_pooled_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_pooled_label.no_depth_test = true
		_pooled_label.font_size = 34
		_pooled_label.pixel_size = 0.0058
		_pooled_label.modulate = Color("#ffe066")
		_pooled_label.outline_modulate = Color("#1a0705")
		_pooled_label.outline_size = 10
		_pooled_label.visible = false
		_vfx_root.add_child(_pooled_label)


func _show_pooled_telegraph(shape_mode: int, zone: Dictionary, warn_text: String, reduced_flash: bool) -> void:
	_ensure_pooled_telegraph()
	if not is_instance_valid(_pooled_quad):
		return
	var ctr: Vector3 = zone["center"]
	var sz: Vector2 = zone["size"]
	_pooled_quad.position = Vector3(ctr.x, 0.056, ctr.z)
	_pooled_quad.scale = Vector3(sz.x, 1.0, sz.y)
	_pooled_quad.visible = true
	if is_instance_valid(_pooled_mat):
		_pooled_mat.set_shader_parameter("shape_mode", shape_mode)
		_pooled_mat.set_shader_parameter("progress", 0.02)
		_pooled_mat.set_shader_parameter("reduce_flashing", 1.0 if reduced_flash else 0.0)
		_pooled_mat.set_shader_parameter("charge_dir", float(zone.get("charge_dir", -1.0)))
		if shape_mode == 0:
			_pooled_mat.set_shader_parameter("warn_color", Color("#ef4444"))
			_pooled_mat.set_shader_parameter("core_color", Color("#fde047"))
		else:
			_pooled_mat.set_shader_parameter("warn_color", Color("#f97316"))
			_pooled_mat.set_shader_parameter("core_color", Color("#fef08a"))
	if is_instance_valid(_pooled_label):
		_pooled_label.text = warn_text
		_pooled_label.position = Vector3(ctr.x, 0.56, ctr.z)
		_pooled_label.visible = true


func _hide_pooled_telegraph() -> void:
	if is_instance_valid(_pooled_quad):
		_pooled_quad.visible = false
	if is_instance_valid(_pooled_label):
		_pooled_label.visible = false


func _apply_telegraph_pose(boss: Dictionary, boss_id: String, prog: float, zone: Dictionary) -> void:
	var vp: Node3D = boss.get("visual_pivot") as Node3D
	var bn: Node3D = boss.get("node") as Node3D
	if not is_instance_valid(vp) or not is_instance_valid(bn):
		return
	var ctr: Vector3 = zone["center"]
	var td := ctr - bn.position
	td.y = 0.0
	if td.length_squared() > 0.001:
		bn.rotation.y = atan2(td.x, td.z)
	if boss_id == "boss_red_stamp":
		# Distinct elevated stamp windup: coils low briefly, then hoists high overhead before slamming
		var lift := smoothstep(0.10, 0.85, prog)
		var tremble := sin(prog * 38.0) * 0.025 * smoothstep(0.45, 1.0, prog)
		vp.position = Vector3(tremble, lift * 0.36, -lift * 0.08)
		vp.scale = Vector3(1.0 - lift * 0.10, 1.0 + lift * 0.18, 1.0 - lift * 0.10)
		vp.rotation = Vector3(-lift * 0.32, 0.0, tremble * 1.5)
	else:
		# Distinct shred roller rev-back coil: hunkers low and revs with mechanical rumble
		var coil := smoothstep(0.05, 0.90, prog)
		var rumble := sin(prog * 56.0) * 0.032 * coil
		vp.position = Vector3(rumble, -coil * 0.05, -coil * 0.22)
		vp.scale = Vector3(1.0 + coil * 0.14, 1.0 - coil * 0.15, 1.0 + coil * 0.12)
		vp.rotation = Vector3(coil * 0.24, 0.0, rumble * 1.2)


func _apply_recover_pose(boss: Dictionary, rem_r: float) -> void:
	var vp: Node3D = boss.get("visual_pivot") as Node3D
	if not is_instance_valid(vp):
		return
	var t := clampf(rem_r / 0.35, 0.0, 1.0)
	vp.scale = Vector3.ONE.lerp(Vector3(1.12, 0.86, 1.12), t)
	vp.position = Vector3.ZERO.lerp(Vector3(0.0, -0.02, 0.06), t)
	vp.rotation = Vector3(t * 0.12, 0.0, 0.0)


func _apply_stagger_pose(boss: Dictionary, rem_s: float) -> void:
	var vp: Node3D = boss.get("visual_pivot") as Node3D
	if not is_instance_valid(vp):
		return
	var shudder := sin(rem_s * 28.0) * 0.022
	vp.scale = Vector3(1.06, 0.90, 1.06)
	vp.position = Vector3(shudder, -0.04, 0.0)
	vp.rotation = Vector3(0.26, 0.0, shudder * 1.4)


func _reset_boss_pose(boss: Dictionary) -> void:
	var vp: Node3D = boss.get("visual_pivot") as Node3D
	if is_instance_valid(vp):
		vp.scale = Vector3.ONE
		vp.position = Vector3.ZERO
		vp.rotation = Vector3.ZERO

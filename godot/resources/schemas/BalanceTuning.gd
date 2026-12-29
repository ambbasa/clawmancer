class_name BalanceTuning
extends RefCounted

## Single source of truth for gameplay physics & combat scaling constants.
## Extracted from BattleStage.gd and PusherStage.gd to keep tuning data decoupled from stage logic.

const PUSHER_PHYSICS := {
	"deck_friction": 0.17,
	"deck_bounce": 0.08,
	"coin_friction": 0.16,
	"coin_vertical_friction": 0.08,
	"coin_linear_damp": 0.24,
	"coin_vertical_linear_damp": 0.08,
	"coin_angular_damp": 0.45,
	"coin_vertical_angular_damp": 0.15,
	"initial_lower_coins": 36,
	"wave_bed_target_min": 28,
}

const OVERFEED_CURVE := {
	"tier1_cap": 5,
	"tier1_step": 0.10,
	"tier2_cap": 10,
	"tier2_step": 0.04,
	"tier3_step": 0.015,
	"max_mult": 2.20,
}

const ACT_BOSS_HP_MULTS := {
	2: 1.08,
	3: 1.02,
	4: 1.00,
}

const BATTLE_HP_PACING_MULT := 1.65


static func compute_overfeed_mult(overfeed_lv: int) -> float:
	var lv: int = maxi(0, overfeed_lv)
	var t1_cap: int = int(OVERFEED_CURVE["tier1_cap"])
	var t2_cap: int = int(OVERFEED_CURVE["tier2_cap"])
	var t1: int = mini(lv, t1_cap)
	var t2: int = mini(maxi(0, lv - t1_cap), t2_cap)
	var t3: int = maxi(0, lv - t1_cap - t2_cap)
	var raw: float = (
		1.0
		+ float(OVERFEED_CURVE["tier1_step"]) * float(t1)
		+ float(OVERFEED_CURVE["tier2_step"]) * float(t2)
		+ float(OVERFEED_CURVE["tier3_step"]) * float(t3)
	)
	return minf(float(OVERFEED_CURVE["max_mult"]), raw)


static func get_act_early_ramp(w: int) -> float:
	if w <= 1:
		return 0.10
	if w == 2:
		return 0.32
	if w == 3:
		return 0.56
	if w == 4:
		return 0.80
	return 1.0


static func get_regular_enemy_hp_pacing(w: int, act_id: int = 1) -> float:
	var cw: int = maxi(1, w)
	if act_id <= 1:
		if cw <= 2:
			return 1.35
		if cw <= 4:
			return 1.85
		return 2.55
	var target: float = 3.05 if act_id == 2 else 3.45
	var base_w1: float = 1.40 if act_id == 2 else 1.45
	return base_w1 + (target - base_w1) * get_act_early_ramp(cw)


static func get_wave_enemy_hp_scale(w: int, act_id: int = 1, is_boss: bool = false) -> float:
	var cw: int = maxi(1, w)
	var base: float
	if GameCatalog.CORE_ONLY_MODE:
		if cw <= 4:
			base = 1.70 + float(cw - 1) * 0.72
		elif cw == 5:
			base = 5.15
		elif cw <= 9:
			base = 5.40 + float(cw - 6) * 0.65
		else:
			base = 7.90 + float(cw - 10) * 1.85
	else:
		if cw <= 5:
			base = 1.70 + float(cw - 1) * 1.00
		elif cw <= 10:
			base = 5.70 + float(cw - 5) * 1.75
		elif cw <= 20:
			base = 14.45 + float(cw - 10) * 3.85
		else:
			base = 52.95 + float(cw - 20) * 5.60
	var cfg: Dictionary = GameCatalog.get_act_config(act_id)
	var raw_act_m: float = float(cfg.get("hp_mult", 1.0))
	var act_m: float = 1.0 + (raw_act_m - 1.0) * get_act_early_ramp(cw)
	var boss_norm: float = (0.85 if GameCatalog.CORE_ONLY_MODE else 0.76) if is_boss else 1.0
	var act_boss_mult: float = 1.0
	if is_boss and GameCatalog.CORE_ONLY_MODE and act_id >= 2:
		act_boss_mult = float(ACT_BOSS_HP_MULTS.get(mini(act_id, 4), 1.32))
	var endless_mult: float = pow(1.14, float(cw - 30)) if cw > 30 else 1.0
	return base * act_m * boss_norm * act_boss_mult * endless_mult


static func get_wave_enemy_atk_scale(w: int, act_id: int = 1) -> float:
	var cw: int = maxi(1, w)
	var base: float
	if GameCatalog.CORE_ONLY_MODE:
		if cw <= 4:
			base = 1.45 + float(cw - 1) * 0.42
		elif cw == 5:
			base = 3.70
		elif cw <= 9:
			base = 3.90 + float(cw - 6) * 0.35
		else:
			base = 5.40 + float(cw - 10) * 1.25
	else:
		if cw <= 5:
			base = 1.65 + float(cw - 1) * 0.50
		elif cw <= 10:
			base = 3.65 + float(cw - 5) * 0.84
		elif cw <= 20:
			base = 7.85 + float(cw - 10) * 1.66
		else:
			base = 24.45 + float(cw - 20) * 2.55
	var cfg: Dictionary = GameCatalog.get_act_config(act_id)
	var raw_atk_m: float = float(cfg.get("atk_mult", 1.0))
	var act_atk_m: float = 1.0 + (raw_atk_m - 1.0) * get_act_early_ramp(cw)
	var endless_atk_mult: float = pow(1.09, float(cw - 30)) if cw > 30 else 1.0
	return base * act_atk_m * endless_atk_mult

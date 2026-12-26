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
	2: 1.45,
	3: 1.38,
	4: 1.32,
}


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


static func get_wave_enemy_hp_scale(w: int, act_id: int = 1, is_boss: bool = false) -> float:
	var cw: int = maxi(1, w)
	var base: float
	if GameCatalog.CORE_ONLY_MODE:
		if cw <= 4:
			base = 1.70 + float(cw - 1) * 0.65
		elif cw == 5:
			base = 4.80
		elif cw <= 9:
			base = 4.95 + float(cw - 6) * 0.50
		else:
			base = 7.00 + float(cw - 10) * 1.35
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
	var act_m: float = float(cfg.get("hp_mult", 1.0))
	var boss_norm: float = 0.76 if is_boss else 1.0
	var act_boss_mult: float = 1.0
	if is_boss and GameCatalog.CORE_ONLY_MODE and act_id >= 2:
		act_boss_mult = float(ACT_BOSS_HP_MULTS.get(mini(act_id, 4), 1.32))
	return base * act_m * boss_norm * act_boss_mult


static func get_wave_enemy_atk_scale(w: int, act_id: int = 1) -> float:
	var cw: int = maxi(1, w)
	var base: float
	if GameCatalog.CORE_ONLY_MODE:
		if cw <= 4:
			base = 1.45 + float(cw - 1) * 0.35
		elif cw == 5:
			base = 3.30
		elif cw <= 9:
			base = 3.45 + float(cw - 6) * 0.25
		else:
			base = 4.50 + float(cw - 10) * 0.85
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
	return base * float(cfg.get("atk_mult", 1.0))

class_name RunStateSerializer
extends RefCounted

## Snapshot serialization / deserialization for RunState.
## Keeps RunState.gd focused on live run state and gameplay mutations.


static func export_snapshot(rs: Node, current_phase: String = "CLAW") -> Dictionary:
	var ser_roster: Array = []
	for u in rs.roster:
		var gp: Vector2i = u.get("grid_pos", Vector2i(-1, -1))
		var bp: Vector2 = u.get("board_pos", Vector2.ZERO)
		var imps_copy: Array = []
		for imp_v in u.get("imprints", []):
			imps_copy.append(String(imp_v))
		var myth_copy: Array = []
		for mv in u.get("mythic_imprints", []):
			myth_copy.append(String(mv))
		ser_roster.append({
			"uid": int(u.get("uid", 0)),
			"unit_id": String(u.get("unit_id", "")),
			"star": int(u.get("star", 1)),
			"grid_pos": [gp.x, gp.y],
			"has_free_pos": bool(u.get("has_free_pos", false)),
			"board_pos": [bp.x, bp.y],
			"xp": int(u.get("xp", 0)),
			"xp_next": int(u.get("xp_next", rs.XP_TO_STAR2)),
			"branch": String(u.get("branch", "")),
			"pending_branch_choice": bool(u.get("pending_branch_choice", false)),
			"imprints": imps_copy,
			"reborn_trait": String(u.get("reborn_trait", "")),
			"mythic_imprints": myth_copy,
			"bonus_hp": int(u.get("bonus_hp", 0)),
			"bonus_atk": int(u.get("bonus_atk", 0)),
			"bonus_aps": float(u.get("bonus_aps", 0.0)),
			"absorb_count": int(u.get("absorb_count", 0)),
			"overfeed_lv": int(u.get("overfeed_lv", 0)),
		})
	var ser_nodes: Array = []
	for n in rs.next_wave_node_options:
		ser_nodes.append({
			"id": String(n.get("id", "normal")),
			"name": String(n.get("name", "")),
			"tag": String(n.get("tag", "")),
			"desc": String(n.get("desc", "")),
		})
	var ser_relics: Array = []
	for r in rs.relics:
		ser_relics.append(String(r))
	var ser_emblems: Array = []
	for e in rs.forge_emblems:
		ser_emblems.append(String(e))
	return {
		"phase": current_phase,
		"seed_value": rs.seed_value,
		"ascension_level": rs.ascension_level,
		"is_daily_run": rs.is_daily_run,
		"current_act": rs.current_act,
		"wave": rs.wave,
		"max_waves": rs.max_waves,
		"gold": rs.gold,
		"run_gold_earned": rs.run_gold_earned,
		"run_gold_spent": rs.run_gold_spent,
		"booth_hp": rs.booth_hp,
		"max_booth_hp": rs.max_booth_hp,
		"grabs_left": rs.grabs_left,
		"max_deploy_slots": rs.max_deploy_slots,
		"next_uid": rs._next_uid,
		"claw_mods": (rs.claw_mods as Dictionary).duplicate(true),
		"roster": ser_roster,
		"pending_orbs": (rs.pending_orbs as Dictionary).duplicate(true),
		"summon_fragments": rs.summon_fragments,
		"golden_stone_charges": rs.golden_stone_charges,
		"obtained_golden_stone": rs.obtained_golden_stone,
		"claw_parts_pending": rs.claw_parts_pending,
		"pending_junk_buffs": (rs.pending_junk_buffs as Dictionary).duplicate(true),
		"junk_inventory": (rs.junk_inventory as Dictionary).duplicate(true),
		"total_junk_collected": rs.total_junk_collected,
		"fever_gauge": rs.fever_gauge,
		"fever_active": rs.fever_active,
		"pusher_manual_drops_left": rs.pusher_manual_drops_left,
		"pusher_manual_drops_max": rs.pusher_manual_drops_max,
		"relics": ser_relics,
		"prism_pity": rs.prism_pity,
		"prism_jackpot_count": rs.prism_jackpot_count,
		"current_node_type": rs.current_node_type,
		"node_locked_this_wave": rs.node_locked_this_wave,
		"next_wave_node_options": ser_nodes,
		"paid_deploy_slots_bought": rs.paid_deploy_slots_bought,
		"vampire_fang_stacks": rs.vampire_fang_stacks,
		"forge_emblems": ser_emblems,
		"challenge_mode": rs.challenge_mode,
		"endless_mode": rs.endless_mode,
		"reborn_used_this_run": rs.reborn_used_this_run,
		"free_imprint_crafts": rs.free_imprint_crafts,
	}


static func import_snapshot(rs: Node, snap: Dictionary) -> bool:
	if not snap.has("wave") or not snap.has("roster") or typeof(snap.get("roster")) != TYPE_ARRAY:
		return false
	rs.seed_value = int(snap.get("seed_value", 0))
	rs.rng.seed = rs.seed_value
	rs.ascension_level = clampi(int(snap.get("ascension_level", 0)), 0, GameCatalog.MAX_ASCENSION)
	rs.is_daily_run = bool(snap.get("is_daily_run", false))
	rs.current_act = clampi(int(snap.get("current_act", 1)), 1, GameCatalog.MAX_ACTS)
	rs.wave = maxi(1, int(snap.get("wave", 1)))
	rs.max_waves = maxi(1, int(snap.get("max_waves", int(GameCatalog.get_act_config(rs.current_act).get("max_waves", 10)))))
	rs.gold = maxi(0, int(snap.get("gold", 30)))
	rs.run_gold_earned = maxi(0, int(snap.get("run_gold_earned", 0)))
	rs.run_gold_spent = maxi(0, int(snap.get("run_gold_spent", 0)))
	rs.max_booth_hp = maxi(1, int(snap.get("max_booth_hp", 3)))
	rs.booth_hp = clampi(int(snap.get("booth_hp", rs.max_booth_hp)), 1, rs.max_booth_hp)
	rs.grabs_left = maxi(0, int(snap.get("grabs_left", 3)))
	rs.max_deploy_slots = clampi(int(snap.get("max_deploy_slots", 4)), 1, 8)
	rs._next_uid = maxi(1, int(snap.get("next_uid", 1)))

	rs.claw_mods = {
		"power_grip": 0, "l_hook": 0, "precision_laser": 0,
		"magnet_coil": 0, "chaos_shockwave": 0, "swivel": 0,
	}
	var src_mods: Dictionary = snap.get("claw_mods", {}) if typeof(snap.get("claw_mods")) == TYPE_DICTIONARY else {}
	for mk in rs.claw_mods.keys():
		rs.claw_mods[mk] = maxi(0, int(src_mods.get(mk, 0)))

	rs.roster.clear()
	for ru in snap.get("roster", []):
		if typeof(ru) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = ru
		var gp_raw: Variant = d.get("grid_pos", [-1, -1])
		var gp := Vector2i(int(gp_raw[0]), int(gp_raw[1])) if (gp_raw is Array and (gp_raw as Array).size() >= 2) else Vector2i(-1, -1)
		var bp_raw: Variant = d.get("board_pos", [0.0, 0.0])
		var bp := Vector2(float(bp_raw[0]), float(bp_raw[1])) if (bp_raw is Array and (bp_raw as Array).size() >= 2) else Vector2.ZERO
		var imps: Array[String] = []
		for iv in d.get("imprints", []):
			imps.append(String(iv))
		var myth_imp: Array = []
		for mv in d.get("mythic_imprints", []):
			myth_imp.append(String(mv))
		var uid_val := int(d.get("uid", rs._next_uid))
		rs._next_uid = maxi(int(rs._next_uid), uid_val + 1)
		rs.roster.append({
			"uid": uid_val,
			"unit_id": String(d.get("unit_id", "")),
			"star": clampi(int(d.get("star", 1)), 1, 3),
			"grid_pos": gp,
			"has_free_pos": bool(d.get("has_free_pos", false)),
			"board_pos": bp,
			"xp": maxi(0, int(d.get("xp", 0))),
			"xp_next": maxi(1, int(d.get("xp_next", rs.XP_TO_STAR2))),
			"branch": String(d.get("branch", "")),
			"pending_branch_choice": bool(d.get("pending_branch_choice", false)),
			"imprints": imps,
			"reborn_trait": String(d.get("reborn_trait", "")),
			"mythic_imprints": myth_imp,
			"bonus_hp": int(d.get("bonus_hp", 0)),
			"bonus_atk": int(d.get("bonus_atk", 0)),
			"bonus_aps": float(d.get("bonus_aps", 0.0)),
			"absorb_count": maxi(0, int(d.get("absorb_count", 0))),
			"overfeed_lv": maxi(0, int(d.get("overfeed_lv", 0))),
		})

	rs.pending_orbs = {"fire": 0, "frost": 0, "volt": 0, "heal": 0}
	var src_orbs: Dictionary = snap.get("pending_orbs", {}) if typeof(snap.get("pending_orbs")) == TYPE_DICTIONARY else {}
	for ok in rs.pending_orbs.keys():
		rs.pending_orbs[ok] = maxi(0, int(src_orbs.get(ok, 0)))

	rs.summon_fragments = maxi(0, int(snap.get("summon_fragments", 0)))
	rs.golden_stone_charges = maxi(0, int(snap.get("golden_stone_charges", 0)))
	rs.obtained_golden_stone = bool(snap.get("obtained_golden_stone", false))
	rs.claw_parts_pending = maxi(0, int(snap.get("claw_parts_pending", 0)))

	rs.pending_junk_buffs = {"hp": 0, "shield": 0, "aps": 0}
	var src_jb: Dictionary = snap.get("pending_junk_buffs", {}) if typeof(snap.get("pending_junk_buffs")) == TYPE_DICTIONARY else {}
	for jk in rs.pending_junk_buffs.keys():
		rs.pending_junk_buffs[jk] = maxi(0, int(src_jb.get(jk, 0)))

	rs.junk_inventory = {"rock": 0, "can": 0, "rubberduck": 0}
	var src_ji: Dictionary = snap.get("junk_inventory", {}) if typeof(snap.get("junk_inventory")) == TYPE_DICTIONARY else {}
	for jik in rs.junk_inventory.keys():
		rs.junk_inventory[jik] = maxi(0, int(src_ji.get(jik, 0)))

	rs.total_junk_collected = maxi(0, int(snap.get("total_junk_collected", 0)))
	rs.fever_gauge = clampf(float(snap.get("fever_gauge", 0.0)), 0.0, 1.0)
	rs.fever_active = bool(snap.get("fever_active", false))
	rs.pusher_manual_drops_max = maxi(1, int(snap.get("pusher_manual_drops_max", 5)))
	rs.pusher_manual_drops_left = clampi(int(snap.get("pusher_manual_drops_left", rs.pusher_manual_drops_max)), 0, 15)

	rs.relics.clear()
	for rv in snap.get("relics", []):
		var rid := String(rv)
		if rid != "":
			rs.relics.append(rid)
	rs.prism_pity = maxi(0, int(snap.get("prism_pity", 0)))
	rs.prism_jackpot_count = maxi(0, int(snap.get("prism_jackpot_count", 0)))
	rs.current_node_type = String(snap.get("current_node_type", "normal"))
	rs.node_locked_this_wave = bool(snap.get("node_locked_this_wave", false))
	rs.next_wave_node_options.clear()
	for nv in snap.get("next_wave_node_options", []):
		if typeof(nv) == TYPE_DICTIONARY:
			rs.next_wave_node_options.append((nv as Dictionary).duplicate(true))
	rs.paid_deploy_slots_bought = maxi(0, int(snap.get("paid_deploy_slots_bought", 0)))
	rs.vampire_fang_stacks = maxi(0, int(snap.get("vampire_fang_stacks", 0)))
	rs.forge_emblems.clear()
	for ev in snap.get("forge_emblems", []):
		rs.forge_emblems.append(String(ev))
	rs.challenge_mode = String(snap.get("challenge_mode", ""))
	rs.endless_mode = bool(snap.get("endless_mode", false))
	rs.reborn_used_this_run = bool(snap.get("reborn_used_this_run", false))
	rs.free_imprint_crafts = maxi(0, int(snap.get("free_imprint_crafts", 0)))

	rs.run_over_modal_open = false
	rs.blocking_modal_open = false
	EventBus.gold_changed.emit(rs.gold)
	EventBus.hp_changed.emit(rs.booth_hp, rs.max_booth_hp)
	EventBus.wave_changed.emit(rs.wave)
	EventBus.mods_changed.emit()
	EventBus.roster_changed.emit()
	EventBus.pending_orbs_changed.emit()
	EventBus.pusher_items_changed.emit()
	EventBus.pusher_drops_changed.emit(rs.pusher_manual_drops_left, rs.pusher_manual_drops_max)
	return true

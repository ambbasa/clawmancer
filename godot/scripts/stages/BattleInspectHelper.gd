class_name BattleInspectHelper
extends RefCounted

## Stateless builders for BattleStage inspection rings, unit inspect payloads,
## drag-absorb previews, and post-battle summary dictionaries.


static func create_select_ring(vfx_root: Node3D) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.25
	tm.outer_radius = 0.32
	tm.rings = 16
	tm.ring_segments = 6
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ffd859")
	mat.emission_enabled = true
	mat.emission = Color("#ffd859")
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	vfx_root.add_child(ring)
	return ring


static func create_range_ring(vfx_root: Node3D) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.name = "PrepRangeRing"
	var rtm := TorusMesh.new()
	rtm.inner_radius = 0.96
	rtm.outer_radius = 1.00
	rtm.rings = 28
	rtm.ring_segments = 6
	ring.mesh = rtm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.22, 0.74, 0.97, 0.45)
	rmat.emission_enabled = true
	rmat.emission = Color("#38bdf8")
	rmat.emission_energy_multiplier = 1.4
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	vfx_root.add_child(ring)
	return ring


static func create_absorb_hover_label(vfx_root: Node3D) -> Label3D:
	var lbl := Label3D.new()
	lbl.name = "AbsorbHoverLabel"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 34
	lbl.pixel_size = 0.0058
	lbl.modulate = Color("#f5d0fe")
	lbl.outline_modulate = Color("#1e0824")
	lbl.outline_size = 10
	lbl.visible = false
	vfx_root.add_child(lbl)
	return lbl


static func create_focus_ring(vfx_root: Node3D) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.name = "BattleFocusRing"
	var ftm := TorusMesh.new()
	ftm.inner_radius = 0.28
	ftm.outer_radius = 0.38
	ftm.rings = 18
	ftm.ring_segments = 6
	ring.mesh = ftm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color("#ff4d4f")
	fmat.emission_enabled = true
	fmat.emission = Color("#ff9f1c")
	fmat.emission_energy_multiplier = 2.4
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = fmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	vfx_root.add_child(ring)
	return ring


static func build_inspect_info(actor: Dictionary, r_entry: Dictionary, floor_tile_kind: String) -> Dictionary:
	var is_ally := bool(actor.get("ally", true))
	var def_id := String(actor.get("id", ""))
	var def: Dictionary = GameCatalog.UNITS.get(def_id, {}) if is_ally else GameCatalog.ENEMIES.get(def_id, {})
	var rng_val := float(actor.get("range", def.get("range", 1.3)))
	var is_boss := bool(actor.get("is_boss", def.get("is_boss", false)))
	var role := "보스" if is_boss else ("후열 원거리" if rng_val >= 3.0 else ("중거리" if rng_val >= 1.8 else "전열 근접"))
	var hp_val := int(actor.get("max_hp", def.get("hp", 100)))
	var atk_val := int(actor.get("atk", def.get("atk", 10)))
	var aps_val := float(actor.get("aps", def.get("aps", 1.0)))
	var syns_out: Array[Dictionary] = []
	if is_ally:
		var team_syn := RunState.compute_active_synergies()
		var iron_lv := int(team_syn.get("iron", 0))
		var volt_lv := int(team_syn.get("volt", 0))
		if iron_lv >= 2:
			hp_val = int(roundf(float(hp_val) * (1.24 if iron_lv < 4 else 1.52)))
		if volt_lv >= 2:
			aps_val *= (1.16 if volt_lv < 4 else 1.34)
		for sid_v in def.get("synergies", []):
			var sid := String(sid_v)
			var sdef: Dictionary = GameCatalog.SYNERGIES.get(sid, {})
			var cnt := int(team_syn.get(sid, 0))
			var active := cnt >= 2
			var next_tier := 4 if cnt >= 2 else 2
			var summary := String(sdef.get("tier4" if cnt >= 4 else "tier2", sdef.get("desc", "")))
			syns_out.append({
				"id": sid, "name": String(sdef.get("name", sid)),
				"count": cnt, "next_tier": next_tier, "active": active, "summary": summary,
			})
	else:
		var node_hp_m := 1.28 if RunState.current_node_type == "elite" else (0.90 if RunState.current_node_type == "workshop" else 1.0)
		var node_atk_m := 1.18 if RunState.current_node_type == "elite" else (1.12 if RunState.current_node_type == "prism_vault" else 1.0)
		var asc_ramp := 0.45 if RunState.wave <= 1 else (0.70 if RunState.wave == 2 else (0.90 if RunState.wave == 3 else 1.0))
		var raw_asc_atk := RunState.get_ascension_enemy_atk_mult()
		var asc_hp_m := 1.0 + (RunState.get_ascension_enemy_hp_mult() - 1.0) * asc_ramp
		var asc_atk_m := 1.0 + (raw_asc_atk - 1.0) * asc_ramp
		var boss_atk_m := (RunState.get_ascension_boss_atk_mult() / maxf(0.01, raw_asc_atk)) if is_boss else 1.0
		hp_val = int(roundf(float(hp_val) * BalanceTuning.get_wave_enemy_hp_scale(RunState.wave, RunState.current_act, is_boss) * asc_hp_m * node_hp_m))
		atk_val = int(roundf(float(atk_val) * BalanceTuning.get_wave_enemy_atk_scale(RunState.wave, RunState.current_act) * asc_atk_m * node_atk_m * boss_atk_m))
	var r_uid := int(actor.get("roster_uid", -1))
	var br_id := String(r_entry.get("branch", actor.get("branch", "")))
	var br_name := ""
	if is_ally and br_id != "":
		var bdef: Dictionary = (def.get("branches", {}) as Dictionary).get(br_id, {})
		br_name = String(bdef.get("name", br_id))
		var btraits: Array = bdef.get("bonus_traits", [])
		if btraits.is_empty():
			var btrait_single := String(bdef.get("bonus_trait", ""))
			if btrait_single != "":
				btraits = [btrait_single]
		var ts := RunState.compute_active_synergies()
		for bt_v in btraits:
			var btrait := String(bt_v)
			if btrait != "" and GameCatalog.SYNERGIES.has(btrait):
				var already := false
				for se in syns_out:
					if String(se["id"]) == btrait:
						already = true
						break
				if not already:
					var sdef2: Dictionary = GameCatalog.SYNERGIES[btrait]
					var cnt2 := int(ts.get(btrait, 0))
					syns_out.append({
						"id": btrait, "name": String(sdef2.get("name", btrait)),
						"count": cnt2, "next_tier": 4 if cnt2 >= 2 else 2, "active": cnt2 >= 2,
						"summary": String(sdef2.get("tier4" if cnt2 >= 4 else "tier2", sdef2.get("desc", ""))),
					})
	var imp_labels: Array[String] = []
	var myth_list: Array = r_entry.get("mythic_imprints", actor.get("mythic_imprints", [])) as Array
	for iv in r_entry.get("imprints", actor.get("imprints", [])):
		var iid := String(iv)
		var idef: Dictionary = GameCatalog.get_imprint_def(iid)
		var iname := String(idef.get("name", iid))
		var prefix := ""
		if myth_list.has(iid):
			prefix += "✦ "
		if GameCatalog.is_legendary_imprint(iid):
			prefix += "★ "
		imp_labels.append(prefix + iname)
	var rb_id := String(r_entry.get("reborn_trait", actor.get("reborn_trait", "")))
	var rb_def: Dictionary = GameCatalog.get_reborn_trait_def(rb_id) if rb_id != "" else {}
	var special_txt := String(def.get("special", "WAVE %d %s 적군" % [RunState.wave, role]))
	return {
		"ally": is_ally,
		"id": def_id,
		"roster_uid": r_uid,
		"name": String(def.get("name", def_id)),
		"star": int(actor.get("star", 1)),
		"is_boss": is_boss,
		"bench": bool(actor.get("bench_preview", false)),
		"role": String(def.get("role_label", role)),
		"hp": hp_val,
		"atk": atk_val,
		"aps": aps_val,
		"range": rng_val,
		"synergies": syns_out,
		"special": special_txt,
		"skill_name": String(def.get("skill_name", "")),
		"skill_desc": String(def.get("skill_desc", "")),
		"star3_desc": String(def.get("star3_desc", "")),
		"aura_desc": String(def.get("aura_desc", "")),
		"target_rule": String(def.get("target_rule", "nearest")),
		"branch": br_id,
		"branch_name": br_name,
		"pending_branch_choice": bool(r_entry.get("pending_branch_choice", false)),
		"imprints": imp_labels,
		"reborn_trait": rb_id,
		"reborn_name": String(rb_def.get("name", "")),
		"reborn_desc": String(rb_def.get("desc", "")),
		"xp": int(r_entry.get("xp", 0)),
		"xp_next": int(r_entry.get("xp_next", RunState.XP_TO_STAR2)),
		"junk_count": RunState.get_total_junk_inventory(),
		"roster_count": RunState.roster.size(),
		"floor_tile": floor_tile_kind,
	}


static func build_drag_absorb_preview(
	drag_uid: int,
	drag_entry: Dictionary,
	hit_target: Dictionary,
	target_entry: Dictionary,
	absorb_target_uid: int,
	force_board_absorb: bool
) -> Dictionary:
	var best_uid := int(hit_target["uid"])
	var best_pos: Vector3 = hit_target["pos"]
	# If user tapped "흡수 강화" on hero A and dragged A onto B, absorb B INTO A cleanly
	var keeper_uid := best_uid
	var sac_uid := drag_uid
	var keeper_entry := target_entry
	var sac_entry := drag_entry
	if absorb_target_uid == drag_uid and best_uid != drag_uid:
		keeper_uid = drag_uid
		sac_uid = best_uid
		keeper_entry = drag_entry
		sac_entry = target_entry
	var sac_on_board := (sac_entry["grid_pos"] as Vector2i).x >= 0
	var same_kind := String(keeper_entry["unit_id"]) == String(sac_entry["unit_id"])
	# v2.5: Mobile-friendly merge rule — Bench->Any OR Board->Board SAME hero always merges without Shift!
	# Board->Board DIFFERENT hero preserves Swap unless in Absorb mode / Shift held.
	if sac_on_board:
		if RunState.get_deployed_units().size() <= 1:
			return {}
		if not same_kind and not force_board_absorb:
			return {}
	var sac_star := int(sac_entry.get("star", 1))
	var gain_xp := 5 if sac_star >= 2 else (2 if same_kind else 1)
	if RunState.wave >= 21:
		gain_xp = int(roundf(float(gain_xp) * 1.5))
	if RunState.has_relic("glutton_spoon"):
		gain_xp = int(roundf(float(gain_xp) * 1.5))
	var gain_hp := (24 if sac_star >= 2 else 14) + int(sac_entry.get("bonus_hp", 0)) / 2
	var gain_atk := (6 if sac_star >= 2 else 3) + int(sac_entry.get("bonus_atk", 0)) / 2
	var cur_star := int(keeper_entry.get("star", 1))
	var cur_xp := int(keeper_entry.get("xp", 0))
	var xp_goal := RunState.XP_TO_STAR2 if cur_star == 1 else (RunState.XP_TO_STAR3 if cur_star == 2 else RunState.XP_PER_OVERFEED)
	var will_evolve_2 := (cur_star == 1 and cur_xp + gain_xp >= RunState.XP_TO_STAR2)
	var will_star_3 := (cur_star == 2 and cur_xp + gain_xp >= RunState.XP_TO_STAR3) or (cur_star == 1 and cur_xp + gain_xp >= RunState.XP_TO_STAR2 + RunState.XP_TO_STAR3)
	var will_overfeed := (cur_star >= 3 and cur_xp + gain_xp >= RunState.XP_PER_OVERFEED)
	var prefix := "★ 합체 강화!" if same_kind else "★ 흡수 강화!"
	var suffix := " → ★★★ 각성!" if will_star_3 else (" → ★★ 진화!" if will_evolve_2 else (" → 초월 +10%!" if will_overfeed else " (%d/%d)" % [cur_xp + gain_xp, xp_goal]))
	var k_def: Dictionary = GameCatalog.UNITS.get(String(keeper_entry.get("unit_id", "")), {})
	var base_hp := int(k_def.get("hp", 100)) + int(keeper_entry.get("bonus_hp", 0))
	var base_atk := int(k_def.get("atk", 10)) + int(keeper_entry.get("bonus_atk", 0))
	return {
		"target_uid": keeper_uid,
		"sacrifice_uid": sac_uid,
		"target_pos": best_pos,
		"gain_xp": gain_xp,
		"gain_hp": gain_hp,
		"gain_atk": gain_atk,
		"same_kind": same_kind,
		"will_evolve_2": will_evolve_2,
		"will_star_3": will_star_3,
		"label": "%s HP %d→%d · ATK %d→%d%s" % [
			prefix, base_hp, base_hp + gain_hp, base_atk, base_atk + gain_atk, suffix,
		],
	}


static func build_battle_summary(
	victory: bool,
	battle_timer: float,
	actors: Array[Dictionary],
	dps_totals: Dictionary,
	ally_damage_taken: Dictionary,
	first_fallen_name: String,
	dps_casts: Dictionary = {},
	imprint_procs: Dictionary = {}
) -> Dictionary:
	var name_map := {}
	for a in actors:
		if bool(a.get("ally", false)):
			var key := String(a.get("dps_key", String(a.get("id", ""))))
			if not name_map.has(key):
				name_map[key] = String(GameCatalog.UNITS.get(String(a.get("id", "")), {}).get("name", String(a.get("label", key))))
	var best_d_name := "-"
	var best_d_val := 0
	var best_d_casts := 0
	var total_d_sum := 0
	var total_casts := 0
	for ck in dps_casts.keys():
		total_casts += int(dps_casts[ck])
	var dealer_rows: Array[Dictionary] = []
	for k in dps_totals.keys():
		var v := int(dps_totals[k])
		var cv := int(dps_casts.get(String(k), 0))
		if v > 0:
			total_d_sum += v
			dealer_rows.append({"name": String(name_map.get(String(k), String(k))), "dmg": v, "casts": cv})
		if v > best_d_val:
			best_d_val = v
			best_d_name = String(name_map.get(String(k), String(k)))
			best_d_casts = cv
	dealer_rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["dmg"]) > int(y["dmg"]))
	var top_dealers: Array[Dictionary] = []
	var denom := maxi(1, total_d_sum)
	for di in range(mini(3, dealer_rows.size())):
		var dr := dealer_rows[di]
		top_dealers.append({
			"name": String(dr["name"]),
			"dmg": int(dr["dmg"]),
			"casts": int(dr.get("casts", 0)),
			"pct": clampi(int(roundf(float(dr["dmg"]) * 100.0 / float(denom))), 1, 100),
		})
	var best_t_name := "-"
	var best_t_val := 0
	var total_t_sum := 0
	for k in ally_damage_taken.keys():
		var v := int(ally_damage_taken[k])
		if v > 0:
			total_t_sum += v
		if v > best_t_val:
			best_t_val = v
			best_t_name = String(name_map.get(String(k), String(k)))
	var top_tank := {}
	if best_t_val > 0:
		top_tank = {
			"name": best_t_name,
			"dmg": best_t_val,
			"pct": clampi(int(roundf(float(best_t_val) * 100.0 / float(maxi(1, total_t_sum)))), 1, 100),
		}
	var deployed_cnt := 0
	for ru in RunState.roster:
		if bool(ru.get("deployed", false)):
			deployed_cnt += 1
	var ally_total := 0
	var ally_alive := 0
	var enemy_medic_alive := false
	var enemy_flanker_alive := false
	for a in actors:
		if bool(a.get("is_drone", false)) or bool(a.get("is_clone", false)):
			continue
		if bool(a.get("ally", false)):
			ally_total += 1
			if float(a.get("hp", 0.0)) > 0.0:
				ally_alive += 1
		elif float(a.get("hp", 0.0)) > 0.0:
			var eid := String(a.get("id", ""))
			if eid == "enemy_mold":
				enemy_medic_alive = true
			elif eid == "enemy_dust":
				enemy_flanker_alive = true
	var syn_counts := RunState.compute_active_synergies()
	var near_syn_name := ""
	for sk in ["iron", "fire", "frost", "volt"]:
		if int(syn_counts.get(sk, 0)) == 1:
			near_syn_name = String(GameCatalog.SYNERGIES.get(sk, {}).get("name", sk))
			break
	var defeat_tip := ""
	var tactical_note := ""
	if not victory:
		if deployed_cnt < RunState.max_deploy_slots and RunState.roster.size() > deployed_cnt:
			defeat_tip = "진단: 빈 배치 슬롯(%d/%d) — 대기석 유닛을 배치하세요" % [deployed_cnt, RunState.max_deploy_slots]
		elif near_syn_name != "":
			defeat_tip = "진단: [%s] 1명만 더 배치하면 시너지 발동!" % near_syn_name
		elif first_fallen_name in ["별빛 궁수", "화염 마도사"]:
			defeat_tip = "진단: 후열(%s) 선이탈 — 전열 탱커·방벽 타일로 보호하세요" % first_fallen_name
		elif enemy_medic_alive:
			defeat_tip = "진단: 적 수리병 생존 — 궁수·성전사로 후열을 먼저 자르세요"
		elif enemy_flanker_alive:
			defeat_tip = "진단: 적 암살자 후열 교란 — 방벽 타일·탱커로 시선을 끄세요"
		elif RunState.get_active_synergies().is_empty():
			defeat_tip = "진단: 같은 계열 유닛 2종 이상 배치해 시너지를 활성화하세요"
		else:
			defeat_tip = "진단: 탱커 전열 배치 + 주력 영웅 +10강(★2 전직) 우선"
		tactical_note = defeat_tip
	else:
		var v_parts: PackedStringArray = []
		if ally_total > 0:
			v_parts.append("생존 %d/%d" % [ally_alive, ally_total])
		if deployed_cnt < RunState.max_deploy_slots and RunState.roster.size() > deployed_cnt:
			v_parts.append("빈 슬롯 %d/%d" % [deployed_cnt, RunState.max_deploy_slots])
		elif near_syn_name != "":
			v_parts.append("[%s] +1 시너지 임박" % near_syn_name)
		tactical_note = " · ".join(v_parts)
	var active_syn_parts: PackedStringArray = []
	for sk_a in syn_counts.keys():
		var sc_a := int(syn_counts[sk_a])
		var thr := 1 if String(sk_a) in ["clockwork", "jackpot"] else 2
		if sc_a >= thr:
			var sn := String(GameCatalog.SYNERGIES.get(String(sk_a), {}).get("name", String(sk_a)))
			active_syn_parts.append("%s(%d)" % [sn, sc_a])
	var active_synergies_label := " · ".join(active_syn_parts)
	var avg_casts_per_ally := float(total_casts) / float(maxi(1, ally_total))
	var top_engine_id := ""
	var top_engine_cnt := 0
	for pk in imprint_procs.keys():
		var pc := int(imprint_procs[pk])
		if pc > top_engine_cnt:
			top_engine_cnt = pc
			top_engine_id = String(pk)
	var top_engine_label := ""
	if top_engine_id != "" and top_engine_cnt > 0:
		var edef := GameCatalog.get_imprint_def(top_engine_id)
		var rdef := GameCatalog.get_reborn_trait_def(top_engine_id)
		var rel_def: Dictionary = GameCatalog.RELICS.get(top_engine_id, {})
		if not edef.is_empty():
			var ename := String(edef.get("name", top_engine_id))
			top_engine_label = "핵심 엔진: %s%s %d회" % ["★ " if GameCatalog.is_legendary_imprint(top_engine_id) else "", ename, top_engine_cnt]
		elif not rdef.is_empty():
			top_engine_label = "핵심 엔진: ❖ %s %d회" % [String(rdef.get("name", top_engine_id)), top_engine_cnt]
		elif not rel_def.is_empty():
			top_engine_label = "핵심 엔진: ◆ %s %d회" % [String(rel_def.get("name", top_engine_id)), top_engine_cnt]
		else:
			top_engine_label = "핵심 엔진: %s %d회" % [top_engine_id, top_engine_cnt]
	return {
		"victory": victory,
		"duration": battle_timer,
		"mvp_dealer_name": best_d_name,
		"mvp_dealer_dmg": best_d_val,
		"mvp_dealer_casts": best_d_casts,
		"total_casts": total_casts,
		"avg_casts_per_ally": avg_casts_per_ally,
		"active_synergies_label": active_synergies_label,
		"top_engine_label": top_engine_label,
		"mvp_tank_name": best_t_name,
		"mvp_tank_dmg": best_t_val,
		"first_fallen_name": first_fallen_name,
		"defeat_tip": defeat_tip,
		"tactical_note": tactical_note,
		"ally_alive": ally_alive,
		"ally_total": ally_total,
		"top_dealers": top_dealers,
		"top_tank": top_tank,
	}

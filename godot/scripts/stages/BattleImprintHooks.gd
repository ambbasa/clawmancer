class_name BattleImprintHooks
extends RefCounted

const RelicHooks = preload("res://scripts/stages/BattleRelicHooks.gd")

## v8.0 Slice 2: Loop-safe combat hooks for all 15 Legendary (Tier-2) Imprints.
## Every mana refund preserves mana_lock_t; reactive/burn triggers use ICD cooldowns.


static func record_proc(procs: Dictionary, imp_id: String) -> void:
	if imp_id == "":
		return
	procs[imp_id] = int(procs.get(imp_id, 0)) + 1
	var ldef: Dictionary = GameCatalog.LEGENDARY_IMPRINTS.get(imp_id, {})
	if not ldef.is_empty():
		var lname := String(ldef.get("name", imp_id))
		var lcol: Color = ldef.get("color", Color("#fde047"))
		EventBus.engine_proc_triggered.emit(imp_id, "★ " + lname, lcol)


static func imprint_mult(a: Dictionary, imp_id: String) -> float:
	var myth: Array = a.get("mythic_imprints", []) as Array
	if myth.has(imp_id):
		return GameCatalog.MYTHIC_ENCHANT_MULT
	return 1.0


static func apply_opening(a: Dictionary) -> void:
	var imps: Array = a.get("imprints", [])
	if imps.is_empty():
		return
	if imps.has("overheat_furnace"):
		a["max_mana"] = float(a.get("max_mana", 0.0)) + 18.0
	if imps.has("bloodthorn_plate"):
		a["thorns"] = int(a.get("thorns", 0)) + int(roundf(10.0 * imprint_mult(a, "bloodthorn_plate")))
	if imps.has("superconductor_storm"):
		a["crit_chance"] = float(a.get("crit_chance", 0.12)) + 0.15 * imprint_mult(a, "superconductor_storm")
	if imps.has("clockwork_bastion"):
		a["shield"] = int(a.get("shield", 0)) + int(roundf(36.0 * imprint_mult(a, "clockwork_bastion")))
	if imps.has("gilded_thunder"):
		a["crit_chance"] = float(a.get("crit_chance", 0.12)) + 0.15 * imprint_mult(a, "gilded_thunder")
	if imps.has("perpetual_core"):
		a["mana"] = minf(float(a.get("max_mana", 0.0)), float(a.get("mana", 0.0)) + 15.0 * imprint_mult(a, "perpetual_core"))
	if imps.has("magma_carapace"):
		a["thorns"] = int(a.get("thorns", 0)) + int(roundf(6.0 * imprint_mult(a, "magma_carapace")))
	if imps.has("shadow_predator"):
		var new_mhp := maxi(30, int(roundf(float(a.get("max_hp", 100)) * 0.80)))
		a["max_hp"] = new_mhp
		a["hp"] = mini(int(a.get("hp", new_mhp)), new_mhp)
	if imps.has("reactive_aegis"):
		var new_sh := int(a.get("shield", 0)) + int(roundf(42.0 * imprint_mult(a, "reactive_aegis")))
		a["shield"] = new_sh
		a["_reactive_shield_peak"] = maxi(int(a.get("_reactive_shield_peak", 0)), new_sh)
	if imps.has("glacial_ward"):
		a["shield"] = int(a.get("shield", 0)) + int(roundf(65.0 * imprint_mult(a, "glacial_ward")))


static func get_effective_atk(a: Dictionary) -> int:
	var base := maxi(1, int(a.get("atk", 1)))
	var imps: Array = a.get("imprints", [])
	var bonus := 0
	if imps.has("clockwork_bastion"):
		var sh := int(a.get("shield", 0))
		if sh > 0:
			var cb_m := imprint_mult(a, "clockwork_bastion")
			bonus = mini(base * 3, int(roundf(float(sh) * 0.45 * cb_m)))
	var gd_mult := minf(2.20, float(a.get("gold_dist_dmg_mult", 1.0)))
	return maxi(1, int(roundf(float(base + bonus) * gd_mult)))


static func get_effective_aps_mult(a: Dictionary) -> float:
	var mult := 1.0
	var p_stacks := mini(4, int(a.get("perpetual_haste_stacks", 0)))
	if p_stacks > 0:
		mult *= 1.0 + 0.12 * float(p_stacks)
	if float(a.get("bio_haste_t", 0.0)) > 0.0:
		mult *= 1.25
	if not bool(a.get("ally", false)) and float(a.get("glacial_aura_t", 0.0)) > 0.0:
		mult *= 0.65
	return mult


static func on_skill_cast(
	caster: Dictionary,
	actors: Array[Dictionary],
	overtime: bool,
	board_scale: float,
	adj_dist: float,
	damage_fn: Callable,
	ring_fn: Callable,
	floater_fn: Callable,
	sync_hp_fn: Callable,
	gain_mana_fn: Callable,
	procs: Dictionary
) -> void:
	var imps: Array = caster.get("imprints", [])
	if imps.is_empty():
		return
	var c_node: Node3D = caster.get("node") as Node3D
	var cp: Vector3 = c_node.position if is_instance_valid(c_node) else Vector3.ZERO
	var eff_atk := get_effective_atk(caster)

	if imps.has("overheat_furnace"):
		record_proc(procs, "overheat_furnace")
		var of_m := imprint_mult(caster, "overheat_furnace")
		var hit_any := false
		for e in actors:
			if bool(e.get("ally", false)) or not bool(e.get("alive", false)):
				continue
			var st := int(e.get("burn_stacks", 0))
			if st <= 0:
				continue
			hit_any = true
			var next_st := mini(12, st * 2)
			e["burn_stacks"] = next_st
			var burst := maxi(10, int(roundf(float(next_st) * float(eff_atk) * 0.18 * of_m)))
			if bool(e.get("is_boss", false)):
				burst = mini(burst, mini(260, maxi(20, int(roundf(float(e.get("max_hp", 100)) * 0.08 * of_m)))))
			var en: Node3D = e.get("node") as Node3D
			var ep: Vector3 = en.position if is_instance_valid(en) else cp
			damage_fn.call(e, burst, "fire", (ep - cp).normalized() if ep != cp else Vector3.UP, caster)
		if hit_any:
			ring_fn.call(cp + Vector3(0.0, 0.28, 0.0), Color("#fb923c"), 0.35, 2.8, 0.34)
			floater_fn.call(cp + Vector3(0.0, 1.56, 0.0), "★ 과열 용광로!", "fire")

	if imps.has("clockwork_bastion"):
		record_proc(procs, "clockwork_bastion")
		var cb_sh := int(roundf(28.0 * imprint_mult(caster, "clockwork_bastion")))
		caster["shield"] = int(caster.get("shield", 0)) + cb_sh
		sync_hp_fn.call(caster)
		ring_fn.call(cp + Vector3(0.0, 0.20, 0.0), Color("#38bdf8"), 0.22, 1.05, 0.28)
		floater_fn.call(cp + Vector3(0.0, 1.48, 0.0), "+%d 태엽방벽!" % cb_sh, "shield")

	if imps.has("perpetual_core"):
		record_proc(procs, "perpetual_core")
		var pc_m := imprint_mult(caster, "perpetual_core")
		var pc_refund := minf(35.0, 20.0 * pc_m)
		var max_m := float(caster.get("max_mana", 0.0))
		# Keep mana_lock_t untouched to guarantee zero infinite cast loops.
		caster["mana"] = minf(max_m, float(caster.get("mana", 0.0)) + pc_refund)
		caster["perpetual_haste_stacks"] = mini(4, int(caster.get("perpetual_haste_stacks", 0)) + 1)
		for nb in actors:
			if not bool(nb.get("ally", false)) or not bool(nb.get("alive", false)) or nb == caster:
				continue
			var nbn: Node3D = nb.get("node") as Node3D
			if is_instance_valid(nbn) and is_instance_valid(c_node) and nbn.position.distance_to(cp) <= adj_dist * board_scale:
				gain_mana_fn.call(nb, pc_refund)
				sync_hp_fn.call(nb)
		floater_fn.call(cp + Vector3(0.0, 1.62, 0.0), "★ 태엽 환급 +%d!" % int(roundf(pc_refund)), "volt")

	if imps.has("bio_clockwork"):
		record_proc(procs, "bio_clockwork")
		var bc_m := imprint_mult(caster, "bio_clockwork")
		var wounded: Array[Dictionary] = []
		for al in actors:
			if bool(al.get("ally", false)) and bool(al.get("alive", false)):
				wounded.append(al)
		wounded.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var rx := float(x.get("hp", 0)) / maxf(1.0, float(x.get("max_hp", 1)))
			var ry := float(y.get("hp", 0)) / maxf(1.0, float(y.get("max_hp", 1)))
			return rx < ry
		)
		for wi in range(mini(2, wounded.size())):
			var al2: Dictionary = wounded[wi]
			var heal := maxi(4, int(roundf(float(al2.get("max_hp", 100)) * 0.18 * bc_m)))
			var gained_bc := RelicHooks.apply_ally_heal(al2, heal, overtime)
			al2["bio_haste_t"] = 3.0
			sync_hp_fn.call(al2)
			var wn: Node3D = al2.get("node") as Node3D
			if is_instance_valid(wn):
				floater_fn.call(wn.position + Vector3(0.0, 1.38, 0.0), "+%d 생체!" % gained_bc, "heal")

	if imps.has("golden_distributor") and int(RunState.gold) >= 1:
		var spend := mini(8, maxi(1, int(floor(float(RunState.gold) * 0.05))))
		if spend > int(RunState.gold):
			spend = int(RunState.gold)
		if spend > 0:
			record_proc(procs, "golden_distributor")
			var gd_m := imprint_mult(caster, "golden_distributor")
			RunState.add_gold(-spend)
			for al3 in actors:
				if bool(al3.get("ally", false)) and bool(al3.get("alive", false)):
					al3["shield"] = int(al3.get("shield", 0)) + int(roundf(float(spend * 12) * gd_m))
					al3["gold_dist_dmg_mult"] = minf(2.20, float(al3.get("gold_dist_dmg_mult", 1.0)) + float(spend) * 0.06 * gd_m)
					sync_hp_fn.call(al3)
			floater_fn.call(cp + Vector3(0.0, 1.66, 0.0), "★ 황금 분배 -%dG!" % spend, "volt")


static func on_burn_detonated(
	source: Dictionary,
	actors: Array[Dictionary],
	overtime: bool,
	floater_fn: Callable,
	sync_hp_fn: Callable,
	procs: Dictionary
) -> void:
	if not source.is_empty() and bool(source.get("ally", false)) and bool(source.get("alive", false)):
		var s_imps: Array = source.get("imprints", [])
		if s_imps.has("magma_carapace"):
			record_proc(procs, "magma_carapace")
			var mc_m := imprint_mult(source, "magma_carapace")
			var heal_m := maxi(4, int(roundf(float(source.get("max_hp", 100)) * 0.15 * mc_m)))
			var gained_mc := RelicHooks.apply_ally_heal(source, heal_m, overtime)
			sync_hp_fn.call(source)
			var sn: Node3D = source.get("node") as Node3D
			if is_instance_valid(sn):
				floater_fn.call(sn.position + Vector3(0.0, 1.40, 0.0), "+%d 용암!" % gained_mc, "heal")

	var alch_holder: Dictionary = {}
	if not source.is_empty() and (source.get("imprints", []) as Array).has("alchemical_flame"):
		alch_holder = source
	else:
		for al in actors:
			if bool(al.get("ally", false)) and bool(al.get("alive", false)) and (al.get("imprints", []) as Array).has("alchemical_flame"):
				alch_holder = al
				break
	if not alch_holder.is_empty():
		var cur_stacks := int(alch_holder.get("alch_flame_stacks", 0))
		if cur_stacks < 6:
			record_proc(procs, "alchemical_flame")
			var af_m := imprint_mult(alch_holder, "alchemical_flame")
			var g_af := int(roundf(3.0 * af_m))
			alch_holder["alch_flame_stacks"] = cur_stacks + 1
			RunState.add_gold(g_af)
			var atk_af := 1.0 + 0.06 * af_m
			for al2 in actors:
				if bool(al2.get("ally", false)) and bool(al2.get("alive", false)):
					al2["atk"] = int(roundf(float(al2.get("atk", 1)) * atk_af))
			var hn: Node3D = alch_holder.get("node") as Node3D
			if is_instance_valid(hn):
				floater_fn.call(hn.position + Vector3(0.0, 1.48, 0.0), "+%dG 연금화염!" % g_af, "volt")


static func on_enemy_killed_legendary(
	killer: Dictionary,
	target: Dictionary,
	was_crit: bool,
	in_skill_cast: bool,
	floater_fn: Callable,
	sync_hp_fn: Callable,
	procs: Dictionary
) -> void:
	if killer.is_empty() or not bool(killer.get("ally", false)):
		return
	var imps: Array = killer.get("imprints", [])
	if imps.is_empty():
		return
	var kn: Node3D = killer.get("node") as Node3D
	var kp: Vector3 = kn.position if is_instance_valid(kn) else Vector3.ZERO
	if imps.has("gilded_thunder") and was_crit:
		record_proc(procs, "gilded_thunder")
		RunState.bank_battle_fever_coins(1)
		floater_fn.call(kp + Vector3(0.0, 1.56, 0.0), "+1 코인!", "volt")
	if imps.has("shadow_predator"):
		record_proc(procs, "shadow_predator")
		var sp_m := imprint_mult(killer, "shadow_predator")
		var sh_gain := maxi(8, int(roundf(float(target.get("max_hp", 100)) * 0.18 * sp_m)))
		killer["shield"] = mini(int(killer.get("max_hp", 100)), int(killer.get("shield", 0)) + sh_gain)
		sync_hp_fn.call(killer)
		floater_fn.call(kp + Vector3(0.0, 1.42, 0.0), "+%d 그림자!" % sh_gain, "shield")
	if imps.has("arcane_executioner") and in_skill_cast and not bool(killer.get("_arcane_exec_refunded", false)):
		record_proc(procs, "arcane_executioner")
		killer["_arcane_exec_refunded"] = true
		var ae_m := imprint_mult(killer, "arcane_executioner")
		var ae_ratio := minf(0.95, 0.70 * ae_m)
		var max_m := float(killer.get("max_mana", 0.0))
		# Keep mana_lock_t untouched so rapid re-casts stay bounded.
		killer["mana"] = minf(max_m, float(killer.get("mana", 0.0)) + max_m * ae_ratio)
		sync_hp_fn.call(killer)
		floater_fn.call(kp + Vector3(0.0, 1.60, 0.0), "★ 마나 %d%% 반환!" % int(roundf(ae_ratio * 100.0)), "volt")

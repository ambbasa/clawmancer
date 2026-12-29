class_name BattleRelicHooks
extends RefCounted

## v8.0 Slice 4: Loop-safe combat hooks for all 24 Rule-Bending Relics across 5 Archetypes.
## Preserves strict determinism, ICD guards, and zero recursive skill/damage loops.


static func record_proc(procs: Dictionary, relic_id: String) -> void:
	if relic_id == "":
		return
	procs[relic_id] = int(procs.get(relic_id, 0)) + 1
	var rdef: Dictionary = GameCatalog.RELICS.get(relic_id, {})
	if not rdef.is_empty():
		var rname := String(rdef.get("name", relic_id))
		var rcol: Color = rdef.get("color", Color("#fde047"))
		EventBus.engine_proc_triggered.emit(relic_id, "◆ " + rname, rcol)


static func apply_ally_heal(actor: Dictionary, raw_heal: int, overtime: bool) -> int:
	if actor.is_empty() or not bool(actor.get("alive", false)) or raw_heal <= 0:
		return 0
	var eff := maxi(1, int(raw_heal / 2)) if overtime else maxi(1, raw_heal)
	var max_hp := maxi(1, int(actor.get("max_hp", 100)))
	if RunState.has_relic("compressed_armor"):
		var sh_gain := int(roundf(float(eff) * 2.0))
		actor["shield"] = mini(max_hp * 2, int(actor.get("shield", 0)) + sh_gain)
		return sh_gain
	actor["hp"] = mini(max_hp, int(actor.get("hp", 0)) + eff)
	return eff


static func is_highest_atk_ally(actor: Dictionary, actors: Array[Dictionary]) -> bool:
	if not bool(actor.get("ally", false)) or bool(actor.get("is_drone", false)):
		return false
	var my_atk := int(actor.get("atk", 0))
	for other in actors:
		if other == actor or not bool(other.get("ally", false)) or not bool(other.get("alive", false)) or bool(other.get("is_drone", false)):
			continue
		if int(other.get("atk", 0)) > my_atk:
			return false
	return true


static func apply_battle_openers(
	actors: Array[Dictionary],
	board_scale: float,
	tile_size: float,
	damage_fn: Callable,
	ring_fn: Callable,
	floater_fn: Callable,
	sync_hp_fn: Callable,
	procs: Dictionary,
	proj_fn: Callable = Callable()
) -> void:
	if RunState.relics.is_empty():
		return
	var allies: Array[Dictionary] = []
	var enemies: Array[Dictionary] = []
	for a in actors:
		if bool(a.get("bench_preview", false)) or not bool(a.get("alive", true)):
			continue
		if bool(a.get("ally", false)):
			allies.append(a)
		else:
			enemies.append(a)
	if allies.is_empty():
		return

	var has_debt := RunState.has_relic("debt_contract") and int(RunState.gold) < 0
	var debt_mult := 1.0 + 0.12 * float(int(absi(int(RunState.gold)) / 10)) if has_debt else 1.0
	var has_compound := RunState.has_relic("compound_crown") and float(RunState.compound_crown_hp_pct) > 0.0
	var compound_hp_m := 1.0 + minf(0.60, float(RunState.compound_crown_hp_pct)) if has_compound else 1.0
	var has_broken := RunState.has_relic("broken_spring")
	var has_overclock := RunState.has_relic("overclock_battery")
	var has_pendulum := RunState.has_relic("spiked_pendulum")
	var has_guardian := RunState.has_relic("guardian_pact")
	var has_rage := RunState.has_relic("rage_whiff") and int(RunState.rage_whiff_stacks) > 0
	var rage_st := mini(4, int(RunState.rage_whiff_stacks))
	var has_avalanche := RunState.has_relic("pusher_avalanche") and int(RunState.pusher_wave_coins_scored) >= 5
	var ava_steps := mini(10, int(RunState.pusher_wave_coins_scored / 5))
	var has_hook := RunState.has_relic("heavy_hook_buff")
	var hook_lvs := mini(18, RunState.get_total_claw_mod_levels()) if has_hook else 0

	if has_debt:
		record_proc(procs, "debt_contract")
	if has_compound:
		record_proc(procs, "compound_crown")
	if has_broken:
		record_proc(procs, "broken_spring")
	if has_overclock:
		record_proc(procs, "overclock_battery")
	if has_pendulum:
		record_proc(procs, "spiked_pendulum")
	if has_guardian:
		record_proc(procs, "guardian_pact")
	if has_rage:
		record_proc(procs, "rage_whiff")
	if has_avalanche:
		record_proc(procs, "pusher_avalanche")
	if has_hook and hook_lvs > 0:
		record_proc(procs, "heavy_hook_buff")

	for a in allies:
		if has_compound:
			var nmh := maxi(20, int(roundf(float(a.get("max_hp", 100)) * compound_hp_m)))
			a["max_hp"] = nmh
			a["hp"] = nmh
		if has_hook and hook_lvs > 0:
			var h_m := 1.0 + 0.05 * float(hook_lvs)
			var a_m := 1.0 + 0.03 * float(hook_lvs)
			var nh2 := maxi(20, int(roundf(float(a.get("max_hp", 100)) * h_m)))
			a["max_hp"] = nh2
			a["hp"] = nh2
			a["atk"] = maxi(1, int(roundf(float(a.get("atk", 1)) * a_m)))
		if has_debt:
			a["atk"] = maxi(1, int(roundf(float(a.get("atk", 1)) * debt_mult)))
		if has_rage:
			a["atk"] = maxi(1, int(roundf(float(a.get("atk", 1)) * (1.0 + 0.15 * float(rage_st)))))
			a["crit_chance"] = float(a.get("crit_chance", 0.12)) + 0.15 * float(rage_st)
		if has_avalanche:
			a["shield"] = int(a.get("shield", 0)) + 18 * ava_steps
			a["aps"] = float(a.get("aps", 1.0)) * (1.0 + 0.04 * float(ava_steps))
		if has_guardian:
			var an: Node3D = a.get("node") as Node3D
			var is_front := is_instance_valid(an) and an.position.x >= -tile_size * 1.65
			if is_front:
				var fmh := maxi(20, int(roundf(float(a.get("max_hp", 100)) * 1.45)))
				a["max_hp"] = fmh
				a["hp"] = fmh
			else:
				var bmh := maxi(20, int(roundf(float(a.get("max_hp", 100)) * 0.80)))
				a["max_hp"] = bmh
				a["hp"] = mini(int(a.get("hp", bmh)), bmh)
				a["atk"] = maxi(1, int(roundf(float(a.get("atk", 1)) * 1.35)))
		if has_pendulum:
			if not bool(a.get("reborn_zero_armor", false)):
				a["armor"] = int(a.get("armor", 0)) + 10
			var arm_v := 0 if bool(a.get("reborn_zero_armor", false)) else int(a.get("armor", 0))
			a["thorns"] = int(a.get("thorns", 0)) + int(roundf(float(arm_v) * 0.60))
		if has_broken and float(a.get("max_mana", 0.0)) > 0.0:
			a["max_mana"] = 38.0
			a["mana"] = minf(38.0, float(a.get("mana", 0.0)))
		if has_overclock and float(a.get("max_mana", 0.0)) > 0.0:
			a["mana"] = float(a["max_mana"])
		sync_hp_fn.call(a)

	# Crisp opening feedback for silent rule-bending relics
	var lead_n: Node3D = allies[0].get("node") as Node3D
	var lead_pos: Vector3 = lead_n.position if is_instance_valid(lead_n) else Vector3(-0.8 * board_scale, 0.0, 0.0)
	if has_overclock:
		ring_fn.call(lead_pos + Vector3(0.0, 0.22, 0.0), Color("#38bdf8"), 0.24, 1.45, 0.34)
		floater_fn.call(lead_pos + Vector3(0.0, 1.62, 0.0), "★ 과충전 풀마나!", "volt")
	elif has_rage:
		ring_fn.call(lead_pos + Vector3(0.0, 0.22, 0.0), Color("#f43f5e"), 0.24, 1.45, 0.34)
		floater_fn.call(lead_pos + Vector3(0.0, 1.62, 0.0), "★ 분노 x%d!" % rage_st, "fire")
	elif has_avalanche:
		ring_fn.call(lead_pos + Vector3(0.0, 0.22, 0.0), Color("#fde047"), 0.24, 1.45, 0.34)
		floater_fn.call(lead_pos + Vector3(0.0, 1.62, 0.0), "★ 코인 눈사태 x%d!" % ava_steps, "volt")
	elif has_debt:
		ring_fn.call(lead_pos + Vector3(0.0, 0.22, 0.0), Color("#c084fc"), 0.24, 1.45, 0.34)
		floater_fn.call(lead_pos + Vector3(0.0, 1.62, 0.0), "★ 부채 계약 +%d%%!" % int(roundf((debt_mult - 1.0) * 100.0)), "crit")
	elif has_guardian:
		ring_fn.call(lead_pos + Vector3(0.0, 0.22, 0.0), Color("#60a5fa"), 0.24, 1.45, 0.34)
		floater_fn.call(lead_pos + Vector3(0.0, 1.62, 0.0), "★ 수호자의 맹세!", "shield")

	# Opening barrages (deterministic using RunState.rng)
	if not enemies.is_empty():
		if RunState.has_relic("coin_artillery") and int(RunState.gold) >= 15:
			var shots := mini(12, int(RunState.gold / 15))
			if shots > 0:
				record_proc(procs, "coin_artillery")
				var shooter: Dictionary = allies[0]
				var coin_origin := Vector3(-1.4 * board_scale, 0.35, 0.0)
				for si in range(shots):
					var alive_e: Array[Dictionary] = []
					for e in enemies:
						if bool(e.get("alive", false)):
							alive_e.append(e)
					if alive_e.is_empty():
						break
					var pick_e: Dictionary = alive_e[RunState.rng.randi() % alive_e.size()]
					if proj_fn.is_valid() and si < 8:
						proj_fn.call(coin_origin + Vector3(0.0, 0.0, (float(si) - 3.5) * 0.14), pick_e, "volt", true)
					damage_fn.call(pick_e, 25, "volt", Vector3.DOWN, shooter)
				ring_fn.call(Vector3(0.8 * board_scale, 0.25, 0.0), Color("#fbbf24"), 0.35, 2.4, 0.36)
				floater_fn.call(Vector3(0.8 * board_scale, 1.50, 0.0), "◆ 코인 포격 x%d!" % shots, "volt")

		if RunState.has_relic("junk_cannon") and int(RunState.total_junk_collected) > 0:
			var missiles := mini(10, int(RunState.total_junk_collected))
			record_proc(procs, "junk_cannon")
			var j_shooter: Dictionary = allies[0]
			var junk_origin := Vector3(-1.2 * board_scale, 0.38, 0.0)
			for mi in range(missiles):
				var alive_e2: Array[Dictionary] = []
				for e2 in enemies:
					if bool(e2.get("alive", false)):
						alive_e2.append(e2)
				if alive_e2.is_empty():
					break
				var pick_e2: Dictionary = alive_e2[RunState.rng.randi() % alive_e2.size()]
				if proj_fn.is_valid() and mi < 8:
					proj_fn.call(junk_origin + Vector3(0.0, 0.0, (float(mi) - 3.5) * 0.16), pick_e2, "fire", false)
				damage_fn.call(pick_e2, 28, "volt", Vector3.RIGHT, j_shooter)
			floater_fn.call(Vector3(0.0, 1.56, 0.0), "▲ 고물 대포 x%d!" % missiles, "volt")


static func step_thermal_shock(
	actors: Array[Dictionary],
	damage_fn: Callable,
	ring_fn: Callable,
	floater_fn: Callable,
	procs: Dictionary
) -> void:
	if not RunState.has_relic("thermal_shock"):
		return
	var first_ally: Dictionary = {}
	for al in actors:
		if bool(al.get("ally", false)) and bool(al.get("alive", false)):
			first_ally = al
			break
	for e in actors:
		if bool(e.get("ally", false)) or not bool(e.get("alive", false)):
			continue
		var burning := int(e.get("burn_stacks", 0)) > 0
		var chilled := float(e.get("slow_t", 0.0)) > 0.0 or float(e.get("gem_slow_t", 0.0)) > 0.0
		if burning and chilled:
			var cap_ts := 220 if bool(e.get("is_boss", false)) else 350
			var tdmg := mini(cap_ts, maxi(12, int(roundf(float(e.get("max_hp", 100)) * 0.10))))
			record_proc(procs, "thermal_shock")
			var en: Node3D = e.get("node") as Node3D
			if is_instance_valid(en):
				ring_fn.call(en.position + Vector3(0.0, 0.24, 0.0), Color("#fb7185"), 0.24, 1.35, 0.28)
				floater_fn.call(en.position + Vector3(0.0, 1.38, 0.0), "✦ 열충격 %d!" % tdmg, "crit")
			damage_fn.call(e, tdmg, "true", Vector3.UP, first_ally)

class_name BattleRebornHooks
extends RefCounted

## v8.0 Slice 3: Combat hooks for all 12 Hero Reborn Awakening traits (6 heroes x 2 branches).
## Every redirect, recharge, clone, and double-shot hook is explicitly guarded against loops.


static func record_proc(procs: Dictionary, trait_id: String) -> void:
	if trait_id == "":
		return
	procs[trait_id] = int(procs.get(trait_id, 0)) + 1
	var rdef: Dictionary = GameCatalog.HERO_REBORN_TRAITS.get(trait_id, {})
	if not rdef.is_empty():
		var rname := String(rdef.get("name", trait_id))
		var rcol: Color = rdef.get("color", Color("#f0abfc"))
		EventBus.engine_proc_triggered.emit(trait_id, "❖ " + rname, rcol)


static func count_debuff_types(enemy: Dictionary) -> int:
	var cnt := 0
	if int(enemy.get("burn_stacks", 0)) > 0:
		cnt += 1
	if float(enemy.get("slow_t", 0.0)) > 0.0 or float(enemy.get("gem_slow_t", 0.0)) > 0.0:
		cnt += 1
	if float(enemy.get("shocked_t", 0.0)) > 0.0 or float(enemy.get("stun_t", 0.0)) > 0.0:
		cnt += 1
	return cnt


static func get_citadel_guardian(target: Dictionary, actors: Array[Dictionary]) -> Dictionary:
	if not bool(target.get("ally", false)) or bool(target.get("is_drone", false)):
		return {}
	for g in actors:
		if g == target or not bool(g.get("ally", false)) or not bool(g.get("alive", false)):
			continue
		if String(g.get("reborn_trait", "")) == "immortal_citadel":
			return g
	return {}


static func apply_openings(
	allies: Array[Dictionary],
	enemies: Array[Dictionary],
	actors: Array[Dictionary],
	board_scale: float,
	adj_dist: float,
	pick_flank_fn: Callable,
	damage_fn: Callable,
	vfx_ring_fn: Callable,
	floater_fn: Callable,
	procs: Dictionary
) -> void:
	var adj_rad := adj_dist * board_scale
	for a in allies:
		var rt := String(a.get("reborn_trait", ""))
		if rt == "":
			continue
		var an: Node3D = a.get("node") as Node3D
		var my_pos: Vector3 = an.position if is_instance_valid(an) else Vector3.ZERO
		match rt:
			"immortal_citadel":
				a["thorns"] = int(a.get("thorns", 0)) + 8
				record_proc(procs, rt)
			"berserk_engine":
				a["armor"] = 0
				a["reborn_zero_armor"] = true
				var atk_add := maxi(6, int(roundf(float(a.get("max_hp", 100)) * 0.14)))
				a["atk"] = int(a.get("atk", 1)) + atk_add
				record_proc(procs, rt)
				if is_instance_valid(an):
					floater_fn.call(my_pos + Vector3(0.0, 1.56, 0.0), "❖ 광폭 +%d ATK!" % atk_add, "fire")
			"fixed_turret":
				a["range"] = 99.0
				a["reborn_immobile"] = true
				record_proc(procs, rt)
			"frost_stormer":
				a["max_mana"] = maxf(14.0, roundf(float(a.get("max_mana", 40.0)) * 0.65))
				a["mana"] = minf(float(a["max_mana"]), float(a.get("mana", 0.0)))
				a["reborn_no_crit"] = true
				record_proc(procs, rt)
			"phalanx_commander":
				a["armor"] = int(a.get("armor", 0)) + 16
				a["shield"] = int(a.get("shield", 0)) + 30
				var share_arm := int(roundf(float(a["armor"]) * 0.50))
				var share_sh := int(roundf(float(a["shield"]) * 0.50))
				for nb in allies:
					if nb == a or not bool(nb.get("alive", true)):
						continue
					var nbn: Node3D = nb.get("node") as Node3D
					if is_instance_valid(nbn) and is_instance_valid(an) and nbn.position.distance_to(my_pos) <= adj_rad:
						if not bool(nb.get("reborn_zero_armor", false)):
							nb["armor"] = int(nb.get("armor", 0)) + share_arm
						nb["shield"] = int(nb.get("shield", 0)) + share_sh
				record_proc(procs, rt)
				if is_instance_valid(an):
					floater_fn.call(my_pos + Vector3(0.0, 1.56, 0.0), "❖ 방진 공유!", "shield")
			"dragon_lancer":
				if not enemies.is_empty():
					var farthest: Dictionary = {}
					var best_d := -1.0
					for e in enemies:
						var en: Node3D = e.get("node") as Node3D
						if is_instance_valid(en):
							var d := my_pos.distance_to(en.position)
							if d > best_d:
								best_d = d
								farthest = e
					if not farthest.is_empty():
						var ep: Vector3 = (farthest["node"] as Node3D).position
						var dest: Vector3 = pick_flank_fn.call(ep, 0.62, actors, a)
						a["leap_anim"] = {"from": my_pos, "to": dest, "t": 0.0, "dur": 0.45, "height": 1.25, "color": Color("#fb923c")}
						var lane_dmg := maxi(8, int(roundf(float(a.get("atk", 10)) * 0.85)))
						for e2 in enemies:
							if not bool(e2.get("alive", false)):
								continue
							var en2: Node3D = e2.get("node") as Node3D
							if is_instance_valid(en2):
								var p2: Vector3 = en2.position
								if absf(p2.z - my_pos.z) <= 0.95 * board_scale or p2.distance_to(ep) <= 1.25 * board_scale:
									e2["vuln_mult"] = maxf(float(e2.get("vuln_mult", 1.0)), 1.35)
									if damage_fn.is_valid():
										damage_fn.call(e2, lane_dmg, "fire", Vector3.RIGHT, a)
						if vfx_ring_fn.is_valid():
							vfx_ring_fn.call(dest + Vector3(0.0, 0.10, 0.0), Color("#fb923c"), 0.25, 1.05, 0.48)
						floater_fn.call(my_pos + Vector3(0.0, 1.56, 0.0), "❖ 용기사 돌격!", "fire")
				record_proc(procs, rt)
			"blood_archmage":
				a["max_mana"] = 30.0
				a["mana"] = minf(30.0, float(a.get("mana", 0.0)))
				record_proc(procs, rt)
			"golden_crusade":
				var rcnt := mini(12, RunState.relics.size())
				if rcnt > 0:
					var hp_m := 1.0 + 0.08 * float(rcnt)
					var atk_m := 1.0 + 0.06 * float(rcnt)
					for al in allies:
						if not bool(al.get("alive", true)):
							continue
						var next_mhp := maxi(20, int(roundf(float(al.get("max_hp", 100)) * hp_m)))
						al["max_hp"] = next_mhp
						al["hp"] = next_mhp
						al["atk"] = maxi(1, int(roundf(float(al.get("atk", 1)) * atk_m)))
					record_proc(procs, rt)
					if is_instance_valid(an):
						floater_fn.call(my_pos + Vector3(0.0, 1.56, 0.0), "❖ 황금 기사단 x%d!" % rcnt, "volt")
			"one_strike_kill":
				a["aps"] = 0.65
				a["reborn_fixed_aps"] = 0.65
				record_proc(procs, rt)

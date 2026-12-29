class_name BattleCombatSkills
extends RefCounted

## GDD v2.0 Unified (Slice 1) Combat Heart Subsystem:
## - Target-Priority AI (Taunt > lowest_hp / farthest / cluster / nearest)
## - Adjacency Aura Links & Environmental Floor Tiles (Overclock / Oil / Bulwark)
## - 6 Hero Signature Active Skills + 2-Star Branching Evolution bonuses
## - 6 Rule-Changing Engine Synergies (Fire Detonate, Frost Shatter, Volt Overload, Iron Bulwark, Clockwork Drones, Jackpot Live Gold/Fever)
## - 5 Role-Distinct Enemy behaviors + 0.25s-throttled Real-Time DPS Tracker
## Stepped-clock deterministic (zero create_tween).

const ImprintHooks = preload("res://scripts/stages/BattleImprintHooks.gd")
const RebornHooks = preload("res://scripts/stages/BattleRebornHooks.gd")
const RelicHooks = preload("res://scripts/stages/BattleRelicHooks.gd")
const MAX_CLOCKWORK_DRONES := 6
const ADJ_DIST := 1.48

var dps_totals: Dictionary = {}
var dps_casts: Dictionary = {}
var imprint_procs: Dictionary = {}
var battle_elapsed_s: float = 0.0
var _dps_accum_t: float = 0.0
var _mana_accum_t: float = 0.0
var _mana_radiate_tick_lock: bool = false


func reset_battle() -> void:
	dps_totals.clear()
	dps_casts.clear()
	imprint_procs.clear()
	battle_elapsed_s = 0.0
	_dps_accum_t = 0.0
	_mana_accum_t = 0.0
	_mana_radiate_tick_lock = false


## Generates 3 deterministic Environmental Floor Tiles per wave (overclock, oil, bulwark).
static func build_wave_tiles(wave: int, subseed: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = subseed ^ (wave * 9973 + 17)
	var tiles := {}
	var ally_row_a := r.randi() % 4
	var ally_row_b := (ally_row_a + 2) % 4
	var enemy_row := r.randi() % 4
	tiles[Vector2i(1, ally_row_a)] = "overclock"
	tiles[Vector2i(2, ally_row_b)] = "bulwark"
	tiles[Vector2i(3, enemy_row)] = "oil"
	return tiles


## Applies start-of-battle Adjacency Auras, Imprints, Branch bonuses, Floor Tiles, and Enemy Opening Roles.
const BOARD_SAFE_X := 1.80
const BOARD_SAFE_Z := 1.20


func _pick_in_bounds_flank_pos(target_pos: Vector3, preferred_dx: float, actors: Array[Dictionary], self_actor: Dictionary) -> Vector3:
	var cands: Array[Vector3] = [
		Vector3(target_pos.x + preferred_dx, 0.0, target_pos.z),
		Vector3(clampf(target_pos.x + preferred_dx * 0.45, -BOARD_SAFE_X, BOARD_SAFE_X), 0.0, target_pos.z + 0.72),
		Vector3(clampf(target_pos.x + preferred_dx * 0.45, -BOARD_SAFE_X, BOARD_SAFE_X), 0.0, target_pos.z - 0.72),
		Vector3(clampf(target_pos.x, -BOARD_SAFE_X, BOARD_SAFE_X), 0.0, target_pos.z + 0.72),
		Vector3(clampf(target_pos.x, -BOARD_SAFE_X, BOARD_SAFE_X), 0.0, target_pos.z - 0.72),
		Vector3(clampf(target_pos.x - preferred_dx, -BOARD_SAFE_X, BOARD_SAFE_X), 0.0, target_pos.z),
	]
	var best_pos := Vector3(clampf(target_pos.x, -BOARD_SAFE_X, BOARD_SAFE_X), 0.0, clampf(target_pos.z, -BOARD_SAFE_Z, BOARD_SAFE_Z))
	var best_clear := -1.0
	for cand in cands:
		if absf(cand.x) > BOARD_SAFE_X + 0.001 or absf(cand.z) > BOARD_SAFE_Z + 0.001:
			continue
		var min_d := 99.0
		for other in actors:
			if other == self_actor or not bool(other.get("alive", true)) or bool(other.get("bench_preview", false)):
				continue
			var op: Vector3 = (other["node"] as Node3D).position
			min_d = minf(min_d, Vector2(cand.x, cand.z).distance_to(Vector2(op.x, op.z)))
		if min_d >= 0.48:
			return cand
		if min_d > best_clear:
			best_clear = min_d
			best_pos = cand
	return Vector3(clampf(best_pos.x, -BOARD_SAFE_X, BOARD_SAFE_X), 0.0, clampf(best_pos.z, -BOARD_SAFE_Z, BOARD_SAFE_Z))


func apply_battle_openers(actors: Array[Dictionary], syn: Dictionary, floor_tiles: Dictionary, board_scale: float, tile_fn: Callable, spawn_drone_fn: Callable, vfx_ring_fn: Callable = Callable()) -> void:
	var allies: Array[Dictionary] = []
	var enemies: Array[Dictionary] = []
	for a in actors:
		if not bool(a.get("alive", true)) or bool(a.get("bench_preview", false)):
			continue
		if a["ally"]:
			allies.append(a)
		else:
			enemies.append(a)

	# 1. Adjacency Auras + Floor Tiles + Imprints on allies
	var adj_rad := ADJ_DIST * board_scale
	var drone_budget := 0
	var cw_lv := int(syn.get("clockwork", 0))
	if cw_lv >= 1:
		if GameCatalog.is_act_feature_enabled("drones", RunState.current_act):
			drone_budget += (2 if cw_lv >= 2 else 1) + mini(2, RunState.total_junk_collected / 2)
		else:
			var cw_aps := 1.24 if cw_lv >= 2 else 1.12
			var cw_sh := 36 if cw_lv >= 2 else 18
			var cw_atk_bonus := mini(8, (RunState.total_junk_collected / 2) * 2) if cw_lv >= 2 else 0
			for al in allies:
				al["aps"] = float(al.get("aps", 1.0)) * cw_aps
				al["shield"] = int(al.get("shield", 0)) + cw_sh
				if cw_atk_bonus > 0:
					al["atk"] = int(al.get("atk", 8)) + cw_atk_bonus

	for a in allies:
		var pos_a: Vector3 = (a["node"] as Node3D).position
		var neighbors: Array[Dictionary] = []
		var front_occupied := false
		for b in allies:
			if b == a:
				continue
			var pos_b: Vector3 = (b["node"] as Node3D).position
			var d := pos_a.distance_to(pos_b)
			if d <= adj_rad:
				neighbors.append(b)
			if pos_b.x > pos_a.x + 0.35 and absf(pos_b.z - pos_a.z) < 0.70 * board_scale and d <= adj_rad * 1.15:
				front_occupied = true

		a["adj_count"] = neighbors.size()
		var aid := String(a.get("id", ""))
		var def: Dictionary = GameCatalog.UNITS.get(aid, {})
		var aura_id := String(def.get("aura_id", ""))
		match aura_id:
			"back_guard":
				for nb in neighbors:
					var pn: Vector3 = (nb["node"] as Node3D).position
					if pn.x < pos_a.x - 0.15:
						nb["guarded_by"] = a
			"snipe_clear":
				if not front_occupied:
					a["atk"] = int(roundf(float(a["atk"]) * 1.18))
			"flank_armor":
				for nb in neighbors:
					nb["aura_dr"] = clampf(float(nb.get("aura_dr", 0.0)) + 0.14, 0.0, 0.35)
			"vanguard_haste":
				for nb in neighbors:
					nb["aps"] = float(nb["aps"]) * 1.14
			"lone_blade":
				if neighbors.is_empty():
					a["crit_chance"] = float(a.get("crit_chance", 0.12)) + 0.30

		# Environmental Floor Tiles
		var gp: Vector2i = tile_fn.call(pos_a)
		var tkind := String(floor_tiles.get(gp, ""))
		a["floor_tile"] = tkind
		if tkind == "overclock":
			a["aps"] = float(a["aps"]) * 1.22
			a["mana"] = minf(float(a["max_mana"]), float(a.get("mana", 0.0)) + 15.0)
			a["vuln_mult"] = float(a.get("vuln_mult", 1.0)) * 1.12
		elif tkind == "bulwark":
			a["shield"] = int(a.get("shield", 0)) + 28

		# Inherited Imprints & Branch opening hooks (Mythic ×1.75 supported)
		var imps: Array = a.get("imprints", [])
		if imps.has("start_shield"):
			a["shield"] = int(a.get("shield", 0)) + int(roundf(32.0 * ImprintHooks.imprint_mult(a, "start_shield")))
		if imps.has("mana_surge"):
			a["mana"] = minf(float(a["max_mana"]), float(a.get("mana", 0.0)) + 18.0 * ImprintHooks.imprint_mult(a, "mana_surge"))
		if imps.has("thorns_shell"):
			a["thorns"] = int(a.get("thorns", 0)) + int(roundf(6.0 * ImprintHooks.imprint_mult(a, "thorns_shell")))
		if imps.has("chain_crit"):
			a["crit_chance"] = float(a.get("crit_chance", 0.12)) + 0.15 * ImprintHooks.imprint_mult(a, "chain_crit")
		if imps.has("vampiric"):
			a["lifesteal"] = float(a.get("lifesteal", 0.0)) + 0.14 * ImprintHooks.imprint_mult(a, "vampiric")
		ImprintHooks.apply_opening(a)
		# clockwork_core triggers on skill cast (keeps frame-0 ally slot count exact)

		var br := String(a.get("branch", ""))
		var use_core_branch := GameCatalog.CORE_ONLY_MODE and GameCatalog.feature_enabled("evolution_branch")
		if br == "paladin":
			a["thorns"] = int(a.get("thorns", 0)) + maxi(6, int(roundf(float(a["max_hp"]) * 0.04)))
		elif br == "berserker":
			if not use_core_branch:
				a["lifesteal"] = float(a.get("lifesteal", 0.0)) + 0.15
		elif br == "sentinel":
			if not use_core_branch:
				a["armor"] = int(a.get("armor", 0)) + 20
		elif br == "clockwork_rider":
			drone_budget += 1
		elif br == "assassin" and not enemies.is_empty():
			# Assassin branch leaps along a 0.45s parabolic arc to an in-bounds tile flanking the farthest enemy
			var farthest := _find_farthest(a, enemies)
			if not farthest.is_empty():
				var ep: Vector3 = (farthest["node"] as Node3D).position
				var dest := _pick_in_bounds_flank_pos(ep, 0.62, actors, a)
				var start_p: Vector3 = (a["node"] as Node3D).position
				a["leap_anim"] = {"from": start_p, "to": dest, "t": 0.0, "dur": 0.45, "height": 1.15, "color": Color("#38bdf8")}
				if vfx_ring_fn.is_valid():
					vfx_ring_fn.call(dest + Vector3(0.0, 0.08, 0.0), Color("#38bdf8"), 0.22, 0.85, 0.48)

		# Iron Bulwark synergy opening shield + thorns
		var iron_lv := int(syn.get("iron", 0))
		if iron_lv >= 2:
			a["thorns"] = int(a.get("thorns", 0)) + (maxi(8, int(roundf(float(a["max_hp"]) * 0.038))) if iron_lv >= 4 else maxi(4, int(roundf(float(a["max_hp"]) * 0.025))))
			a["shield"] = int(a.get("shield", 0)) + (maxi(26, int(roundf(float(a["max_hp"]) * 0.15))) if iron_lv >= 4 else maxi(16, int(roundf(float(a["max_hp"]) * 0.10))))
			a["had_bulwark_shield"] = (iron_lv >= 4)

	# Spawn Clockwork Drones (hard-capped at MAX_CLOCKWORK_DRONES for 60fps & readability)
	var drones_to_spawn := mini(MAX_CLOCKWORK_DRONES, drone_budget)
	for di in range(drones_to_spawn):
		spawn_drone_fn.call(di, cw_lv)

	# v8.0 Slice 3: Apply Hero Reborn Awakening openings AFTER imprints & Iron Bulwark shields/armor
	RebornHooks.apply_openings(
		allies,
		enemies,
		actors,
		board_scale,
		ADJ_DIST,
		_pick_in_bounds_flank_pos,
		Callable(),
		vfx_ring_fn,
		func(_p: Vector3, _t: String, _k: String) -> void: pass,
		imprint_procs
	)

	# 2. Enemy opening roles (Frost 4 opening chill + Shield Wall + Dust Flank Jump)
	var frost_opener_lv := int(syn.get("frost", 0))
	for e in enemies:
		if frost_opener_lv >= 4:
			e["slow_t"] = maxf(float(e.get("slow_t", 0.0)), 2.5)
			e["slow_mult"] = minf(float(e.get("slow_mult", 0.65)), 0.55)
		var eid := String(e.get("id", ""))
		var edef: Dictionary = GameCatalog.ENEMIES.get(eid, {})
		var erole := String(edef.get("enemy_role", ""))
		if erole == "shield_wall":
			e["shield"] = int(e.get("shield", 0)) + maxi(55, int(roundf(float(e["max_hp"]) * 0.22)))
			e["taunt_t"] = 3.0
		elif String(edef.get("target_rule", "")) == "backline_jump" and not allies.is_empty():
			# Dust flanker leaps along a 0.45s parabolic arc onto a strictly in-bounds tile near the backline ally
			if not TutorialManager.tutorial_wave_rules():
				var target_ally := _find_farthest(e, allies)
				if not target_ally.is_empty():
					var ap: Vector3 = (target_ally["node"] as Node3D).position
					var dest_e := _pick_in_bounds_flank_pos(ap, -0.62, actors, e)
					var start_e: Vector3 = (e["node"] as Node3D).position
					e["leap_anim"] = {"from": start_e, "to": dest_e, "t": 0.0, "dur": 0.45, "height": 1.15, "color": Color("#f43f5e")}
					if vfx_ring_fn.is_valid():
						vfx_ring_fn.call(dest_e + Vector3(0.0, 0.08, 0.0), Color("#f43f5e"), 0.22, 0.92, 0.48)


## Target-Priority AI: Respects Taunt first, then player Focus Target (for allies), then unit's declared target_rule.
func pick_target(actor: Dictionary, actors: Array[Dictionary], focus_uid: int = -1) -> Dictionary:
	var foes: Array[Dictionary] = []
	var taunters: Array[Dictionary] = []
	for other in actors:
		if not bool(other.get("alive", false)) or bool(other.get("bench_preview", false)):
			continue
		if bool(other["ally"]) == bool(actor["ally"]):
			continue
		foes.append(other)
		if float(other.get("taunt_t", 0.0)) > 0.0:
			taunters.append(other)
	if foes.is_empty():
		return {}
	if not taunters.is_empty():
		return _find_nearest(actor, taunters)
	if bool(actor.get("ally", false)) and focus_uid >= 0:
		for f in foes:
			if int(f.get("uid", -1)) == focus_uid:
				return f

	var rule := String(actor.get("target_rule", "nearest"))
	match rule:
		"lowest_hp":
			var best: Dictionary = foes[0]
			for f in foes:
				if int(f["hp"]) < int(best["hp"]):
					best = f
			return best
		"farthest":
			return _find_farthest(actor, foes)
		"cluster":
			var best_c: Dictionary = foes[0]
			var best_cnt := -1
			for f in foes:
				var fp: Vector3 = (f["node"] as Node3D).position
				var cnt := 0
				for f2 in foes:
					if fp.distance_to((f2["node"] as Node3D).position) <= 1.85:
						cnt += 1
				if cnt > best_cnt:
					best_cnt = cnt
					best_c = f
			return best_c
		_:
			return _find_nearest(actor, foes)


func _find_nearest(actor: Dictionary, candidates: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 9999.0
	var p: Vector3 = (actor["node"] as Node3D).position
	for c in candidates:
		var d := p.distance_to((c["node"] as Node3D).position)
		if d < best_d:
			best_d = d
			best = c
	return best


func _find_farthest(actor: Dictionary, candidates: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	var best_d := -1.0
	var p: Vector3 = (actor["node"] as Node3D).position
	for c in candidates:
		var d := p.distance_to((c["node"] as Node3D).position)
		if d > best_d:
			best_d = d
			best = c
	return best


func gain_mana(actor: Dictionary, amount: float) -> void:
	if not bool(actor.get("ally", false)) or not bool(actor.get("alive", false)):
		return
	var max_m := float(actor.get("max_mana", 0.0))
	if max_m <= 0.0 or float(actor.get("mana_lock_t", 0.0)) > 0.0:
		return
	var mult := float(actor.get("mana_gain_mult", 1.0))
	if RunState.has_relic("overclock_battery") and battle_elapsed_s >= 12.0:
		mult *= 0.60
	actor["mana"] = minf(max_m, float(actor.get("mana", 0.0)) + amount * mult)


func record_damage(attacker: Dictionary, dmg: int) -> void:
	if attacker.is_empty() or not bool(attacker.get("ally", false)) or dmg <= 0:
		return
	var key := String(attacker.get("dps_key", String(attacker.get("id", "ally"))))
	dps_totals[key] = int(dps_totals.get(key, 0)) + dmg


func step_mana_emit(dt: float, actors: Array[Dictionary], force: bool = false) -> void:
	if not GameCatalog.feature_enabled("skills"):
		return
	_mana_accum_t += dt
	if not force and _mana_accum_t < 0.12:
		return
	_mana_accum_t = 0.0
	var mana_rows: Array[Dictionary] = []
	for a in actors:
		if not bool(a.get("ally", false)) or bool(a.get("bench_preview", false)) or bool(a.get("is_drone", false)):
			continue
		var aid := String(a.get("id", ""))
		var def: Dictionary = GameCatalog.UNITS.get(aid, {})
		var base_n := String(def.get("name", String(a.get("label", aid))))
		var br := String(a.get("branch", ""))
		if br != "":
			var bdef: Dictionary = def.get("branches", {}).get(br, {})
			base_n = String(bdef.get("name", base_n))
		mana_rows.append({
			"uid": int(a.get("uid", -1)),
			"id": aid,
			"name": base_n,
			"skill_name": String(def.get("skill_name", "스킬")),
			"star": int(a.get("star", 1)),
			"hp": maxi(0, int(a.get("hp", 0))),
			"max_hp": maxi(1, int(a.get("max_hp", 1))),
			"mana": maxf(0.0, float(a.get("mana", 0.0))),
			"max_mana": maxf(0.0, float(a.get("max_mana", 0.0))),
			"alive": bool(a.get("alive", false)),
			"color": def.get("color", Color("#38bdf8")),
		})
	mana_rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["uid"]) < int(y["uid"])
	)
	EventBus.battle_mana_updated.emit(mana_rows)


func step_dps_emit(dt: float, actors: Array[Dictionary], force: bool = false) -> void:
	step_mana_emit(dt, actors, force)
	_dps_accum_t += dt
	if not force and _dps_accum_t < 0.25:
		return
	_dps_accum_t = 0.0
	var rows: Array[Dictionary] = []
	var grand_total := 0
	for k in dps_totals.keys():
		grand_total += int(dps_totals[k])
	var name_map := {}
	for a in actors:
		if bool(a.get("ally", false)):
			var key := String(a.get("dps_key", String(a.get("id", ""))))
			if not name_map.has(key):
				var base_n := String(GameCatalog.UNITS.get(String(a.get("id", "")), {}).get("name", String(a.get("label", key))))
				var br := String(a.get("branch", ""))
				if br != "":
					var bdef: Dictionary = GameCatalog.UNITS.get(String(a.get("id", "")), {}).get("branches", {}).get(br, {})
					base_n = String(bdef.get("name", base_n))
				name_map[key] = base_n
	for k in dps_totals.keys():
		var dmg := int(dps_totals[k])
		rows.append({
			"key": String(k),
			"name": String(name_map.get(k, String(k))),
			"damage": dmg,
			"casts": int(dps_casts.get(k, 0)),
			"share": float(dmg) / maxf(1.0, float(grand_total)),
		})
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["damage"]) > int(y["damage"])
	)
	EventBus.battle_dps_updated.emit(rows)


## Executes a hero's Signature Active Skill when Mana >= Max Mana.
func execute_hero_skill(
	a: Dictionary,
	target: Dictionary,
	actors: Array[Dictionary],
	syn: Dictionary,
	board_scale: float,
	damage_fn: Callable,
	ring_fn: Callable,
	arc_fn: Callable,
	floater_fn: Callable,
	sync_hp_fn: Callable,
	spawn_drone_fn: Callable,
	skill_vfx_fn: Callable = Callable()
) -> bool:
	var max_m := float(a.get("max_mana", 0.0))
	if max_m <= 0.0 or float(a.get("mana", 0.0)) < max_m:
		return false
	if target.is_empty() or not bool(target.get("alive", false)):
		return false

	var aid := String(a.get("id", ""))
	var def: Dictionary = GameCatalog.UNITS.get(aid, {})
	var skill_id := String(def.get("skill_id", ""))
	var skill_name := String(def.get("skill_name", "궁극기"))
	var br := String(a.get("branch", ""))
	var is_star3 := int(a.get("star", 1)) >= 3
	var my_pos: Vector3 = (a["node"] as Node3D).position
	var tgt_pos: Vector3 = (target["node"] as Node3D).position
	var atk := ImprintHooks.get_effective_atk(a)

	a["mana"] = 0.0
	a["mana_lock_t"] = 0.85
	a["_in_skill_cast"] = true
	a["_arcane_exec_refunded"] = false
	var dkey := String(a.get("dps_key", aid))
	dps_casts[dkey] = int(dps_casts.get(dkey, 0)) + 1

	floater_fn.call(my_pos + Vector3(0.0, 1.35, 0.0), "★ %s!" % skill_name, "crit")
	EventBus.skill_cast.emit(aid, skill_name, my_pos)
	if skill_vfx_fn.is_valid():
		skill_vfx_fn.call(skill_id, br, my_pos, tgt_pos, board_scale)

	match skill_id:
		"taunt_slam":
			a["taunt_t"] = 2.7 if is_star3 else 2.2
			var sh_amt := (34 + int(roundf(float(a["max_hp"]) * 0.18))) if br == "paladin" else (22 + int(roundf(float(a["max_hp"]) * 0.12)))
			a["shield"] = int(a.get("shield", 0)) + sh_amt
			sync_hp_fn.call(a)
			if not skill_vfx_fn.is_valid():
				ring_fn.call(my_pos + Vector3(0.0, 0.22, 0.0), Color("#ff7b3a"), 0.4, 2.6, 0.36)
			var burn_add := 4 if br == "berserker" else 2
			var slam_mult := 1.95 if br == "berserker" else 1.45
			if br == "berserker":
				var missing_r := clampf(1.0 - float(a["hp"]) / maxf(1.0, float(a["max_hp"])), 0.0, 0.85)
				a["aps"] = minf(2.6, float(a["aps"]) * (1.0 + 0.10 + missing_r * 0.25))
			for f in actors:
				if not f["ally"] and bool(f["alive"]):
					var fp: Vector3 = (f["node"] as Node3D).position
					if fp.distance_to(my_pos) <= 1.85 * board_scale:
						var sdmg := int(roundf(float(atk) * slam_mult))
						damage_fn.call(f, sdmg, "fire", (fp - my_pos).normalized(), a)
						apply_burn_stacks(f, burn_add, a, actors, syn, board_scale, damage_fn, ring_fn, floater_fn, skill_vfx_fn)
			if is_star3:
				ring_fn.call(my_pos + Vector3(0.0, 0.26, 0.0), Color("#f59e0b"), 0.55, 2.95, 0.38)
				floater_fn.call(my_pos + Vector3(0.0, 1.62, 0.0), "★ 2연타 강타!", "fire")
				for f2 in actors:
					if not f2["ally"] and bool(f2["alive"]):
						var fp2: Vector3 = (f2["node"] as Node3D).position
						if fp2.distance_to(my_pos) <= 2.10 * board_scale:
							var sdmg2 := maxi(2, int(roundf(float(atk) * slam_mult * 0.48)))
							damage_fn.call(f2, sdmg2, "fire", (fp2 - my_pos).normalized(), a)
		"frost_volley":
			var crit_mult := 1.50 if br == "marksman" else 1.35
			var shot_cnt := 5 if is_star3 else 3
			var per_shot := int(roundf(float(atk) * (0.52 if is_star3 else 0.72)))
			for _i in range(shot_cnt):
				if not bool(target["alive"]):
					break
				var is_fr := float(target.get("slow_t", 0.0)) > 0.0
				var dmg_s := int(roundf(float(per_shot) * (crit_mult if is_fr else 1.0)))
				damage_fn.call(target, dmg_s, "crit" if is_fr else "normal", (tgt_pos - my_pos).normalized(), a)
				target["slow_t"] = maxf(float(target.get("slow_t", 0.0)), 2.6)
				target["slow_mult"] = minf(float(target.get("slow_mult", 0.72)), 0.58)
				check_frost_shatter(target, a, actors, syn, board_scale, damage_fn, ring_fn, floater_fn, skill_vfx_fn)
			if not skill_vfx_fn.is_valid():
				ring_fn.call(tgt_pos + Vector3(0.0, 0.24, 0.0), Color("#60d8ff"), 0.3, 1.9, 0.30)
			a["mana"] = minf(max_m * 0.5, 12.0)
			if is_star3 and not bool(target["alive"]):
				a["mana"] = maxf(float(a["mana"]), max_m * 0.45)
				a["mana_lock_t"] = 0.65
				floater_fn.call(my_pos + Vector3(0.0, 1.62, 0.0), "★ 5연사 리셋!", "volt")
			if br == "storm_ranger":
				_trigger_chain_arcs(target, a, actors, 2, int(roundf(float(atk) * 0.95)), board_scale, damage_fn, arc_fn)
		"glacial_thrust":
			var thrust_r := (4.80 * board_scale) if is_star3 else (2.45 * board_scale if br == "dragoon" else 1.95 * board_scale)
			var thrust_mult := (2.10 if br == "dragoon" else 1.92) if is_star3 else (1.85 if br == "dragoon" else 1.70)
			var vuln_val := 1.28 if is_star3 else 1.20
			var fwd := (tgt_pos - my_pos)
			fwd.y = 0.0
			var dir := fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.RIGHT
			if br == "sentinel":
				a["shield"] = int(a.get("shield", 0)) + 18 + int(roundf(float(a["max_hp"]) * 0.10))
				sync_hp_fn.call(a)
			if not skill_vfx_fn.is_valid():
				ring_fn.call(tgt_pos + Vector3(0.0, 0.24, 0.0), Color("#4db8d8"), 0.35, 2.3, 0.32)
			if is_star3:
				floater_fn.call(my_pos + Vector3(0.0, 1.62, 0.0), "★ 전장 관통!", "frost")
			for f in actors:
				if not f["ally"] and bool(f["alive"]):
					var fn: Node3D = f["node"]
					if fn.position.distance_to(my_pos) <= thrust_r:
						var sdmg := int(roundf(float(atk) * thrust_mult))
						damage_fn.call(f, sdmg, "crit", dir, a)
						f["slow_t"] = maxf(float(f.get("slow_t", 0.0)), 2.5)
						f["slow_mult"] = 0.55
						f["vuln_mult"] = maxf(float(f.get("vuln_mult", 1.0)), vuln_val)
						if not bool(f.get("is_boss", false)):
							fn.position.x = clampf(fn.position.x + dir.x * 0.15, -2.5, 2.5)
						check_frost_shatter(f, a, actors, syn, board_scale, damage_fn, ring_fn, floater_fn, skill_vfx_fn)
		"meteor_ignition":
			var rt_m := String(a.get("reborn_trait", ""))
			var m_rad := 1.75 * board_scale
			var m_mult := 1.75
			if rt_m == "blood_archmage":
				var hp_cost := maxi(1, int(roundf(float(a.get("hp", 1)) * 0.12)))
				a["hp"] = maxi(1, int(a.get("hp", 1)) - hp_cost)
				m_rad = 3.50 * board_scale
				m_mult = 1.75 * 1.55
				RebornHooks.record_proc(imprint_procs, "blood_archmage")
				sync_hp_fn.call(a)
			if not skill_vfx_fn.is_valid():
				ring_fn.call(tgt_pos + Vector3(0.0, 0.28, 0.0), Color("#ff5a2a"), 0.5, m_rad * 1.75, 0.42)
			var stacks := 5 if br == "pyromancer" else 3
			for f in actors:
				if not f["ally"] and bool(f["alive"]):
					var fp: Vector3 = (f["node"] as Node3D).position
					if fp.distance_to(tgt_pos) <= m_rad:
						var mdmg := int(roundf(float(atk) * m_mult))
						if rt_m == "elemental_conductor":
							var d_cnt := RebornHooks.count_debuff_types(f)
							if d_cnt > 0:
								mdmg = int(roundf(float(mdmg) * (1.0 + 0.40 * float(d_cnt))))
								RebornHooks.record_proc(imprint_procs, "elemental_conductor")
						damage_fn.call(f, mdmg, "fire", (fp - tgt_pos).normalized(), a)
						apply_burn_stacks(f, stacks, a, actors, syn, board_scale, damage_fn, ring_fn, floater_fn, skill_vfx_fn)
			if is_star3:
				var extra_hits := 0
				for f2 in actors:
					if extra_hits >= 2:
						break
					if not f2["ally"] and bool(f2["alive"]):
						var fp2: Vector3 = (f2["node"] as Node3D).position
						var sub_dmg := maxi(2, int(roundf(float(atk) * 0.36)))
						damage_fn.call(f2, sub_dmg, "fire", Vector3.UP, a)
						apply_burn_stacks(f2, 1, a, actors, syn, board_scale, damage_fn, ring_fn, floater_fn, skill_vfx_fn)
						ring_fn.call(fp2 + Vector3(0.0, 0.24, 0.0), Color("#fb923c"), 0.25, 1.5, 0.30)
						extra_hits += 1
				if extra_hits > 0:
					floater_fn.call(my_pos + Vector3(0.0, 1.62, 0.0), "★ 3연속 운석!", "fire")
			if br == "tesla_archmage":
				_radiate_overload_mana(a, actors, 22.0, board_scale, arc_fn)
				_trigger_chain_arcs(target, a, actors, 2, int(roundf(float(atk) * 0.85)), board_scale, damage_fn, arc_fn)
		"volt_charge":
			var stun_d := 1.6 if br == "lancer_knight" else 1.1
			var charge_mult := 2.15 if br == "lancer_knight" else 1.45
			var an: Node3D = a["node"]
			var dest := Vector3(clampf(tgt_pos.x - 0.55, -2.4, 2.4), 0.0, tgt_pos.z)
			an.position = dest
			if not skill_vfx_fn.is_valid():
				ring_fn.call(tgt_pos + Vector3(0.0, 0.25, 0.0), Color("#facc15"), 0.35, 2.4, 0.34)
			for f in actors:
				if not f["ally"] and bool(f["alive"]):
					var fp: Vector3 = (f["node"] as Node3D).position
					if absf(fp.z - tgt_pos.z) <= 0.85 * board_scale and fp.distance_to(tgt_pos) <= 1.9 * board_scale:
						damage_fn.call(f, int(roundf(float(atk) * charge_mult)), "volt", Vector3.RIGHT, a)
						f["stun_t"] = maxf(float(f.get("stun_t", 0.0)), stun_d)
			if is_star3:
				ring_fn.call(tgt_pos + Vector3(0.0, 0.30, 0.0), Color("#fde047"), 0.4, 2.5, 0.34)
				floater_fn.call(my_pos + Vector3(0.0, 1.62, 0.0), "★ 왕복 돌진!", "volt")
				for f2 in actors:
					if not f2["ally"] and bool(f2["alive"]):
						var fp2: Vector3 = (f2["node"] as Node3D).position
						if absf(fp2.z - tgt_pos.z) <= 0.95 * board_scale and fp2.distance_to(tgt_pos) <= 2.1 * board_scale:
							damage_fn.call(f2, maxi(2, int(roundf(float(atk) * charge_mult * 0.45))), "volt", Vector3.LEFT, a)
							f2["stun_t"] = maxf(float(f2.get("stun_t", 0.0)), stun_d + 0.3)
			if br == "clockwork_rider":
				spawn_drone_fn.call(99, maxi(1, int(syn.get("clockwork", 0))))
			if String(a.get("reborn_trait", "")) == "judgment_chariot":
				if int(a.get("shield", 0)) <= 0:
					a["shield"] = 24
					sync_hp_fn.call(a)
				if int(a.get("_reborn_recharges_used", 0)) < 3:
					a["_reborn_recharge_t"] = 2.0
		"flash_execute":
			var an2: Node3D = a["node"]
			an2.position = Vector3(clampf(tgt_pos.x - 0.58, -2.4, 2.4), 0.0, tgt_pos.z)
			a["shield"] = int(a.get("shield", 0)) + int(roundf(float(a["max_hp"]) * 0.18))
			sync_hp_fn.call(a)
			if not skill_vfx_fn.is_valid():
				ring_fn.call(tgt_pos + Vector3(0.0, 0.26, 0.0), Color("#f43f5e"), 0.3, 2.1, 0.28)
			var tgt_hp_r := float(target["hp"]) / maxf(1.0, float(target["max_hp"]))
			var exec_mult := (2.15 if tgt_hp_r <= 0.45 else 1.75) + (0.15 if br == "blademaster" else 0.0)
			var exec_dmg := int(roundf(float(atk) * exec_mult))
			damage_fn.call(target, exec_dmg, "crit", (tgt_pos - my_pos).normalized(), a)
			if br == "blademaster":
				apply_burn_stacks(target, 3, a, actors, syn, board_scale, damage_fn, ring_fn, floater_fn, skill_vfx_fn)
				target["slow_t"] = maxf(float(target.get("slow_t", 0.0)), 2.2)
				target["slow_mult"] = 0.55
			if not bool(target["alive"]):
				# Refund 45% mana on kill (balanced chain-execute)
				a["mana"] = max_m * 0.45
				a["mana_lock_t"] = 0.55
				floater_fn.call(an2.position + Vector3(0.0, 1.55, 0.0), "★ 처형 초기화!", "volt")
			if is_star3:
				var after_tgt: Dictionary = target if bool(target["alive"]) else {}
				if after_tgt.is_empty():
					var best_d := 1e9
					for f2 in actors:
						if not f2["ally"] and bool(f2["alive"]):
							var d2 := (f2["node"] as Node3D).position.distance_to(an2.position)
							if d2 < best_d:
								best_d = d2
								after_tgt = f2
				if not after_tgt.is_empty():
					var ap: Vector3 = (after_tgt["node"] as Node3D).position
					damage_fn.call(after_tgt, maxi(2, int(roundf(float(exec_dmg) * 0.38))), "crit", (ap - an2.position).normalized(), a)
					ring_fn.call(ap + Vector3(0.0, 0.24, 0.0), Color("#fb7185"), 0.28, 1.8, 0.26)
					floater_fn.call(ap + Vector3(0.0, 1.48, 0.0), "★ 잔상 참격!", "crit")

	# Volt Overload synergy + Mage Mana Spark aura on ally skill cast
	var volt_lv := int(syn.get("volt", 0))
	if volt_lv >= 2:
		_radiate_overload_mana(a, actors, 9.0 if volt_lv >= 4 else 6.0, board_scale, arc_fn)
		RunState.add_fever_charge(0.07 if volt_lv >= 4 else 0.05)
	else:
		RunState.add_fever_charge(0.04)

	# Clockwork Core imprint: summon a mini drone on skill cast (respecting MAX_CLOCKWORK_DRONES)
	if (a.get("imprints", []) as Array).has("clockwork_core"):
		var cur_drones := 0
		for act in actors:
			if bool(act.get("is_drone", false)) and bool(act.get("alive", false)):
				cur_drones += 1
		if cur_drones < MAX_CLOCKWORK_DRONES:
			spawn_drone_fn.call(cur_drones, maxi(1, int(syn.get("clockwork", 0))))

	# Adjacent Mage Mana Spark aura
	for nb in actors:
		if nb["ally"] and bool(nb["alive"]) and nb != a and String(nb.get("id", "")) == "hero_mage":
			if (nb["node"] as Node3D).position.distance_to(my_pos) <= ADJ_DIST * board_scale:
				gain_mana(nb, 6.0)
				sync_hp_fn.call(nb)

	ImprintHooks.on_skill_cast(a, actors, false, board_scale, ADJ_DIST, damage_fn, ring_fn, floater_fn, sync_hp_fn, gain_mana, imprint_procs)
	if not bool(a.get("_in_echo_cast", false)) and RunState.has_relic("resonance_bell"):
		RelicHooks.record_proc(imprint_procs, "resonance_bell")
		for other_rb in actors:
			if bool(other_rb.get("ally", false)) and bool(other_rb.get("alive", false)) and other_rb != a:
				gain_mana(other_rb, 10.0)
				sync_hp_fn.call(other_rb)
	var trigger_echo := (not bool(a.get("_in_echo_cast", false))) and (not bool(a.get("_echo_lens_used", false))) and RunState.has_relic("echo_lens")
	if trigger_echo and bool(a.get("alive", false)) and bool(target.get("alive", false)):
		a["_echo_lens_used"] = true
		a["_in_echo_cast"] = true
		a["mana"] = float(a["max_mana"])
		RelicHooks.record_proc(imprint_procs, "echo_lens")
		var echo_dmg_fn := func(t: Dictionary, amt: int, k: String, d: Vector3, s: Dictionary) -> void:
			damage_fn.call(t, maxi(2, int(roundf(float(amt) * 0.75))), k, d, s)
		floater_fn.call(my_pos + Vector3(0.0, 1.68, 0.0), "★ 메아리 시전!", "volt")
		execute_hero_skill(a, target, actors, syn, board_scale, echo_dmg_fn, ring_fn, arc_fn, floater_fn, sync_hp_fn, spawn_drone_fn, skill_vfx_fn)
		a["_in_echo_cast"] = false
	a["_in_skill_cast"] = false
	sync_hp_fn.call(a)
	return true


func execute_reborn_judgment_recharge(
	a: Dictionary,
	target: Dictionary,
	actors: Array[Dictionary],
	_syn: Dictionary,
	board_scale: float,
	damage_fn: Callable,
	ring_fn: Callable,
	floater_fn: Callable,
	sync_hp_fn: Callable
) -> void:
	if target.is_empty() or not bool(target.get("alive", false)) or not bool(a.get("alive", false)):
		return
	var an: Node3D = a.get("node") as Node3D
	var tn: Node3D = target.get("node") as Node3D
	if not is_instance_valid(an) or not is_instance_valid(tn):
		return
	var tgt_pos: Vector3 = tn.position
	an.position = Vector3(clampf(tgt_pos.x - 0.55, -2.4, 2.4), 0.0, tgt_pos.z)
	var atk := ImprintHooks.get_effective_atk(a)
	var br := String(a.get("branch", ""))
	var charge_mult := 2.15 if br == "lancer_knight" else 1.45
	var stun_d := 1.6 if br == "lancer_knight" else 1.1
	RebornHooks.record_proc(imprint_procs, "judgment_chariot")
	ring_fn.call(tgt_pos + Vector3(0.0, 0.28, 0.0), Color("#facc15"), 0.38, 2.45, 0.34)
	floater_fn.call(an.position + Vector3(0.0, 1.56, 0.0), "❖ 심판 재돌진!", "volt")
	for f in actors:
		if not bool(f.get("ally", false)) and bool(f.get("alive", false)):
			var fn: Node3D = f.get("node") as Node3D
			if is_instance_valid(fn):
				var fp: Vector3 = fn.position
				if absf(fp.z - tgt_pos.z) <= 0.85 * board_scale and fp.distance_to(tgt_pos) <= 1.9 * board_scale:
					damage_fn.call(f, int(roundf(float(atk) * charge_mult)), "volt", Vector3.RIGHT, a)
					f["stun_t"] = maxf(float(f.get("stun_t", 0.0)), stun_d)
	sync_hp_fn.call(a)


func _radiate_overload_mana(caster: Dictionary, actors: Array[Dictionary], mana_amt: float, board_scale: float, arc_fn: Callable) -> void:
	if _mana_radiate_tick_lock:
		return
	_mana_radiate_tick_lock = true
	var cp: Vector3 = (caster["node"] as Node3D).position
	for other in actors:
		if other["ally"] and bool(other["alive"]) and other != caster:
			var op: Vector3 = (other["node"] as Node3D).position
			if op.distance_to(cp) <= ADJ_DIST * board_scale:
				gain_mana(other, mana_amt)
				arc_fn.call(cp + Vector3(0.0, 0.55, 0.0), op + Vector3(0.0, 0.55, 0.0))
	_mana_radiate_tick_lock = false


func _trigger_chain_arcs(origin_target: Dictionary, caster: Dictionary, actors: Array[Dictionary], max_chains: int, dmg: int, board_scale: float, damage_fn: Callable, arc_fn: Callable) -> void:
	var tp: Vector3 = (origin_target["node"] as Node3D).position
	var orig_burn := int(origin_target.get("burn_stacks", 0))
	var do_arc_ign := RunState.has_relic("arc_ignition") and orig_burn > 0
	var chained := 0
	for other in actors:
		if not other["ally"] and bool(other["alive"]) and other != origin_target:
			var op: Vector3 = (other["node"] as Node3D).position
			if op.distance_to(tp) <= 2.35 * board_scale:
				arc_fn.call(tp + Vector3(0.0, 0.50, 0.0), op + Vector3(0.0, 0.50, 0.0))
				damage_fn.call(other, dmg, "volt", (op - tp).normalized(), caster)
				if do_arc_ign:
					other["burn_stacks"] = mini(4, maxi(int(other.get("burn_stacks", 0)), orig_burn))
					RelicHooks.record_proc(imprint_procs, "arc_ignition")
				chained += 1
				if chained >= max_chains:
					break


## Fire Detonate Synergy: 5 Burn stacks trigger AoE max-HP blast + spread 2 stacks to nearby foes.
func apply_burn_stacks(
	target: Dictionary,
	stacks: int,
	source: Dictionary,
	actors: Array[Dictionary],
	syn: Dictionary,
	board_scale: float,
	damage_fn: Callable,
	ring_fn: Callable,
	floater_fn: Callable,
	skill_vfx_fn: Callable = Callable()
) -> void:
	if stacks <= 0 or target.is_empty() or not bool(target.get("alive", false)) or bool(target["ally"]):
		return
	var cur := int(target.get("burn_stacks", 0)) + stacks
	if float(target.get("burn_det_cd", 0.0)) > 0.0:
		target["burn_stacks"] = mini(4, cur)
		return
	if cur >= 5:
		target["burn_stacks"] = mini(3, cur - 5)
		target["burn_det_cd"] = 1.6
		var fire_lv := int(syn.get("fire", 0))
		var src_atk := maxf(8.0, float(source.get("atk", 12)))
		var blast := 0
		if bool(target.get("is_boss", false)):
			var raw_b := src_atk * (2.5 if fire_lv >= 4 else 1.8) + float(target["max_hp"]) * (0.048 if fire_lv >= 4 else 0.035)
			var cap_b := float(155 if fire_lv >= 4 else 115)
			blast = clampi(int(roundf(raw_b)), 24, int(cap_b))
		else:
			blast = maxi(20, int(roundf(src_atk * (2.2 if fire_lv >= 4 else 1.6) + float(target["max_hp"]) * (0.16 if fire_lv >= 4 else 0.10))))
		if not source.is_empty() and bool(source.get("ally", false)) and bool(source.get("alive", false)):
			var src_mhp := float(source.get("max_hp", 150))
			source["shield"] = int(source.get("shield", 0)) + (maxi(26, int(roundf(src_mhp * 0.17))) if fire_lv >= 4 else maxi(16, int(roundf(src_mhp * 0.11))))
		var tp: Vector3 = (target["node"] as Node3D).position
		if skill_vfx_fn.is_valid():
			skill_vfx_fn.call("fire_detonate", "", tp, tp, board_scale)
		else:
			ring_fn.call(tp + Vector3(0.0, 0.30, 0.0), Color("#ff4500"), 0.45, 2.8, 0.36)
		floater_fn.call(tp + Vector3(0.0, 1.30, 0.0), "★ 기폭 %d!" % blast, "fire")
		damage_fn.call(target, blast, "fire", Vector3.UP, source)
		ImprintHooks.on_burn_detonated(source, actors, false, floater_fn, func(_u: Dictionary) -> void: pass, imprint_procs)
		for other in actors:
			if not other["ally"] and bool(other["alive"]) and other != target:
				var op: Vector3 = (other["node"] as Node3D).position
				if op.distance_to(tp) <= 1.55 * board_scale:
					var sp_dmg := int(roundf(float(blast) * 0.40))
					if bool(other.get("is_boss", false)):
						sp_dmg = mini(sp_dmg, int(roundf(float(other["max_hp"]) * 0.025)))
					damage_fn.call(other, sp_dmg, "fire", (op - tp).normalized(), source)
					other["burn_stacks"] = mini(4, int(other.get("burn_stacks", 0)) + 1)
	else:
		target["burn_stacks"] = cur


## Frost Shatter Synergy: Frosted enemies below 15%/24% HP instantly shatter into AoE ice shards.
func check_frost_shatter(
	target: Dictionary,
	source: Dictionary,
	actors: Array[Dictionary],
	syn: Dictionary,
	board_scale: float,
	damage_fn: Callable,
	ring_fn: Callable,
	floater_fn: Callable,
	skill_vfx_fn: Callable = Callable()
) -> bool:
	if target.is_empty() or not bool(target.get("alive", false)) or bool(target["ally"]):
		return false
	var frost_lv := int(syn.get("frost", 0))
	var has_azs := (source.get("imprints", []) as Array).has("absolute_zero_scope")
	if (frost_lv < 2 and not has_azs) or float(target.get("slow_t", 0.0)) <= 0.0:
		return false
	var thresh := (0.24 if frost_lv >= 4 else 0.15) if frost_lv >= 2 else 0.10
	if has_azs:
		if frost_lv >= 2:
			thresh += 0.10
	if String(source.get("branch", "")) == "marksman":
		thresh += 0.06
	var hp_ratio := float(target["hp"]) / maxf(1.0, float(target["max_hp"]))
	if hp_ratio > thresh or int(target["hp"]) <= 0:
		return false
	if has_azs:
		ImprintHooks.record_proc(imprint_procs, "absolute_zero_scope")
	var tp: Vector3 = (target["node"] as Node3D).position
	if skill_vfx_fn.is_valid():
		skill_vfx_fn.call("frost_shatter", "", tp, tp, board_scale)
	else:
		ring_fn.call(tp + Vector3(0.0, 0.28, 0.0), Color("#38bdf8"), 0.4, 2.7, 0.36)
	if bool(target.get("is_boss", false)):
		if bool(target.get("boss_shattered", false)):
			return false
		target["boss_shattered"] = true
		var chunk := clampi(int(roundf(float(target["max_hp"]) * 0.12)), 48, 220)
		floater_fn.call(tp + Vector3(0.0, 1.40, 0.0), "◆ 파쇄 %d!" % chunk, "crit")
		damage_fn.call(target, chunk, "crit", Vector3.UP, source)
		gain_mana(source, 10.0)
		return true
	floater_fn.call(tp + Vector3(0.0, 1.35, 0.0), "◆ 파쇄 처형!", "crit")
	damage_fn.call(target, int(target["hp"]) + 999, "crit", Vector3.UP, source)
	gain_mana(source, 10.0)
	var sh_splash := maxi(16 if frost_lv >= 4 else 10, int(roundf(float(target["max_hp"]) * (0.16 if frost_lv >= 4 else 0.10))))
	for other in actors:
		if not other["ally"] and bool(other["alive"]) and other != target:
			var op: Vector3 = (other["node"] as Node3D).position
			if op.distance_to(tp) <= 1.65 * board_scale:
				var eff_sh := mini(sh_splash, 90) if bool(other.get("is_boss", false)) else sh_splash
				damage_fn.call(other, eff_sh, "normal", (op - tp).normalized(), source)
				other["slow_t"] = maxf(float(other.get("slow_t", 0.0)), 2.0)
	return true


## Jackpot Synergy & Imprint on enemy kill: Live Gold + Fever Charge directly during combat.
func on_enemy_killed(killer: Dictionary, syn: Dictionary, floater_fn: Callable) -> void:
	RunState.add_fever_charge(0.05)
	if killer.is_empty() or not bool(killer.get("ally", false)):
		return
	var jp_lv := int(syn.get("jackpot", 0))
	var has_imp: bool = (killer.get("imprints", []) as Array).has("jackpot_coin")
	var is_ass := String(killer.get("branch", "")) == "assassin"
	var gold_gain := 0
	var fever_bonus := 0.0
	if jp_lv >= 2:
		gold_gain += 4
		fever_bonus += 0.20
	elif jp_lv >= 1:
		gold_gain += 2
		fever_bonus += 0.10
	if has_imp:
		gold_gain += 3
		fever_bonus += 0.12
	if is_ass:
		gold_gain += 1
		fever_bonus += 0.08
	if gold_gain > 0:
		RunState.add_gold(gold_gain)
		RunState.add_fever_charge(fever_bonus)
		var kp: Vector3 = (killer["node"] as Node3D).position
		floater_fn.call(kp + Vector3(0.0, 1.42, 0.0), "+%dG 잭팟!" % gold_gain, "volt")


## Enemy Role Tick (Medic heal every 3.5s).
func step_enemy_roles(dt: float, actors: Array[Dictionary], ring_fn: Callable, floater_fn: Callable, sync_hp_fn: Callable, skill_vfx_fn: Callable = Callable()) -> void:
	for e in actors:
		if e["ally"] or not bool(e["alive"]) or bool(e.get("bench_preview", false)):
			continue
		var edef: Dictionary = GameCatalog.ENEMIES.get(String(e.get("id", "")), {})
		if String(edef.get("enemy_role", "")) != "medic":
			continue
		var mt := float(e.get("medic_cd", 3.5)) - dt
		if mt <= 0.0:
			e["medic_cd"] = 3.5
			var lowest: Dictionary = {}
			var low_ratio := 1.0
			for ally_e in actors:
				if not ally_e["ally"] and bool(ally_e["alive"]):
					var r := float(ally_e["hp"]) / maxf(1.0, float(ally_e["max_hp"]))
					if r < low_ratio:
						low_ratio = r
						lowest = ally_e
			if not lowest.is_empty() and low_ratio < 0.99:
				var heal_amt := maxi(16, int(roundf(float(lowest["max_hp"]) * 0.15)))
				lowest["hp"] = mini(int(lowest["max_hp"]), int(lowest["hp"]) + heal_amt)
				sync_hp_fn.call(lowest)
				var lp: Vector3 = (lowest["node"] as Node3D).position
				if skill_vfx_fn.is_valid():
					skill_vfx_fn.call("medic_repair", "", lp, lp, 1.0)
				else:
					ring_fn.call(lp + Vector3(0.0, 0.20, 0.0), Color("#4ade80"), 0.25, 1.35, 0.30)
				floater_fn.call(lp + Vector3(0.0, 1.25, 0.0), "+%d 수리" % heal_amt, "shield")
		else:
			e["medic_cd"] = mt

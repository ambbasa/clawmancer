extends SceneTree

## v5.4 4-Act (10W / 20W / 30W / 30W) Real-Engine Combat & Economy Balance Simulator
## Runs REAL BattleStage.gd + RunState.gd + GameCatalog.gd with wave-evolving claw capsule pools
## and +10강(2★) / +20강(3★) / +10강(초월) enhancement rules.
## Usage: godot --headless --path godot -s res://tests/run_4act_balance_sim.gd

const FIXED_DT := 0.05
const BASE_SEED := 20261220
const RUNS_PER_CASE := 16

var _battle: Node
var _sim_rng := RandomNumberGenerator.new()
var _last_snap: Dictionary = {}


func _initialize() -> void:
	await process_frame
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true
	sm.meta["max_act_unlocked"] = 4

	_battle = load("res://scripts/stages/BattleStage.gd").new()
	_battle.name = "SimBattle4Act"
	root.add_child(_battle)
	await process_frame
	_battle.set_stage_active(true)
	var am := root.get_node("/root/AudioManager")
	am.muted = true

	var eb := root.get_node("/root/EventBus")
	eb.battle_finished.connect(_on_battle_finished)

	# Lightweight visual stub (identical combat math)
	for u in GameCatalog.UNITS.values():
		_battle._model_cache[String(u["battle_glb"])] = null
	for e in GameCatalog.ENEMIES.values():
		_battle._model_cache[String(e["battle_glb"])] = null
	_battle._combat_vfx.clear()
	_battle._combat_vfx.bind_root(null)
	_battle._boss_ctrl._vfx_root = null
	_battle._vfx_root.queue_free()
	await process_frame
	_battle._vfx_root = null

	print("==========================================================================")
	print("CLAWMANCER v5.4 — 4-ACT (10/20/30/30W) +10/+20강 BALANCE SIMULATION")
	print("Runs/case: %d | dt=%.2fs | BaseSeed=%d" % [RUNS_PER_CASE, FIXED_DT, BASE_SEED])
	print("==========================================================================")

	var cases := [
		{"act": 1, "arch": "casual", "label": "1막 (10W) Casual "},
		{"act": 1, "arch": "average", "label": "1막 (10W) Average"},
		{"act": 1, "arch": "skilled", "label": "1막 (10W) Skilled"},
		{"act": 2, "arch": "average", "label": "2막 (20W) Average"},
		{"act": 2, "arch": "skilled", "label": "2막 (20W) Skilled"},
		{"act": 3, "arch": "average", "label": "3막 (30W) Average"},
		{"act": 3, "arch": "skilled", "label": "3막 (30W) Skilled"},
		{"act": 4, "arch": "skilled", "label": "4막 (30W) Skilled"},
	]

	for c in cases:
		await _run_act_case(int(c["act"]), String(c["arch"]), String(c["label"]))

	_run_determinism_check()

	_cleanup()
	_battle.queue_free()
	await process_frame
	quit(0)


func _on_battle_finished(victory: bool, _dmg: int) -> void:
	var bsum: Dictionary = _battle.get_last_battle_summary()
	_last_snap = {
		"victory": victory,
		"timed_out": _battle._battle_timer >= _battle.BATTLE_TIMEOUT_S,
		"duration": _battle._battle_timer,
		"avg_casts": float(bsum.get("avg_casts_per_ally", 0.0)),
	}


func _cleanup() -> void:
	for c in _battle._units_root.get_children():
		c.free()
	_battle._actors.clear()


func _pick_claw_hero(wave: int, rng: RandomNumberGenerator) -> String:
	var w: Dictionary = GameCatalog.get_wave_capsule_rarity_weights(wave)
	var r := rng.randf()
	var pool: Array[String]
	if r < float(w["common"]):
		pool = GameCatalog.get_heroes_by_rarities(["common"])
	elif r < float(w["common"]) + float(w["rare"]):
		pool = GameCatalog.get_heroes_by_rarities(["rare"])
	else:
		pool = GameCatalog.get_heroes_by_rarities(["epic"])
	if pool.is_empty():
		pool = GameCatalog.get_hero_ids()
	return pool[rng.randi() % pool.size()]


func _simulate_between_waves(rs: Node, arch: String, cur_w: int, rng: RandomNumberGenerator) -> void:
	# 0a. W1 Start Blessing 3-choice relic pick (matches real game)
	if cur_w == 1 and rs.relics.is_empty() and GameCatalog.feature_enabled("relics"):
		var start_choices: Array[String] = rs.roll_balanced_start_relics()
		if not start_choices.is_empty():
			rs.grant_relic(start_choices[0])
	# 0. Mod shop purchases (when mod_shop is enabled)
	if GameCatalog.feature_enabled("mod_shop") and arch != "casual":
		var m_order: Array[String] = ["power_grip", "precision_laser", "swivel", "l_hook", "magnet_coil", "chaos_shockwave"]
		var m_reserve := 18 if arch == "average" else 12
		for mid in m_order:
			var cur_lv: int = rs.get_mod_level(mid)
			var mdef: Dictionary = GameCatalog.CLAW_MODS[mid]
			if cur_lv >= int(mdef["max_lv"]):
				continue
			if arch == "average" and cur_lv >= 2:
				continue
			var mcost: int = GameCatalog.get_mod_upgrade_cost(mid, cur_lv)
			if rs.gold >= mcost + m_reserve:
				rs.buy_mod(mid)
				break
	# 1. Claw grabs using Jolt 3D measured CLAW_GRAB_TABLE
	var total_mlv := 0
	for mk in rs.claw_mods.keys():
		total_mlv += int(rs.claw_mods[mk])
	var m_tier := GameCatalog.get_mod_tier_from_total_levels(total_mlv)
	var act_id: int = int(rs.current_act)
	var grabs: int = rs.get_grabs_per_round()
	for _g in range(grabs):
		var ctype := GameCatalog.sample_claw_capsule_type(act_id, rng)
		var r_sk := rng.randf()
		var skill := "good"
		if arch == "casual":
			skill = "auto" if r_sk < 0.65 else ("good" if r_sk < 0.95 else "perfect")
		elif arch == "average":
			skill = "auto" if r_sk < 0.15 else ("good" if r_sk < 0.80 else "perfect")
		else:
			skill = "good" if r_sk < 0.35 else "perfect"
		var grab_rate := GameCatalog.get_measured_claw_grab_prob(act_id, m_tier, skill, ctype)
		if rng.randf() < grab_rate:
			var hid := _pick_claw_hero(cur_w, rng)
			rs.add_unit(hid)
		else:
			# Junk prop pickup
			var jks := ["rock", "can", "rubberduck"]
			var jk: String = jks[rng.randi() % jks.size()]
			rs.junk_inventory[jk] = int(rs.junk_inventory.get(jk, 0)) + 1

	# 2. Pusher coins & orbs (only earned AFTER W1 battle — W1 starts in CLAW without pre-seeded Pusher loot)
	if cur_w > 1:
		var orb_n := 1 if arch == "casual" else (2 if arch == "average" else 3)
		var orb_types := ["fire", "frost", "volt", "heal"]
		for _o in range(orb_n):
			var ot: String = orb_types[rng.randi() % orb_types.size()]
			rs.pending_orbs[ot] = int(rs.pending_orbs.get(ot, 0)) + 1
		var pusher_gold := 5 if arch == "casual" else (8 if arch == "average" else 11)
		rs.add_gold(pusher_gold)

	# 3. Buy deploy slots (average/skilled prioritize up to act cap)
	if arch != "casual":
		while rs.get_next_deploy_slot_cost() > 0 and rs.gold >= rs.get_next_deploy_slot_cost() + 10:
			rs.buy_deploy_slot()

	# 4. Feed bench units into main carry (+10강->2★, +20강->3★) & pick branch
	var deployed: Array[Dictionary] = rs.get_deployed_units()
	var bench: Array[Dictionary] = rs.get_bench_units()
	if not deployed.is_empty():
		# Pick highest-star or lowest-uid deployed unit as carry
		deployed.sort_custom(func(a, b): return int(a["star"]) * 100 + int(a["xp"]) > int(b["star"]) * 100 + int(b["xp"]))
		var carry: Dictionary = deployed[0]
		var carry_uid: int = int(carry["uid"])
		# Auto-absorb bench sacrifices (skilled absorbs all bench, average absorbs when >=2, casual when >=4)
		var min_keep := 0 if arch == "skilled" else (1 if arch == "average" else 3)
		while bench.size() > min_keep:
			var sac: Dictionary = bench.pop_back()
			rs.absorb_unit(carry_uid, int(sac["uid"]))
		# Feed junk to carry
		if arch != "casual":
			for jk in ["rock", "can", "rubberduck"]:
				while int(rs.junk_inventory.get(jk, 0)) > 0:
					rs.feed_junk_to_unit(carry_uid, jk)
		# Buy Forge Amp with surplus gold (keep 20G for interest if skilled)
		var reserve := 30 if arch == "skilled" else (20 if arch == "average" else 50)
		var amp_limit := 2 if arch == "skilled" else (1 if arch == "average" else 0)
		var amps_done := 0
		while amps_done < amp_limit and rs.gold >= GameCatalog.FORGE_AMP_COST + reserve:
			if not bool(rs.buy_forge_amp(carry_uid).get("ok", false)):
				break
			amps_done += 1
		# Resolve pending 2★ branch choice
		for u in rs.roster:
			if bool(u.get("pending_branch_choice", false)):
				var udef: Dictionary = GameCatalog.UNITS.get(String(u["unit_id"]), {})
				var brs: Dictionary = udef.get("branches", {})
				if not brs.is_empty():
					var bkeys := brs.keys()
					rs.choose_unit_branch(int(u["uid"]), String(bkeys[0]))

	# 5. Grant relic on boss waves (W5/10/15/20/25)
	if cur_w > 1 and rs.is_boss_wave(cur_w - 1) and rs.relics.size() < 6:
		var all_r := GameCatalog.get_relic_ids()
		for rid in all_r:
			if not rs.has_relic(rid):
				rs.grant_relic(rid)
				break

	# 6. Optimize front/back formation on real 3x4 ally half (x=0..2, y=0..3) + v5.9 tactical board tiles
	var front_slots := [Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 0), Vector2i(2, 3), Vector2i(1, 1), Vector2i(1, 2)]
	var back_slots := [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 0), Vector2i(0, 3), Vector2i(1, 0), Vector2i(1, 3)]
	var used_slots := {}
	var tile_aegis := Vector2i(-1, -1)
	var tile_haste := Vector2i(-1, -1)
	if arch != "casual":
		for t in _battle.get_active_board_tiles():
			if String(t.get("tile_id", "")) == "brass_aegis":
				tile_aegis = t["grid_pos"]
			elif String(t.get("tile_id", "")) == "clockwork_haste":
				tile_haste = t["grid_pos"]
	var dep_units: Array = rs.get_deployed_units()
	var placed_uids := {}
	# Average/Skilled bots place best tank on brass_aegis and best DPS on clockwork_haste
	if tile_aegis.x >= 0:
		var best_tank: Dictionary = {}
		var best_t_score := -1.0
		for u in dep_units:
			var udef: Dictionary = GameCatalog.UNITS.get(String(u["unit_id"]), {})
			if float(udef.get("range", 1.2)) < 2.2:
				var sc := float(int(u.get("star", 1)) * 100 + int(u.get("enhance_level", 0)) * 8 + int(udef.get("hp", 100)))
				if sc > best_t_score:
					best_t_score = sc
					best_tank = u
		if not best_tank.is_empty():
			best_tank["grid_pos"] = tile_aegis
			best_tank.erase("board_xz")
			used_slots[tile_aegis] = true
			placed_uids[int(best_tank["uid"])] = true
	if tile_haste.x >= 0:
		var best_dps: Dictionary = {}
		var best_d_score := -1.0
		for u in dep_units:
			if placed_uids.has(int(u["uid"])):
				continue
			var udef: Dictionary = GameCatalog.UNITS.get(String(u["unit_id"]), {})
			var sc := float(int(u.get("star", 1)) * 100 + int(u.get("enhance_level", 0)) * 10 + (40 if float(udef.get("range", 1.2)) >= 2.2 else 0))
			if sc > best_d_score:
				best_d_score = sc
				best_dps = u
		if not best_dps.is_empty():
			best_dps["grid_pos"] = tile_haste
			best_dps.erase("board_xz")
			used_slots[tile_haste] = true
			placed_uids[int(best_dps["uid"])] = true
	for u in dep_units:
		if placed_uids.has(int(u["uid"])):
			continue
		var udef: Dictionary = GameCatalog.UNITS.get(String(u["unit_id"]), {})
		var rng_val := float(udef.get("range", 1.2))
		var pref: Array = front_slots if rng_val < 2.2 else back_slots
		var alt: Array = back_slots if rng_val < 2.2 else front_slots
		var assigned := false
		for s in pref:
			if not used_slots.has(s):
				u["grid_pos"] = s
				u.erase("board_xz")
				used_slots[s] = true
				assigned = true
				break
		if not assigned:
			for s in alt:
				if not used_slots.has(s):
					u["grid_pos"] = s
					u.erase("board_xz")
					used_slots[s] = true
					break


func _run_single_battle(rs: Node, w: int, bseed: int, use_smash: bool) -> Dictionary:
	rs.wave = w
	rs.rng.seed = bseed
	_cleanup()
	_last_snap.clear()
	seed(bseed)
	_battle.start_battle()
	var steps := 0
	while _battle._in_battle and steps < 900:
		steps += 1
		if use_smash and _battle.is_smash_ready():
			if (not _battle.has_active_boss_telegraph() and _battle._battle_timer > 7.5) or _battle.has_active_boss_telegraph():
				_battle.trigger_battle_smash(true)
		_battle._process(FIXED_DT)
	return _last_snap.duplicate()


func _run_act_case(act_id: int, arch: String, label: String) -> void:
	var rs := root.get_node("/root/RunState")
	var clears := 0
	var w1_wins := 0
	var timeouts := 0
	var total_battles := 0
	var all_durs: Array[float] = []
	var boss_durs: Array[float] = []
	var max_wave_sum := 0.0
	var end_star_sum := 0.0
	var end_overfeed_sum := 0.0
	var end_slots_sum := 0.0
	var casts_sum := 0.0
	var use_smash := (arch != "casual")

	for i in range(RUNS_PER_CASE):
		if i % 8 == 0:
			await process_frame
		var rseed := BASE_SEED + act_id * 100000 + i * 73
		_sim_rng.seed = rseed
		rs.start_new_run(rseed, 0, false, act_id)
		var cleared := false
		var w1_tested := false
		var safety := 0
		var max_steps: int = rs.max_waves + 12
		while safety < max_steps:
			safety += 1
			var cw: int = rs.wave
			_simulate_between_waves(rs, arch, cw, _sim_rng)
			var res := _run_single_battle(rs, cw, rseed + safety * 197, use_smash)
			if cw == 1 and not w1_tested:
				w1_tested = true
				if bool(res.get("victory", false)):
					w1_wins += 1
			total_battles += 1
			casts_sum += float(res.get("avg_casts", 0.0))
			var dur := float(res.get("duration", 0.0))
			all_durs.append(dur)
			if rs.is_boss_wave(cw):
				boss_durs.append(dur)
			if bool(res.get("timed_out", false)):
				timeouts += 1
			if bool(res.get("victory", false)):
				if cw >= rs.max_waves:
					cleared = true
					break
			else:
				if rs.booth_hp <= 0:
					break
		if cleared:
			clears += 1
		max_wave_sum += float(rs.wave)
		end_slots_sum += float(rs.get_deployed_units().size())
		var best_st := 1
		var best_ov := 0
		for u in rs.roster:
			best_st = maxi(best_st, int(u.get("star", 1)))
			best_ov = maxi(best_ov, int(u.get("overfeed_lv", 0)))
		end_star_sum += float(best_st)
		end_overfeed_sum += float(best_ov)

	all_durs.sort()
	boss_durs.sort()
	var med_all := all_durs[all_durs.size() / 2] if not all_durs.is_empty() else 0.0
	var med_boss := boss_durs[boss_durs.size() / 2] if not boss_durs.is_empty() else 0.0
	var clr_pct := 100.0 * float(clears) / float(RUNS_PER_CASE)
	var w1_pct := 100.0 * float(w1_wins) / float(RUNS_PER_CASE)
	var to_pct := 100.0 * float(timeouts) / float(maxi(1, total_battles))
	var avg_casts := casts_sum / float(maxi(1, total_battles))
	print("  %s | Clear=%5.1f%% | W1=%5.1f%% | AvgW=%4.1f | MedTTK=%4.1fs (Boss=%4.1fs) | Casts=%3.1f/ally | TO=%4.1f%% | Max★=%.2f (초월=%.2f) | Slots=%.1f" % [
		label, clr_pct, w1_pct, max_wave_sum / float(RUNS_PER_CASE), med_all, med_boss, avg_casts, to_pct,
		end_star_sum / float(RUNS_PER_CASE), end_overfeed_sum / float(RUNS_PER_CASE), end_slots_sum / float(RUNS_PER_CASE)
	])


func _run_determinism_check() -> void:
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(424242, 0, false, 3)
	rs.add_unit("hero_archer")
	rs.add_unit("hero_spearman")
	var r1 := _run_single_battle(rs, 15, 12345, true)
	rs.start_new_run(424242, 0, false, 3)
	rs.add_unit("hero_archer")
	rs.add_unit("hero_spearman")
	var r2 := _run_single_battle(rs, 15, 12345, true)
	var ok: bool = (r1["victory"] == r2["victory"] and is_equal_approx(float(r1["duration"]), float(r2["duration"])))
	print("\n[Determinism Check (Act 3 W15 Boss)]: %s (t1=%.2f t2=%.2f win=%s)" % [
		"PASS" if ok else "FAIL", float(r1["duration"]), float(r2["duration"]), str(r1["victory"])
	])

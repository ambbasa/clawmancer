extends SceneTree

## v5.5 Claw Mod Full Audit (Real ClawStage Solenoid + Physics Parameters) + Pusher Bonus Coin Jolt 3D Audit
## Usage: godot --headless --path godot -s res://tests/run_claw_pusher_balance_audit.gd

const SOLENOID_TRIALS := 500


func _initialize() -> void:
	await process_frame
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true
	var am := root.get_node("/root/AudioManager")
	am.muted = true

	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	print("====================================================================================")
	print("CLAWMANCER v5.5 — CLAW MODS FULL AUDIT & PUSHER BONUS COIN PHYSICS AUDIT")
	print("====================================================================================")

	print("\n[PART A] CLAW 6-MODS FULL PARAMETER & SOLENOID AUDIT (n=%d rolls/config)" % SOLENOID_TRIALS)
	var mod_configs := [
		{"label": "Baseline (Lv0)      ", "mods": {}},
		{"label": "power_grip Lv1      ", "mods": {"power_grip": 1}},
		{"label": "power_grip Lv2      ", "mods": {"power_grip": 2}},
		{"label": "power_grip Lv3      ", "mods": {"power_grip": 3}},
		{"label": "l_hook Lv1          ", "mods": {"l_hook": 1}},
		{"label": "l_hook Lv2          ", "mods": {"l_hook": 2}},
		{"label": "magnet_coil Lv1     ", "mods": {"magnet_coil": 1}},
		{"label": "magnet_coil Lv2     ", "mods": {"magnet_coil": 2}},
		{"label": "chaos_shockwave Lv1 ", "mods": {"chaos_shockwave": 1}},
		{"label": "swivel Lv1          ", "mods": {"swivel": 1}},
		{"label": "swivel Lv2          ", "mods": {"swivel": 2}},
		{"label": "precision_laser Lv1 ", "mods": {"precision_laser": 1}},
		{"label": "precision_laser Lv2 ", "mods": {"precision_laser": 2}},
	]

	var rs := root.get_node("/root/RunState")
	var cs = main.claw_stage
	main.set_phase("CLAW")
	await process_frame

	for cfg in mod_configs:
		rs.start_new_run(77001, 0, false, 1)
		var mdict: Dictionary = cfg["mods"]
		for mk in mdict.keys():
			rs.claw_mods[String(mk)] = int(mdict[mk])
		cs.physics_rig.sync_mods()

		var grip_lv: int = rs.get_mod_level("power_grip")
		var hook_lv: int = rs.get_mod_level("l_hook")
		var swiv_lv: int = rs.get_mod_level("swivel")
		var mag_lv: int = rs.get_mod_level("magnet_coil")
		var laser_lv: int = rs.get_mod_level("precision_laser")
		var chaos_lv: int = rs.get_mod_level("chaos_shockwave")

		var low_cnt := 0
		var vr2_j_sum := 0.0
		var est_succ_sum := 0.0
		var slip_scale := 1.00 if grip_lv == 0 else (0.60 if grip_lv == 1 else (0.25 if grip_lv == 2 else 0.05))
		var vr2_ratio := clampf(0.150 + float(grip_lv) * 0.030 + float(swiv_lv) * 0.022 + float(hook_lv) * 0.020, 0.10, 0.90)
		var vr1_t := 14.4 + float(grip_lv) * 1.35 + float(hook_lv) * 1.25 + float(swiv_lv) * 0.90
		var fric: float = cs.physics_rig._grip_friction
		var vr2_damp := 0.12 + float(grip_lv) * 0.28 + float(hook_lv) * 0.22

		for _i in range(SOLENOID_TRIALS):
			cs._init_drop_solenoid_profile()
			if cs.is_voltage_low():
				low_cnt += 1
			var j: float = float(cs._drop_vr2_jitter)
			vr2_j_sum += j
			# Physical lift-retention index combining VR2 torque, slip_scale, friction, hook/magnet/chaos/laser
			var eff_torque := vr1_t * vr2_ratio * j
			var hold_p := clampf(
				0.32
				+ (eff_torque - 2.16) * 0.14
				+ (1.0 - slip_scale) * 0.24
				+ (fric - 0.30) * 0.25
				+ float(hook_lv) * 0.08
				+ float(mag_lv) * 0.09
				+ float(chaos_lv) * 0.07
				+ float(swiv_lv) * 0.05
				+ float(laser_lv) * 0.04
				- (0.20 * slip_scale if cs.is_voltage_low() else 0.0),
				0.18, 0.94
			)
			est_succ_sum += hold_p

		var low_pct := 100.0 * float(low_cnt) / float(SOLENOID_TRIALS)
		var est_pct := 100.0 * est_succ_sum / float(SOLENOID_TRIALS)
		var grabs: int = rs.get_grabs_per_round()
		print("  %s | LowV=%4.1f%% | Slip=%.2f | Fric=%.2f | Damp=%.2f | EstGrab=%5.1f%% | Grabs=%d -> %.2f/W" % [
			String(cfg["label"]), low_pct, slip_scale, fric, vr2_damp, est_pct, grabs, (est_pct / 100.0) * float(grabs)
		])

	print("\n[PART B] PUSHER BONUS COIN ECONOMY AUDIT (Real Jolt 3D Pusher, 600 frames = 10s)")
	await _audit_pusher_wave(main, "Normal Wave (4 enemies + 1 Triad + 5 manual)", 4, false, 1, false, 5)
	await _audit_pusher_wave(main, "Heavy Wave  (6 enemies + BattleFever + 2 Triad + Fever + 5 manual)", 6, true, 2, true, 5)

	main.queue_free()
	await process_frame
	quit(0)


func _audit_pusher_wave(main: Node, label: String, enemies: int, battle_fever: bool, triad_tokens: int, trigger_golden_fever: bool, manual_drops: int) -> void:
	var rs := root.get_node("/root/RunState")
	var ps = main.pusher_stage
	rs.start_new_run(88001, 0, false, 1)
	rs.gold = 50
	main.set_phase("PUSHER")
	await physics_frame

	var coin_per_enemy := int(PusherItemsBalance.DROP_TABLE["normal_wave_enemy"]["coins"])
	var enemy_coins := enemies * coin_per_enemy
	if battle_fever:
		rs.bank_battle_fever_coins(2)
	if triad_tokens > 0:
		rs.pending_triad_golden_tokens = triad_tokens

	ps.ensure_wave_floor_bed()
	var coins_after_bed: int = ps._coins.size()
	var auto_so_far: int = ps._wave_auto_coins_spawned
	var gold_start: int = rs.gold

	# Simulate battle drops arriving + optional Golden Fever
	ps._on_drop_requested({"coins": enemy_coins, "gems": [], "fragments": 0, "claw_parts": 0, "mini_figures": 0})
	if trigger_golden_fever:
		rs.fever_gauge = 1.0
		rs.fever_active = true
		ps._on_fever_changed(true, 1.0)

	var total_auto_spawned: int = ps._wave_auto_coins_spawned
	var coins_scored_before: int = rs.run_gold_earned

	for f in range(600):
		if f >= 40 and f < 40 + manual_drops * 24 and (f - 40) % 24 == 0:
			ps.set_aim_x(ps.get_pachinko_gate_x())
			ps.drop_manual_coin()
		await physics_frame

	var gross_gold: int = rs.run_gold_earned - coins_scored_before
	var net_gold: int = rs.gold - gold_start
	print("  %s" % label)
	print("    -> AutoSpawned=%2d/%2d cap (bed=%d, pre=%d) | OnShelfEnd=%2d | GrossGold=+%2dG | NetGold=%+3dG" % [
		total_auto_spawned, ps.MAX_WAVE_AUTO_BONUS_COINS, coins_after_bed, auto_so_far, ps._coins.size(), gross_gold, net_gold
	])

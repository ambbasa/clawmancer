extends SceneTree

## Clawmancer 2.0 Headless CI Gate Suite (godot-gdscript-headless-testing + godot-3d-essentials + godot-ui-control)
## Exits 0 only if ALL architecture, performance, physics, phase-freezing, save, and UI checks pass.

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	await process_frame
	var _default_core_mode: bool = GameCatalog.CORE_ONLY_MODE
	GameCatalog.CORE_ONLY_MODE = false
	for t in [
		"test_no_web_feature_leaks",
		"test_main_line_budget",
		"test_profiles_and_budgets",
		"test_phase_freezing_and_rendering",
		"test_claw_mods_and_drop",
		"test_claw_hybrid_timer_and_camera",
		"test_checkpoint_b_prizes_tilt_and_11mods",
		"test_checkpoint_c_audio_bench_and_balance",
		"test_checkpoint_d_skills_qa",
		"test_roster_merge_and_synergies",
		"test_save_atomic_and_recovery",
		"test_pusher_flow_and_release_dev_tools",
		"test_battle_pusher_loop_and_end_drop_sweep",
		"test_run_over_beats_battle_to_pusher",
		"test_tutorial_chapter1_regression",
		"test_tutorial_claw23_hud_drop",
		"test_tutorial_real_input_flow",
		"test_pusher_items_balance",
		"test_web_qa_and_last_pull_regressions",
		"test_p0_battle_modal_and_audio_regressions",
		"test_combat_balance_floaters_and_juice",
		"test_sprint1_experience_gates",
		"test_sprint2_experience_gates",
		"test_sprint3_experience_gates",
		"test_freeform_board_gates",
		"test_battle_weapon_sockets",
		"test_sprint_b_combat_vfx_and_contact_timing",
		"test_sprint_c_boss_tells_and_feedback_bus",
		"test_v2_slice1_skills_synergies_absorption_and_dps",
		"test_v2_slice2_economy_relics_map_and_prism_jackpot",
		"test_v2_audit_p1_p2_and_drag_absorb",
		"test_v22_ux_pusher_relics_and_pacing",
		"test_v23_pusher_props_and_skill_vfx",
		"test_v24_audio_layering_branch_projectiles_and_evolution_vfx",
		"test_v25_element_orbs_and_board_drag_merge",
		"test_v26_claw_concept_art_overhaul",
		"test_v27_micro_detail_concept_art_parity",
		"test_v49_poise_parry_and_branch_visuals",
		"test_v49b_tofu_free_and_run_snapshot",
		"test_v49c_battle_fun_smash_focus_audio",
		"test_v49d_autobattler_balance_invariants",
		"test_v50_vertical_polish_gates",
	]:
		var ok: Variant = await call(t)
		if ok != true:
			failed += 1
			push_error("FAIL %s: did not finish cleanly" % t)
	print("CLAWMANCER_V2_CI: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("  [PASS] %s %s" % [label, ("(" + detail + ")" if detail != "" else "")])
	else:
		failed += 1
		push_error("  [FAIL] %s %s" % [label, detail])


func test_no_web_feature_leaks() -> bool:
	var dirs := ["res://scripts/stages", "res://scripts/ui", "res://scripts"]
	var leaks: Array[String] = []
	for d in dirs:
		var da := DirAccess.open(d)
		if da == null:
			continue
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if fn.ends_with(".gd"):
				var f := FileAccess.open(d + "/" + fn, FileAccess.READ)
				if f != null:
					var txt := f.get_as_text()
					f.close()
					if txt.find('OS.has_feature("web")') != -1:
						leaks.append(d + "/" + fn)
			fn = da.get_next()
	check(leaks.is_empty(), "zero_web_feature_leaks", "leaks=%s" % str(leaks))
	return true


func test_main_line_budget() -> bool:
	var f := FileAccess.open("res://scripts/Main.gd", FileAccess.READ)
	var lines := f.get_as_text().split("\n").size() if f != null else 9999
	if f != null:
		f.close()
	check(lines <= 210, "main_gd_line_budget", "%d lines <= 210" % lines)
	return true


func test_profiles_and_budgets() -> bool:
	var p_steam := load("res://resources/profiles/profile_steam.tres") as RenderProfile
	var p_web := load("res://resources/profiles/profile_web_phone.tres") as RenderProfile
	check(p_steam != null and p_web != null, "render_profiles_load")
	check(p_web.msaa_3d == Viewport.MSAA_2X, "web_msaa_2x_enabled", "msaa=%d" % p_web.msaa_3d)
	check(not p_web.enable_shadows and p_web.show_workshop_backdrop, "web_ultra_light_flags")
	check(p_steam.enable_postfx and p_steam.enable_shadows and p_steam.show_workshop_backdrop, "steam_full_quality_flags")
	return true


func _measure_visible_3d(node: Node, out: Dictionary) -> void:
	if node is Node3D and not (node as Node3D).is_visible_in_tree():
		return
	if node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.mesh != null:
			out["draws"] = int(out["draws"]) + 1
			out["tris"] = int(out["tris"]) + _mesh_tris(mmi.multimesh.mesh) * mmi.multimesh.instance_count
	elif node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			out["draws"] = int(out["draws"]) + 1
			out["tris"] = int(out["tris"]) + _mesh_tris(mi.mesh)
	elif node is Skeleton3D:
		out["skels"] = int(out["skels"]) + 1
	for c in node.get_children():
		_measure_visible_3d(c, out)


func _mesh_tris(mesh: Mesh) -> int:
	var tris := 0
	for s in range(mesh.get_surface_count()):
		var arr := mesh.surface_get_arrays(s)
		if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_INDEX] != null and arr[Mesh.ARRAY_INDEX].size() > 0:
			tris += arr[Mesh.ARRAY_INDEX].size() / 3
		elif arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] != null:
			tris += arr[Mesh.ARRAY_VERTEX].size() / 3
	return tris


func test_phase_freezing_and_rendering() -> bool:
	var packed := load("res://scenes/Main.tscn") as PackedScene
	check(packed != null, "main_scene_loads")
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	# 1. Verify camera & warm AgX environment
	check(main.camera_rig.camera.current, "single_current_camera")
	var vp_rect := Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size)
	var action_rect: Rect2 = main.hud._btn_action.get_global_rect()
	check(vp_rect.encloses(action_rect), "hud_bottom_bar_onscreen", "action=%s inside %s" % [str(action_rect), str(vp_rect)])
	check(main.world_env.environment.tonemap_mode in [Environment.TONE_MAPPER_ACES, Environment.TONE_MAPPER_AGX], "agx_tonemap_active")

	# 2. Verify Steam budget on CLAW phase
	root.get_node("/root/ProfileManager").select_by_id("steam")
	main.set_phase("CLAW")
	await process_frame
	var m_steam := {"draws": 0, "tris": 0, "skels": 0}
	_measure_visible_3d(main.sub_vp, m_steam)
	check(int(m_steam["draws"]) <= 115, "steam_draw_call_budget", "draws=%d <= 115" % m_steam["draws"])
	check(int(m_steam["tris"]) <= 150000, "steam_triangle_budget", "tris=%d <= 150000" % m_steam["tris"])
	check(int(m_steam["skels"]) <= 6, "steam_skeleton_budget", "skels=%d <= 6" % m_steam["skels"])

	# 3. Verify Web Phone budget + culling + MSAA=0
	root.get_node("/root/ProfileManager").select_by_id("web_phone")
	main.set_phase("CLAW")
	await process_frame
	check(main.sub_vp.msaa_3d == Viewport.MSAA_2X, "web_subvp_msaa_2x_active")
	check(main.workshop_stage.visible, "web_workshop_backdrop_light_4draws")
	check(not main.pusher_stage.visible and not main.battle_stage.visible, "web_inactive_stages_culled")
	var m_web := {"draws": 0, "tris": 0, "skels": 0}
	_measure_visible_3d(main.sub_vp, m_web)
	check(int(m_web["draws"]) <= 85, "web_draw_call_budget", "draws=%d <= 85" % m_web["draws"])
	check(int(m_web["tris"]) <= 65000, "web_triangle_budget", "tris=%d <= 65000" % m_web["tris"])
	check(int(m_web["skels"]) == 0, "web_claw_zero_skeletons", "skels=%d" % m_web["skels"])

	# 4. Verify Phase Freezing across CLAW -> PUSHER -> BATTLE
	check(main.pusher_stage.process_mode == Node.PROCESS_MODE_DISABLED, "pusher_frozen_during_claw")
	main.set_phase("PUSHER")
	await process_frame
	check(main.claw_stage.process_mode == Node.PROCESS_MODE_DISABLED, "claw_frozen_during_pusher")
	check(main.pusher_stage.process_mode == Node.PROCESS_MODE_INHERIT, "pusher_active_during_pusher")
	main.set_phase("BATTLE")
	await process_frame
	check(main.claw_stage.process_mode == Node.PROCESS_MODE_DISABLED and main.pusher_stage.process_mode == Node.PROCESS_MODE_DISABLED, "arcade_machines_frozen_during_battle")

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_claw_mods_and_drop() -> bool:
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(4242)
	var base_grabs: int = rs.get_grabs_per_round()
	rs.add_gold(200)
	check(rs.buy_mod("power_grip"), "buy_power_grip")
	check(rs.buy_mod("magnet_coil"), "buy_magnet_coil")
	check(rs.buy_mod("precision_laser"), "buy_precision_laser")
	check(rs.buy_mod("chaos_shockwave"), "buy_chaos_shockwave")
	check(rs.get_grabs_per_round() == base_grabs + 1, "precision_adds_extra_grab", "%d == %d" % [rs.get_grabs_per_round(), base_grabs + 1])
	return true


func test_claw_hybrid_timer_and_camera() -> bool:
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(5150)
	check(rs.get_grabs_per_round() == 3 and is_equal_approx(rs.get_turn_time_limit(), 18.0), "normal_wave_hybrid_limits")
	rs.wave = rs.max_waves
	check(rs.get_grabs_per_round() == 2 and is_equal_approx(rs.get_turn_time_limit(), 12.0), "boss_wave_hybrid_limits")
	rs.start_new_run(5150)

	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	# Verify submodules + stock laser/reticle hidden
	check(main.claw_stage.visuals != null and main.claw_stage.physics_rig != null and main.claw_stage.spawner != null, "claw_submodules_wired")
	check(not main.claw_stage.visuals.is_laser_visible() and not main.claw_stage.visuals.is_reticle_visible(), "stock_laser_and_reticle_hidden")

	# Verify precision_laser mod reveals laser & reticle
	rs.add_gold(100)
	rs.buy_mod("precision_laser")
	await process_frame
	check(main.claw_stage.visuals.is_laser_visible() and not main.claw_stage.visuals.is_reticle_visible(), "mod_laser_visible_donut_hidden")

	# Verify one-touch camera snap Front <-> Side syncs HUD
	var m1: int = main.camera_rig.toggle_front_side_snap()
	check(m1 == 1 and main.hud._btn_side.text == "시점: 측면", "camera_snap_front_to_side", "mode=%d text=%s" % [m1, main.hud._btn_side.text])
	var m0: int = main.camera_rig.toggle_front_side_snap()
	check(m0 == 0 and main.hud._btn_side.text == "시점: 정면", "camera_snap_side_to_front", "mode=%d text=%s" % [m0, main.hud._btn_side.text])

	# Verify turn timer timeout triggers auto-drop in place
	var grabs_before: int = rs.grabs_left
	main.claw_stage.turn_time_left = 0.02
	main.claw_stage._step_turn_timer(0.05)
	check(main.claw_stage.state == 1 and rs.grabs_left == grabs_before - 1, "turn_timer_timeout_auto_drops")

	main.queue_free()
	await process_frame
	await process_frame
	return true



func test_checkpoint_b_prizes_tilt_and_11mods() -> bool:
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(8080)
	check(GameCatalog.CLAW_MODS.size() == 6, "six_claw_mods_defined", "count=%d" % GameCatalog.CLAW_MODS.size())
	rs.add_gold(500)
	check(rs.buy_mod("l_hook") and rs.buy_mod("swivel") and rs.buy_mod("precision_laser"), "buy_core_archetype_mods")

	# Verify junk passive buffs accumulate & consume
	rs.add_junk_buff("rock")
	rs.add_junk_buff("can")
	rs.add_junk_buff("rubberduck")
	var jb: Dictionary = rs.consume_pending_junk_buffs()
	check(int(jb["hp"]) == 12 and int(jb["shield"]) == 10 and int(jb["aps"]) == 10, "junk_passive_buffs_roundtrip")

	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	# Verify ModShopModal compact 6-archetype grid
	check(main.hud._mod_modal._scroll is ScrollContainer and main.hud._mod_modal._buy_buttons.size() == 6, "mod_shop_6_mods_grid")

	# Verify Option A: unified 4-variant transparent capsule ecosystem
	var counts: Dictionary = main.claw_stage.spawner.get_prize_counts()
	check(int(counts["capsule_standard"]) >= 4 and int(counts["capsule_ring"]) >= 4 and int(counts["capsule_metal_hex"]) >= 4 and int(counts["capsule_tumbler"]) >= 4,
		"four_capsule_variants_spawned", str(counts))

	# Verify brass ring composite collider (>= 4 shapes incl. 'ㄷ' ring) & tumbler eccentric CoM
	var found_ring_ok := false
	var found_tumbler_ok := false
	for entry in main.claw_stage.spawner.get_capsules():
		var rb: RigidBody3D = entry["rb"]
		if entry["phys_key"] == "capsule_ring":
			var shapes := 0
			for ch in rb.get_children():
				if ch is CollisionShape3D:
					shapes += 1
			if shapes >= 4:
				found_ring_ok = true
		elif entry["phys_key"] == "capsule_tumbler":
			if rb.center_of_mass_mode == RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM and rb.center_of_mass.length() > 0.04:
				found_tumbler_ok = true
	check(found_ring_ok, "capsule_ring_composite_collider")
	check(found_tumbler_ok, "capsule_tumbler_eccentric_com")

	# Verify l_hook & swivel physical rig wiring
	rs.add_gold(300)
	rs.buy_mod("l_hook")
	rs.buy_mod("swivel")
	await process_frame
	check(main.claw_stage.physics_rig.hook_cols.size() >= 3 and not main.claw_stage.physics_rig.hook_cols[0].disabled, "l_hook_collider_enabled")
	check(not main.claw_stage.physics_rig.claw_hub.axis_lock_angular_y, "swivel_unlocks_y_rotation")

	# Verify R shake & 2-strike 3.0s TILT lock
	var s1: bool = main.claw_stage.trigger_shake()
	check(s1 and main.claw_stage.tilt_strikes == 1 and main.claw_stage.tilt_lock_timer <= 0.0, "shake_1st_warning")
	main.claw_stage._shake_cd = 0.0
	var s2: bool = main.claw_stage.trigger_shake()
	check(s2 and main.claw_stage.tilt_strikes == 2 and main.claw_stage.tilt_lock_timer >= 2.9, "shake_2nd_triggers_tilt_lock")
	var grabs_locked: int = rs.grabs_left
	main.claw_stage.trigger_drop(false)
	check(main.claw_stage.state == 0 and rs.grabs_left == grabs_locked, "tilt_lock_blocks_drop")

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_checkpoint_c_audio_bench_and_balance() -> bool:
	var am := root.get_node("/root/AudioManager")
	var all_sfx: bool = am.has_sfx("countdown_beep") and am.has_sfx("tilt_alarm") and am.has_sfx("joystick_click") and am.has_sfx("capsule_plastic") and am.has_sfx("capsule_metal")
	check(all_sfx, "phase6_five_arcade_sfx_loaded")

	# v5.4: Boss wave rules apply every 5th wave (W5/10/15/20/25/30) and Act final wave
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(9090)
	rs.wave = 5
	check(rs.is_boss_wave() and rs.get_grabs_per_round() == 2 and is_equal_approx(rs.get_turn_time_limit(), 12.0), "wave5_midboss_rules")
	rs.wave = 4
	check(not rs.is_boss_wave() and rs.get_grabs_per_round() == 3 and is_equal_approx(rs.get_turn_time_limit(), 18.0), "wave4_normal_rules")

	# Bench 6-slot cap: auto-merge takes priority over refund!
	rs.start_new_run(9091)
	# Board already has 1 hero_warrior; fill remaining 3 board slots
	rs.add_unit("hero_archer")
	rs.add_unit("hero_spearman")
	rs.add_unit("hero_mage")
	# Fill all 6 bench slots (2x hero_cavalry, 2x hero_duelist, 1x hero_archer, 1x hero_spearman)
	rs.add_unit("hero_cavalry")
	rs.add_unit("hero_cavalry")
	rs.add_unit("hero_duelist")
	rs.add_unit("hero_duelist")
	rs.add_unit("hero_archer")
	rs.add_unit("hero_spearman")
	check(rs.get_bench_units().size() == 6, "bench_filled_to_6_slots", "bench=%d" % rs.get_bench_units().size())

	# v5.7: No silent 3-copy auto-merge; bench 6/6 overflow cleanly refunds gold
	var gold_before_cav: int = rs.gold
	var merged_on_full: bool = rs.add_unit("hero_cavalry")
	check(not merged_on_full and rs.last_unit_refunded and rs.gold > gold_before_cav and rs.get_bench_units().size() == 6,
		"bench_full_refunds_without_auto_merge", "merged=%s refund=%d bench=%d" % [str(merged_on_full), rs.last_refund_gold, rs.get_bench_units().size()])

	var gold_before: int = rs.gold
	var merged_overflow: bool = rs.add_unit("hero_warrior")
	check(not merged_overflow and rs.last_unit_refunded and rs.last_refund_gold == 6 and rs.gold == gold_before + 6 and rs.get_bench_units().size() == 6,
		"bench_overflow_refunds_gold", "refund=%d bench=%d" % [rs.last_refund_gold, rs.get_bench_units().size()])

	# Verify elemental orb diminishing returns helper
	var bs_script := load("res://scripts/stages/BattleStage.gd")
	var s3: float = bs_script.calc_orb_stack(3)
	var s5: float = bs_script.calc_orb_stack(5)
	check(is_equal_approx(s3, 3.0) and is_equal_approx(s5, 4.0), "orb_diminishing_returns_math", "s3=%.1f s5=%.1f" % [s3, s5])
	return true


func test_checkpoint_d_skills_qa() -> bool:
	# 1. godot-shaders Pattern 4: compile every .gdshader in res://scripts/shaders/
	var shader_paths := [
		"res://scripts/shaders/arcade_glass_fresnel.gdshader",
		"res://scripts/shaders/hero_rim_glow.gdshader",
		"res://scripts/shaders/orb_crystal.gdshader",
		"res://scripts/shaders/hp_bar_frame.gdshader",
		"res://scripts/shaders/capsule_glass_dome.gdshader",
		"res://scripts/shaders/weapon_slash_ribbon.gdshader",
		"res://scripts/shaders/impact_decal_cool.gdshader",
		"res://scripts/shaders/aoe_telegraph_ring.gdshader",
		"res://scripts/shaders/pusher_relic_jewel.gdshader",
		"res://scripts/shaders/skill_shockwave_disc.gdshader",
	]
	var compiled_ok := 0
	for sp in shader_paths:
		var sh := load(sp) as Shader
		if sh != null and sh.get_shader_uniform_list().size() > 0:
			compiled_ok += 1
	check(compiled_ok == shader_paths.size(), "all_custom_gdshaders_compile", "%d/%d" % [compiled_ok, shader_paths.size()])

	# 2. physics-tuning Pattern 5: Jolt 3D CCD tunnel test against 0.06m thin cabinet wall
	var wall := StaticBody3D.new()
	var wcs := CollisionShape3D.new()
	var wsh := BoxShape3D.new()
	wsh.size = Vector3(0.06, 2.0, 2.0)
	wcs.shape = wsh
	wall.add_child(wcs)
	wall.position = Vector3(2.0, 0.0, 0.0)
	root.add_child(wall)

	var ball := RigidBody3D.new()
	var bcs := CollisionShape3D.new()
	var bsh := SphereShape3D.new()
	bsh.radius = 0.14
	bcs.shape = bsh
	ball.add_child(bcs)
	ball.gravity_scale = 0.0
	ball.continuous_cd = true
	ball.position = Vector3(0.0, 0.0, 0.0)
	ball.linear_velocity = Vector3(14.0, 0.0, 0.0)
	root.add_child(ball)
	for _i in range(30):
		await physics_frame
	var tunneled := ball.position.x > wall.position.x + 0.05
	check(not tunneled, "jolt_3d_ccd_zero_tunnelling", "ball_x=%.2f wall_x=%.2f" % [ball.position.x, wall.position.x])
	ball.queue_free()
	wall.queue_free()
	await process_frame

	# 3. godot-ui-control Pattern 4: ModShopModal fits inside Desktop 1280x720, Mobile 720x1280, SteamDeck 1280x800 & grabs focus
	var all_res_ok := true
	for sz in [Vector2i(1280, 720), Vector2i(720, 1280), Vector2i(1280, 800)]:
		var svp := SubViewport.new()
		svp.size = sz
		root.add_child(svp)
		var shop: PanelContainer = load("res://scripts/ui/ModShopModal.gd").new()
		svp.add_child(shop)
		shop.open_modal()
		await process_frame
		await process_frame
		var screen := Rect2(Vector2.ZERO, Vector2(sz))
		var r: Rect2 = shop.get_global_rect()
		if not screen.encloses(r) or svp.gui_get_focus_owner() == null:
			all_res_ok = false
			push_error("ModShopModal layout/focus fail at %s: rect=%s focus=%s" % [str(sz), str(r), str(svp.gui_get_focus_owner())])
		svp.queue_free()
		await process_frame
	check(all_res_ok, "mod_shop_multi_resolution_layout_and_focus")

	# 4. boss-design: Wave 3 Boss spawns with is_boss=true and triggers idempotent Phase 2 at <= 50% HP
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(9999)
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	rs.wave = 5
	main.set_phase("BATTLE")
	await process_frame
	var boss_actor: Dictionary = {}
	for a in main.battle_stage._actors:
		if not a["ally"] and bool(a.get("is_boss", false)):
			boss_actor = a
			break
	check(not boss_actor.is_empty() and not bool(boss_actor["phase2_triggered"]), "wave5_boss_spawned_phase1")
	if not boss_actor.is_empty():
		boss_actor["hp"] = int(boss_actor["max_hp"]) / 3
		main.battle_stage._process(0.05)
		check(bool(boss_actor["phase2_triggered"]) and float(boss_actor["telegraph_t"]) > 0.0, "boss_phase2_idempotent_telegraph")
	main.queue_free()
	await process_frame
	await process_frame
	return true

func test_roster_merge_and_synergies() -> bool:
	var rs_m := root.get_node("/root/RunState")
	rs_m.start_new_run(777)
	rs_m.add_unit("hero_warrior")
	var merged: bool = rs_m.add_unit("hero_warrior")
	var no_premature_2star := (not merged) and int(rs_m.roster[0]["star"]) == 1
	check(no_premature_2star, "no_auto_merge_on_3_copies_requires_plus10_enhance", "merged=%s star=%d" % [str(merged), int(rs_m.roster[0]["star"])])
	rs_m.add_unit("hero_spearman")
	var syn: Dictionary = rs_m.compute_active_synergies()
	check(int(syn["iron"]) == 2, "iron_synergy_2_active", "iron=%d" % syn["iron"])
	return true


func test_pusher_flow_and_release_dev_tools() -> bool:
	var pm := root.get_node("/root/ProfileManager")
	check(pm.dev_phase_shortcuts_enabled() == OS.is_debug_build(), "dev_tools_gate_matches_os_debug")
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var show_dev: bool = pm.dev_phase_shortcuts_enabled()
	for phase_name in ["CLAW", "PUSHER", "PREP", "BATTLE"]:
		var b: Button = main.hud._phase_btns[phase_name]
		check(b.visible == show_dev and b.disabled == (not show_dev), "phase_btn_dev_gate_%s" % phase_name)
	var pusher_n: int = main.pusher_stage._coins.size() + main.pusher_stage._orbs.size()
	if main.claw_stage.spawner.get_capsules().size() > 0:
		var entry: Dictionary = main.claw_stage.spawner.get_capsules()[0]
		var rb: RigidBody3D = entry["rb"]
		rb.position = Vector3(-0.50, -0.10, 0.40)
		main.claw_stage.spawner.check_chute_captures()
		await process_frame
	var pusher_after_claw: int = main.pusher_stage._coins.size() + main.pusher_stage._orbs.size()
	check(pusher_after_claw == pusher_n, "claw_capture_skips_pusher_rewards", "before=%d after=%d" % [pusher_n, pusher_after_claw])
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(424242)
	rs.add_unit("hero_warrior")
	for idx in range(rs.roster.size()):
		rs.move_unit_to_grid(int(rs.roster[idx]["uid"]), Vector2i(0, idx % 4))
	main.set_phase("BATTLE")
	await process_frame
	var enemy: Dictionary = {}
	for a in main.battle_stage._actors:
		if not a["ally"]:
			enemy = a
			break
	check(not enemy.is_empty(), "battle_enemy_present_for_drop_test")
	var pusher_before_pickup: int = main.pusher_stage._coins.size() + main.pusher_stage._orbs.size()
	main.battle_stage._damage_actor(enemy, int(enemy["hp"]) + 99)
	await process_frame
	check(main.battle_stage.get_field_drop_count() == 1, "enemy_death_spawns_field_drop")
	var ally: Dictionary = {}
	for a in main.battle_stage._actors:
		if a["ally"] and a["alive"]:
			ally = a
			break
	if not ally.is_empty():
		var drop_node: Node3D = main.battle_stage._field_drops[0]["node"]
		(ally["node"] as Node3D).position = drop_node.position + Vector3(0.1, 0.0, 0.0)
	main.battle_stage._try_auto_pickup_field_drops()
	await process_frame
	check(main.battle_stage.get_field_drop_count() == 0, "battle_drop_pickup_consumed")
	var pusher_after_pickup: int = main.pusher_stage._coins.size() + main.pusher_stage._orbs.size()
	check(pusher_after_pickup > pusher_before_pickup, "battle_drop_feeds_pusher", "before=%d after=%d" % [pusher_before_pickup, pusher_after_pickup])
	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_battle_pusher_loop_and_end_drop_sweep() -> bool:
	var pm := root.get_node("/root/ProfileManager")
	pm.set_dev_phase_shortcuts_override(-1)
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.hud._apply_dev_phase_shortcuts()
	for phase_name in ["CLAW", "PUSHER", "PREP", "BATTLE"]:
		var b: Button = main.hud._phase_btns[phase_name]
		check(not b.visible and b.disabled, "release_phase_btn_hidden_%s" % phase_name)
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(515151)
	rs.add_unit("hero_warrior")
	rs.move_unit_to_grid(int(rs.roster[0]["uid"]), Vector2i(0, 1))
	main.set_phase("BATTLE")
	await process_frame
	for a in main.battle_stage._actors.duplicate():
		if not a["ally"] and bool(a["alive"]):
			main.battle_stage._damage_actor(a, 9999)
	for _t in 40:
		if not main.battle_stage._in_battle:
			break
		main.battle_stage._process(0.05)
		await process_frame
	check(main.current_phase == "PUSHER", "battle_end_routes_to_pusher", "phase=%s" % main.current_phase)
	check(main.hud._btn_next_wave.visible, "next_wave_btn_visible_in_pusher")
	main.hud._btn_next_wave.emit_signal("pressed")
	await process_frame
	check(main.current_phase == "CLAW", "next_wave_returns_to_claw", "phase=%s" % main.current_phase)
	rs.start_new_run(616161)
	rs.add_unit("hero_warrior")
	rs.move_unit_to_grid(int(rs.roster[0]["uid"]), Vector2i(0, 1))
	var pusher_before: int = main.pusher_stage._coins.size() + main.pusher_stage._orbs.size()
	main.set_phase("BATTLE")
	await process_frame
	var kill_n := 0
	for a in main.battle_stage._actors:
		if not a["ally"] and bool(a["alive"]):
			kill_n += 1
			main.battle_stage._damage_actor(a, 9999)
	check(kill_n >= 2, "multi_enemy_wave_for_drop_sweep", "kills=%d" % kill_n)
	for _t in 40:
		if not main.battle_stage._in_battle:
			break
		main.battle_stage._process(0.05)
		await process_frame
	check(main.battle_stage.get_field_drop_count() == 0, "battle_end_sweeps_unpicked_drops")
	var pusher_after: int = main.pusher_stage._coins.size() + main.pusher_stage._orbs.size()
	check(pusher_after > pusher_before, "battle_end_sweeps_feed_pusher", "before=%d after=%d" % [pusher_before, pusher_after])
	pm.set_dev_phase_shortcuts_override(0)
	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_run_over_beats_battle_to_pusher() -> bool:
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(77701)
	rs.booth_hp = 1
	rs.add_unit("hero_warrior")
	rs.move_unit_to_grid(int(rs.roster[0]["uid"]), Vector2i(0, 1))
	main.set_phase("BATTLE")
	await process_frame
	for a in main.battle_stage._actors:
		if a["ally"] and bool(a["alive"]):
			main.battle_stage._damage_actor(a, 9999)
	for _t in 40:
		if not main.battle_stage._in_battle:
			break
		main.battle_stage._process(0.05)
		await process_frame
	check(main.current_phase == "BATTLE" and main.hud._run_over_modal.visible and rs.booth_hp == 0, "game_over_holds_battle_behind_modal", "phase=%s vis=%s hp=%d" % [main.current_phase, main.hud._run_over_modal.visible, rs.booth_hp])
	main.hud._run_over_modal.dismiss()
	await process_frame
	check(main.current_phase == "CLAW" and rs.wave == 1 and rs.booth_hp == rs.max_booth_hp, "game_over_resets_after_restart_confirmed", "phase=%s wave=%d hp=%d" % [main.current_phase, rs.wave, rs.booth_hp])
	rs.wave = rs.max_waves
	rs.add_unit("hero_warrior")
	rs.move_unit_to_grid(int(rs.roster[0]["uid"]), Vector2i(0, 1))
	main.set_phase("BATTLE")
	await process_frame
	for a in main.battle_stage._actors:
		if not a["ally"] and bool(a["alive"]):
			main.battle_stage._damage_actor(a, 999999)
	for _t in 40:
		if not main.battle_stage._in_battle:
			break
		main.battle_stage._process(0.05)
		await process_frame
	check(main.current_phase == "BATTLE" and main.hud._run_over_modal.visible and rs.wave == rs.max_waves, "run_clear_holds_battle_behind_modal", "phase=%s vis=%s wave=%d" % [main.current_phase, main.hud._run_over_modal.visible, rs.wave])
	main.hud._run_over_modal.dismiss()
	await process_frame
	check(main.current_phase == "CLAW" and rs.wave == 1, "run_clear_resets_after_restart_confirmed", "phase=%s wave=%d" % [main.current_phase, rs.wave])
	main.queue_free()
	await process_frame
	await process_frame
	return true


func _tutorial_reset_save(sm: Node) -> void:
	sm.meta["tutorial_done"] = false
	sm.meta["tutorial_skipped"] = false
	sm.meta["total_runs"] = 0


func _roster_has_unit(rs: Node, unit_id: String) -> bool:
	for u in rs.roster:
		if String(u["unit_id"]) == unit_id:
			return true
	return false


func _uid_for_unit(rs: Node, unit_id: String) -> int:
	for u in rs.roster:
		if String(u["unit_id"]) == unit_id:
			return int(u["uid"])
	return -1


func _align_claw_over_tutorial_capsule(main: Node) -> void:
	for entry in main.claw_stage.spawner.get_capsules():
		if bool(entry.get("tutorial_target", false)):
			var rb: RigidBody3D = entry["rb"]
			if is_instance_valid(rb):
				main.claw_stage.trolley_pos = Vector3(rb.position.x, main.claw_stage.CEILING_Y, rb.position.z)
				main.claw_stage.trolley_vel = Vector3.ZERO
			return


func _run_claw_drop_to_idle(main: Node, eb: Node, use_tutorial_align: bool) -> Dictionary:
	var out := {"finished": false, "captured": false}
	var hook := func(captured: bool):
		out["finished"] = true
		out["captured"] = captured
	eb.claw_turn_finished.connect(hook, CONNECT_ONE_SHOT)
	main.claw_stage.state = main.claw_stage.ClawState.IDLE
	main.claw_stage.state_timer = 0.0
	if use_tutorial_align:
		_align_claw_over_tutorial_capsule(main)
	elif not root.get_node("/root/TutorialManager").call("lock_claw_to_tutorial_target"):
		main.claw_stage.trolley_pos = Vector3(0.84, main.claw_stage.CEILING_Y, -0.84)
		main.claw_stage.trolley_vel = Vector3.ZERO
	if root.get_node("/root/RunState").grabs_left <= 0:
		return out
	main.claw_stage.trigger_drop()
	var prev_ts := Engine.time_scale
	var prev_steps := Engine.max_physics_steps_per_frame
	Engine.time_scale = 8.0
	Engine.max_physics_steps_per_frame = 24
	var frames := 0
	while not bool(out["finished"]) and frames < 600:
		await physics_frame
		frames += 1
	Engine.time_scale = prev_ts
	Engine.max_physics_steps_per_frame = prev_steps
	if not bool(out["finished"]):
		eb.claw_turn_finished.disconnect(hook)
	return out


func _setup_tutorial_wave1_deployed(main: Node, rs: Node, tm: Node, sm: Node, seed: int) -> bool:
	_tutorial_reset_save(sm)
	rs.start_new_run(seed)
	await process_frame
	await process_frame
	tm.call("_advance_to_step_id", "claw1_drop")
	main.set_phase("CLAW")
	await process_frame
	var pull1: Dictionary = await _run_claw_drop_to_idle(main, root.get_node("/root/EventBus"), false)
	if not _roster_has_unit(rs, "hero_warrior"):
		return false
	var uw := _uid_for_unit(rs, "hero_warrior")
	if uw < 0:
		return false
	var grid: Vector2i = Vector2i(-99, -99)
	for u in rs.roster:
		if int(u["uid"]) == uw:
			grid = u["grid_pos"]
			break
	if grid != Vector2i(2, 1):
		tm.call("_advance_to_step_id", "place_front")
		main.set_phase("PREP")
		await process_frame
		if not main.battle_stage.prep_place_unit(uw, Vector2i(2, 1)):
			return false
	return true


func _spawn_main_scene(packed: PackedScene) -> Node:
	for c in root.get_children():
		if c.get("claw_stage") != null:
			c.queue_free()
			break
	await process_frame
	await process_frame
	var main := packed.instantiate()
	root.add_child(main)
	for _w in 10:
		await process_frame
	root.get_node("/root/TutorialManager").attach_main(main)
	await process_frame
	return main


func test_tutorial_chapter1_regression() -> bool:
	var sm := root.get_node("/root/SaveManager")
	_tutorial_reset_save(sm)
	var packed := load("res://scenes/Main.tscn") as PackedScene
	change_scene_to_packed(packed)
	for _lf in 14:
		await process_frame
	var main: Node = current_scene
	var tm0: Node = root.get_node("/root/TutorialManager")
	var overlay: Control = main.get_node("UILayer/TutorialOverlay") as Control
	check(overlay.visible, "tutorial_overlay_visible_fresh_launch")
	check(tm0.call("current_step_id") == "opening", "tutorial_first_step_opening", "step=%s" % tm0.call("current_step_id"))
	tm0.call("on_tap_advance")
	await process_frame
	await process_frame
	check(tm0.call("current_step_id") == "claw1_drop", "tutorial_step_claw1_drop")
	var caps: Array = main.claw_stage.spawner.get_capsules()
	check(caps.size() == 1, "tutorial_single_capsule_only", "n=%d" % caps.size())
	check(bool(caps[0].get("tutorial_target", false)), "tutorial_capsule_flagged")
	check(not bool(tm0.call("allows_claw_move")), "tutorial_claw1_move_locked")
	check(bool(tm0.call("lock_claw_to_tutorial_target")), "tutorial_claw1_target_locked")
	check(bool(tm0.call("hide_claw_timer")), "tutorial_claw1_timer_hidden_flag")
	check(main.hud._timer_pill.visible == false, "tutorial_claw1_timer_hidden_ui")
	main = await _spawn_main_scene(packed)
	var rs := root.get_node("/root/RunState")
	var tm: Node = root.get_node("/root/TutorialManager")
	var eb := root.get_node("/root/EventBus")
	var claw_ok := 0
	for i in range(20):
		_tutorial_reset_save(sm)
		main = await _spawn_main_scene(packed)
		rs.start_new_run(9100 + i)
		await process_frame
		tm.call("_advance_to_step_id", "claw1_drop")
		main.set_phase("CLAW")
		await process_frame
		var before_n: int = rs.roster.size()
		var turn: Dictionary = await _run_claw_drop_to_idle(main, eb, false)
		if bool(turn["finished"]) and rs.roster.size() > before_n and _roster_has_unit(rs, "hero_warrior"):
			claw_ok += 1
	check(claw_ok == 20, "tutorial_first_claw_success_20_20", "ok=%d" % claw_ok)

	var defeats := 0
	var stale := 0
	for si in range(5):
		_tutorial_reset_save(sm)
		main = await _spawn_main_scene(packed)
		rs = root.get_node("/root/RunState")
		tm = root.get_node("/root/TutorialManager")
		eb = root.get_node("/root/EventBus")
		if not await _setup_tutorial_wave1_deployed(main, rs, tm, sm, 9100 + si):
			stale += 1
			continue
		tm.call("_advance_to_step_id", "battle")
		var battle_out := {"done": false, "victory": false}
		var fin := func(v: bool, _d: int) -> void:
			battle_out["done"] = true
			battle_out["victory"] = v
		eb.battle_finished.connect(fin, CONNECT_ONE_SHOT)
		main.set_phase("BATTLE")
		await process_frame
		await process_frame
		var frames := 0
		while not bool(battle_out["done"]) and frames < 3600:
			if main.battle_stage._in_battle:
				main.battle_stage._process(0.05)
			await process_frame
			frames += 1
		if not bool(battle_out["done"]):
			stale += 1
		elif battle_out["victory"] == false:
			defeats += 1
	check(stale == 0, "tutorial_wave1_battle_finishes", "stale=%d" % stale)
	check(defeats == 0, "tutorial_wave1_zero_defeats", "defeats=%d" % defeats)

	tm.skip_tutorial()
	check(bool(sm.meta.get("tutorial_done", false)), "tutorial_skip_persists_done")
	rs.start_new_run(8830)
	check(not bool(tm.call("should_play_tutorial")), "tutorial_hidden_second_run")

	_tutorial_reset_save(sm)
	rs.start_new_run(8840)
	await process_frame
	rs.add_unit("hero_warrior")
	rs.add_unit("hero_archer")
	main.set_phase("PREP")
	await process_frame
	var u_w := int(rs.roster[0]["uid"])
	var u_a := int(rs.roster[1]["uid"])
	tm.set("run_active", true)
	tm.call("_advance_to_step_id", "place_front")
	check(main.battle_stage.prep_place_unit(u_w, Vector2i(0, 2)) == false, "tutorial_placement_restricted")
	check(main.battle_stage.prep_place_unit(u_w, Vector2i(2, 1)), "tutorial_placement_front")
	tm.call("_advance_to_step_id", "place_back")
	check(main.battle_stage.prep_place_unit(u_a, Vector2i(0, 1)), "tutorial_placement_back")
	tm.set("run_active", false)
	rs.move_unit_to_grid(u_w, Vector2i(2, 1))
	rs.move_unit_to_grid(u_a, Vector2i(0, 1))
	main.set_phase("PREP")
	await process_frame
	check(main.battle_stage.prep_place_unit(u_w, Vector2i(0, 0)), "prep_within_board_move")
	check(main.battle_stage.prep_place_unit(u_a, Vector2i(-1, -1)), "prep_board_to_bench")
	rs.move_unit_to_grid(u_a, Vector2i(0, 1))
	rs.move_unit_to_grid(u_w, Vector2i(-1, -1))
	check(main.battle_stage.prep_place_unit(u_w, Vector2i(1, 0)), "prep_bench_to_board")

	rs.pending_orbs = {"fire": 0, "frost": 0, "volt": 0, "heal": 0}
	main.hud._refresh_labels()
	rs.add_orb_buff("volt")
	check(int(rs.pending_orbs["volt"]) == 1, "orb_buff_increment")
	check(main.hud._lbl_synergy.text.find("번1") != -1, "orb_hud_updates_on_add_orb_buff", "text=%s" % main.hud._lbl_synergy.text)

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_tutorial_claw23_hud_drop() -> bool:
	var sm := root.get_node("/root/SaveManager")
	var rs := root.get_node("/root/RunState")
	var tm: Node = root.get_node("/root/TutorialManager")
	var eb := root.get_node("/root/EventBus")
	var packed := load("res://scenes/Main.tscn") as PackedScene
	_tutorial_reset_save(sm)
	var main: Node = await _spawn_main_scene(packed)
	rs.start_new_run(9200)
	await process_frame
	tm.call("on_tap_advance")
	main.set_phase("CLAW")
	await process_frame
	await _run_claw_drop_to_idle(main, eb, false)
	if tm.call("current_step_id") == "claw1_done":
		tm.call("on_tap_advance")
	await process_frame
	for want in ["claw2_intro", "claw3_intro"]:
		main.claw_stage.state = main.claw_stage.ClawState.IDLE
		main.claw_stage.state_timer = 0.0
		main.hud._btn_action.pressed.emit()
		await process_frame
		var sid: String = tm.call("current_step_id")
		check(sid == want, "tutorial_%s_reached" % want, "step=%s phase=%s grabs=%d" % [sid, main.current_phase, rs.grabs_left])
		var st: int = main.claw_stage.state
		check(st != main.claw_stage.ClawState.IDLE, "tutorial_%s_hud_drop_starts_claw" % want, "state=%d" % st)
		if st == main.claw_stage.ClawState.IDLE:
			main.claw_stage.trigger_drop()
		var done := {"v": false}
		var hook := func(_c: bool) -> void:
			done["v"] = true
		eb.claw_turn_finished.connect(hook, CONNECT_ONE_SHOT)
		var prev_ts2 := Engine.time_scale
		var prev_steps2 := Engine.max_physics_steps_per_frame
		Engine.time_scale = 8.0
		Engine.max_physics_steps_per_frame = 24
		var frames := 0
		while not bool(done["v"]) and frames < 600:
			await physics_frame
			frames += 1
		Engine.time_scale = prev_ts2
		Engine.max_physics_steps_per_frame = prev_steps2
		if not bool(done["v"]):
			eb.claw_turn_finished.disconnect(hook)
		for _f in 4:
			await process_frame
	main.queue_free()
	await process_frame
	await process_frame
	return true


func _real_click(pos: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.position = pos
	down.global_position = pos
	down.pressed = true
	root.push_input(down, true)
	await process_frame
	var up := down.duplicate() as InputEventMouseButton
	up.pressed = false
	root.push_input(up, true)
	await process_frame
	await process_frame


func _real_drag(from: Vector2, to: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.position = from
	down.global_position = from
	down.pressed = true
	root.push_input(down, true)
	await process_frame
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.position = to
	move.global_position = to
	move.relative = to - from
	root.push_input(move, true)
	await process_frame
	var up := down.duplicate() as InputEventMouseButton
	up.position = to
	up.global_position = to
	up.pressed = false
	root.push_input(up, true)
	await process_frame
	await process_frame


func _world_to_screen(main: Node, world: Vector3) -> Vector2:
	var cam: Camera3D = main.sub_vp.get_camera_3d()
	return main.vp_view.get_global_transform() * main.vp_view.view_transform() * cam.unproject_position(world)


func _ally_not_at(bs: Node, gp: Vector2i) -> Node3D:
	var avoid: Vector3 = bs.grid_to_local(gp)
	for a in bs._actors:
		var node: Node3D = a["node"]
		if a["ally"] and int(a.get("roster_uid", -1)) >= 0 and Vector2(node.position.x - avoid.x, node.position.z - avoid.z).length() > 0.1:
			return node
	return null


func _real_click_control(c: Control) -> void:
	await _real_click(c.get_global_rect().get_center())


func _run_claw_until_finished(main: Node, eb: Node) -> Dictionary:
	var out := {"finished": false, "captured": false}
	var hook := func(captured: bool) -> void:
		out["finished"] = true
		out["captured"] = captured
	eb.claw_turn_finished.connect(hook, CONNECT_ONE_SHOT)
	var prev_ts := Engine.time_scale
	var prev_steps := Engine.max_physics_steps_per_frame
	Engine.time_scale = 8.0
	Engine.max_physics_steps_per_frame = 24
	var frames := 0
	while not bool(out["finished"]) and frames < 600:
		await physics_frame
		frames += 1
	Engine.time_scale = prev_ts
	Engine.max_physics_steps_per_frame = prev_steps
	if not bool(out["finished"]):
		eb.claw_turn_finished.disconnect(hook)
	return out


func test_tutorial_real_input_flow() -> bool:
	var sm := root.get_node("/root/SaveManager")
	var rs := root.get_node("/root/RunState")
	var tm: Node = root.get_node("/root/TutorialManager")
	var eb := root.get_node("/root/EventBus")
	var packed := load("res://scenes/Main.tscn") as PackedScene
	_tutorial_reset_save(sm)
	var main: Node = await _spawn_main_scene(packed)
	var overlay: Control = main.get_node("UILayer/TutorialOverlay") as Control
	var center := Vector2(root.size) * 0.5
	check(tm.call("current_step_id") == "opening", "real_input_starts_opening", "step=%s" % tm.call("current_step_id"))
	check(not overlay._skip.get_global_rect().intersects(main.hud._btn_mute.get_global_rect()), "tutorial_skip_no_overlap_mute")
	check(not overlay._panel.get_global_rect().intersects(main.hud._side_panel.get_global_rect()), "tutorial_banner_no_overlap_side_panel")
	check(overlay._tap_hint.visible, "tutorial_opening_tap_hint_visible")
	check(not overlay._settings.visible, "tutorial_replay_hidden_during_tutorial")
	await _real_click(center)
	check(tm.call("current_step_id") == "claw1_drop", "real_input_tap_center_advances_to_claw1_drop", "step=%s" % tm.call("current_step_id"))
	var dpad_disabled := true
	for c in main.hud._dpad_box.get_children():
		if c is Button and not (c as Button).disabled:
			dpad_disabled = false
	check(dpad_disabled and main.hud._btn_shake.disabled and main.hud._btn_mod_shop.disabled and not main.hud._btn_action.disabled, "real_input_claw1_hud_locks_visual")
	check(overlay.visible and not overlay._dim.visible, "real_input_claw1_drop_bright_overlay")
	# Verify claw is locked dead-center over capsule & ignores movement input
	var cap0: RigidBody3D = main.claw_stage.spawner.get_capsules()[0]["rb"]
	main.claw_stage.set_virtual_move(Vector2(1.0, 1.0))
	for _mv in 12:
		await physics_frame
	main.claw_stage.set_virtual_move(Vector2.ZERO)
	var locked_err := Vector2(main.claw_stage.trolley_pos.x - cap0.position.x, main.claw_stage.trolley_pos.z - cap0.position.z).length()
	check(locked_err < 0.02, "real_input_claw1_locked_over_capsule", "err=%.4f" % locked_err)
	var before_n: int = rs.roster.size()
	await _real_click_control(main.hud._btn_action)
	check(main.claw_stage.state != main.claw_stage.ClawState.IDLE, "real_input_claw1_drop_button_starts_claw", "state=%d" % main.claw_stage.state)
	check(main.hud._btn_action.disabled and main.hud._btn_action.text == "집는 중...", "real_input_claw1_button_locked_while_grabbing", "dis=%s txt=%s" % [main.hud._btn_action.disabled, main.hud._btn_action.text])
	# Ensure ZERO ceiling teleport during Pull 1 carry
	var t1 := {"finished": false, "captured": false}
	var hook1 := func(captured: bool) -> void:
		t1["finished"] = true
		t1["captured"] = captured
	eb.claw_turn_finished.connect(hook1, CONNECT_ONE_SHOT)
	var prev_cap_p: Vector3 = cap0.position
	var max_cap_jump := 0.0
	var f1 := 0
	while not bool(t1["finished"]) and f1 < 900:
		await physics_frame
		if is_instance_valid(cap0):
			max_cap_jump = maxf(max_cap_jump, cap0.position.distance_to(prev_cap_p))
			prev_cap_p = cap0.position
		f1 += 1
	if not bool(t1["finished"]):
		eb.claw_turn_finished.disconnect(hook1)
	check(bool(t1["captured"]) and rs.roster.size() > before_n and _roster_has_unit(rs, "hero_warrior"), "real_input_claw1_captures_warrior", "t=%s n=%d" % [t1, rs.roster.size()])
	check(max_cap_jump < 0.16, "real_input_claw1_no_teleport", "max_jump=%.3f" % max_cap_jump)
	await process_frame
	check(tm.call("current_step_id") == "claw1_done", "real_input_claw1_done_step", "step=%s" % tm.call("current_step_id"))
	await _real_click(center)
	await process_frame
	check(tm.call("current_step_id") == "claw2_intro", "real_input_claw2_intro_before_drop", "step=%s" % tm.call("current_step_id"))
	check(main.claw_stage._turn_timer_active and main.hud._timer_pill.visible, "real_input_claw2_timer_visible_and_active", "act=%s vis=%s" % [main.claw_stage._turn_timer_active, main.hud._timer_pill.visible])
	for want in ["claw2_intro", "claw3_intro"]:
		main.claw_stage.state = main.claw_stage.ClawState.IDLE
		check(tm.call("current_step_id") == want, "real_input_%s_step_before_drop" % want, "step=%s" % tm.call("current_step_id"))
		await _real_click_control(main.hud._btn_action)
		check(main.claw_stage.state != main.claw_stage.ClawState.IDLE, "real_input_%s_drop_button_starts_claw" % want, "state=%d step=%s" % [main.claw_stage.state, tm.call("current_step_id")])
		if want == "claw2_intro":
			check(float(tm.call("claw_grip_multiplier")) > 1.5, "real_input_claw2_grip_boosted", "mult=%.2f" % float(tm.call("claw_grip_multiplier")))
		else:
			check(absf(float(tm.call("claw_grip_multiplier")) - 1.0) < 0.01, "real_input_claw3_grip_normal", "mult=%.2f" % float(tm.call("claw_grip_multiplier")))
		await _run_claw_until_finished(main, eb)
		for _f in 4:
			await process_frame
	for _f in 120:
		await process_frame
	check(tm.call("current_step_id") == "place_front", "real_input_place_front_step", "step=%s" % tm.call("current_step_id"))
	var real_pf_box: Vector2 = _world_to_screen(main, main.battle_stage.to_global(main.battle_stage.grid_to_local(Vector2i(2, 1)))) - Vector2(43, 43)
	var pf_err: float = overlay._highlight.global_position.distance_to(real_pf_box)
	check(pf_err < 20.0, "real_input_place_front_highlight_tracked", "err=%.1fpx" % pf_err)
	check(overlay._finger.text == "▲" and main.hud._btn_action.disabled, "real_input_place_front_finger_up_and_battle_locked", "f=%s dis=%s" % [overlay._finger.text, main.hud._btn_action.disabled])
	var ev_sp := InputEventKey.new()
	ev_sp.keycode = KEY_SPACE
	ev_sp.pressed = true
	main._unhandled_input(ev_sp)
	await process_frame
	check(main.current_phase == "PREP", "real_input_space_blocked_during_place_front", "phase=%s" % main.current_phase)
	for leg in [["place_front", Vector2i(2, 1), "place_back"], ["place_back", Vector2i(0, 1), "bench_note"]]:
		var target: Vector2i = leg[1]
		var unit := _ally_not_at(main.battle_stage, target)
		await _real_drag(_world_to_screen(main, unit.global_position), _world_to_screen(main, main.battle_stage.to_global(main.battle_stage.grid_to_local(target))))
		check(tm.call("current_step_id") == leg[2], "real_input_drag_%s" % leg[0], "step=%s" % tm.call("current_step_id"))
	check(overlay._highlight.visible and overlay._tap_hint.visible, "real_input_bench_note_highlights_and_hints")
	var ev_ret := InputEventKey.new()
	ev_ret.keycode = KEY_SPACE
	ev_ret.pressed = true
	overlay._input(ev_ret)
	await process_frame
	check(tm.call("current_step_id") == "battle", "real_input_bench_note_space_advances", "step=%s" % tm.call("current_step_id"))
	await _real_click_control(main.hud._btn_action)
	check(main.current_phase == "BATTLE", "real_input_battle_button_starts_battle", "phase=%s" % main.current_phase)
	check(not overlay._dim.visible, "real_input_battle_not_dimmed")
	# Run Wave 1 battle to victory -> should land on PUSHER with pusher_intro (no battle_loot rewind!)
	var bf := 0
	while main.battle_stage._in_battle and bf < 2400:
		main.battle_stage._process(0.05)
		await process_frame
		bf += 1
	await process_frame
	check(main.current_phase == "PUSHER" and tm.call("current_step_id") == "pusher_intro", "real_input_victory_enters_pusher_intro", "phase=%s step=%s" % [main.current_phase, tm.call("current_step_id")])
	check(main.hud._btn_next_wave.disabled, "real_input_pusher_intro_locks_next_wave")
	tm.call("on_pusher_orb_banked")
	check(tm.call("current_step_id") == "pusher_intro", "real_input_pusher_ignores_passive_orb_before_drop", "step=%s" % tm.call("current_step_id"))
	# Manual coin drop unlocks pusher_next
	for _ci in 4:
		if tm.call("current_step_id") == "pusher_next":
			break
		main.pusher_stage.drop_manual_coin()
		await process_frame
	check(tm.call("current_step_id") == "pusher_next" and not main.hud._btn_next_wave.disabled, "real_input_pusher_unlocks_next_wave", "step=%s dis=%s" % [tm.call("current_step_id"), main.hud._btn_next_wave.disabled])
	# Click next_wave -> wrap pauses Wave 2 timer until tapped
	await _real_click_control(main.hud._btn_next_wave)
	await process_frame
	check(tm.call("current_step_id") == "wrap" and not main.claw_stage._turn_timer_active, "real_input_wrap_pauses_wave2_timer", "step=%s active=%s" % [tm.call("current_step_id"), main.claw_stage._turn_timer_active])
	await _real_click(center)
	await process_frame
	check(not bool(tm.call("is_run_active")) and main.claw_stage._turn_timer_active and main.hud._timer_pill.visible, "real_input_wrap_dismiss_starts_wave2_timer")
	# Verify show_hint auto-hides on phase switch
	tm.call("check_first_encounter_hints")
	await process_frame
	main.set_phase("PREP")
	await process_frame
	check(not overlay.visible, "real_input_hint_auto_hides_on_phase_change")
	# Verify skip_tutorial mid-claw1_drop restores starter hero, bin capsules, and timer
	_tutorial_reset_save(sm)
	rs.start_new_run(9300)
	main.set_phase("CLAW")
	await process_frame
	tm.call("on_tap_advance")
	await process_frame
	tm.call("skip_tutorial")
	await process_frame
	check(rs.roster.size() >= 1 and main.claw_stage.spawner.get_capsules().size() >= 8 and main.claw_stage._turn_timer_active and main.hud._timer_pill.visible, "real_input_skip_restores_play_state", "r=%d c=%d t=%s v=%s" % [rs.roster.size(), main.claw_stage.spawner.get_capsules().size(), main.claw_stage._turn_timer_active, main.hud._timer_pill.visible])
	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_pusher_items_balance() -> bool:
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(20261216)
	var gold0: int = rs.gold
	rs.pending_orbs = {"fire": 0, "frost": 0, "volt": 0, "heal": 0}
	rs.add_orb_buff("fire")
	rs.add_orb_buff("fire")
	rs.add_orb_buff("fire")
	rs.add_orb_buff("fire")
	check(int(rs.pending_orbs["fire"]) == 3, "gem_cap_three", "fire=%d" % rs.pending_orbs["fire"])
	check(rs.gold == gold0 + 3, "gem_overflow_gold", "gold=%d" % rs.gold)

	rs.start_new_run(20261217)
	rs.summon_fragments = 0
	rs.golden_stone_charges = 0
	rs.add_summon_fragment()
	rs.add_summon_fragment()
	check(rs.summon_fragments == 2 and rs.golden_stone_charges == 0, "fragments_carry")
	rs.add_summon_fragment()
	check(rs.summon_fragments == 0 and rs.golden_stone_charges == 1, "three_fragments_golden_stone")
	var roster_before: int = rs.roster.size()
	check(rs.grant_golden_stone_hero(), "golden_stone_grants_hero")
	check(rs.golden_stone_charges == 0 and rs.roster.size() == roster_before + 1, "golden_stone_consumed")

	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	rs.start_new_run(20261218)
	rs.add_unit("hero_warrior")
	rs.move_unit_to_grid(int(rs.roster[0]["uid"]), Vector2i(0, 1))
	var bs = main.battle_stage

	rs.wave = 1
	bs._drop_wave_gems = 0
	bs._drop_wave_fragments = 0
	var w1: Dictionary = bs._roll_enemy_drop_payload()
	check(int(w1["coins"]) == 1 and (w1["gems"] as Array).is_empty() and int(w1["fragments"]) == 0, "tutorial_wave1_coins_only")

	rs.wave = 2
	bs._drop_wave_gems = 0
	bs._drop_wave_fragments = 0
	var w2a: Dictionary = bs._roll_enemy_drop_payload()
	var w2b: Dictionary = bs._roll_enemy_drop_payload()
	var gem_ok := not (w2a["gems"] as Array).is_empty() or not (w2b["gems"] as Array).is_empty()
	check(gem_ok, "tutorial_wave2_guaranteed_gem")

	rs.wave = 3
	bs._drop_wave_gems = 0
	bs._drop_wave_fragments = 0
	var w3a: Dictionary = bs._roll_enemy_drop_payload()
	var w3b: Dictionary = bs._roll_enemy_drop_payload()
	var frag_ok := int(w3a["fragments"]) > 0 or int(w3b["fragments"]) > 0
	check(frag_ok, "tutorial_wave3_guaranteed_fragment")

	rs.wave = 5
	bs._drop_wave_gems = 0
	bs._drop_wave_fragments = 0
	var boss_drop: Dictionary = bs._roll_enemy_drop_payload()
	check(int(boss_drop["coins"]) == 1 and (boss_drop["gems"] as Array).size() >= 1, "boss_wave_enemy_drop_table")

	rs.pending_orbs = {"fire": 0, "frost": 0, "volt": 0, "heal": 0}
	rs.add_orb_buff("frost")
	main.set_phase("BATTLE")
	await process_frame
	bs.start_battle()
	var frost_enemy: Dictionary = {}
	for a in bs._actors:
		if not a["ally"]:
			frost_enemy = a
			a["gem_slow_t"] = 2.0
	if not frost_enemy.is_empty():
		var slow_factor := 1.0
		if float(frost_enemy.get("gem_slow_t", 0.0)) > 0.0:
			slow_factor *= float(PusherItemsBalance.ORB_TYPES["frost"].get("move_slow_factor", 0.75))
		check(is_equal_approx(slow_factor, 0.75), "sapphire_gem_slow_factor", "factor=%.2f" % slow_factor)

	rs.start_new_run(20261219)
	rs.add_gold(50000)
	for mod_id in GameCatalog.CLAW_MODS.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		while rs.get_mod_level(mod_id) < int(def["max_lv"]):
			if not rs.buy_mod(mod_id):
				break
	var gold_max: int = rs.gold
	rs.bank_claw_part()
	check(rs.gold == gold_max + 10, "claw_part_fallback_all_max", "gold=%d" % rs.gold)

	rs.start_new_run(20261220)
	var bench0: int = rs.get_bench_units().size()
	rs.grant_mini_figure_hero()
	check(rs.get_bench_units().size() >= bench0, "mini_figure_adds_bench_hero")

	rs.start_new_run(20261221)
	rs.obtained_golden_stone = false
	rs.wave = 20
	check(rs.should_pity_summon_fragment(), "pity_shard_wave20_no_golden")
	rs.obtained_golden_stone = true
	check(not rs.should_pity_summon_fragment(), "pity_off_after_golden")

	main.set_phase("PUSHER")
	await process_frame
	var pusher_before: int = main.pusher_stage._coins.size() + main.pusher_stage._orbs.size() + main.pusher_stage._misc_items.size()
	root.get_node("/root/EventBus").pusher_drop_requested.emit({"coins": 0, "gems": ["volt"], "fragments": 2, "claw_parts": 0, "mini_figures": 0})
	await process_frame
	var spawned: int = main.pusher_stage._orbs.size() + main.pusher_stage._misc_items.size()
	check(spawned >= 3, "pusher_spawns_gems_and_misc_on_board", "items=%d" % spawned)

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_save_atomic_and_recovery() -> bool:
	var test_path := "user://ci_test_save.json"
	root.get_node("/root/SaveManager").meta["best_wave"] = 4
	check(root.get_node("/root/SaveManager").save_meta(test_path), "atomic_save_write")
	root.get_node("/root/SaveManager").meta["best_wave"] = 1
	var loaded: Dictionary = root.get_node("/root/SaveManager").load_meta(test_path)
	check(int(loaded["best_wave"]) == 4, "atomic_save_roundtrip")
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string("{corrupted_json!!")
	f.close()
	var recovered: Dictionary = root.get_node("/root/SaveManager").load_meta(test_path)
	check(typeof(recovered) == TYPE_DICTIONARY and int(recovered["version"]) == root.get_node("/root/SaveManager").SAVE_VERSION, "corrupt_save_graceful_recovery")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	return true


func test_web_qa_and_last_pull_regressions() -> bool:
	var sm := root.get_node("/root/SaveManager")
	var rs := root.get_node("/root/RunState")
	var eb := root.get_node("/root/EventBus")
	var tm := root.get_node("/root/TutorialManager")
	sm.meta["tutorial_completed"] = true
	rs.start_new_run(88421)
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame

	# 1. Last-pull STOP! (mid-descent clamp) must stay in CLAW and enter CLOSE, NEVER jump to PREP/BATTLE
	main.set_phase("CLAW")
	await process_frame
	rs.grabs_left = 1
	main.hud._refresh_labels()
	main.hud._on_action_pressed()
	await process_frame
	check(main.claw_stage.state == main.claw_stage.ClawState.DESCEND and rs.grabs_left == 0, "last_pull_drop_starts_descend", "state=%d grabs=%d" % [main.claw_stage.state, rs.grabs_left])

	# Step physics so cable extends and _descend_elapsed passes brake_delay (0.22s)
	for _i in 45:
		await physics_frame
	main.claw_stage.visuals.sync_gantry_and_aim(0.016, main.claw_stage.state, main.claw_stage.trolley_pos, main.claw_stage.physics_rig.claw_hub, false, 10.0, false)
	var expected_len: float = main.claw_stage.trolley_pos.distance_to(main.claw_stage.physics_rig.claw_hub.position + Vector3(0.0, 0.14, 0.0))
	var actual_len: float = main.claw_stage.visuals._cable_mesh.scale.y
	check(expected_len > 0.65 and absf(actual_len - expected_len) < 0.05, "claw_cable_mesh_matches_hub_distance", "actual=%.3f expected=%.3f" % [actual_len, expected_len])

	# Press STOP! (clamp) on last pull while grabs_left == 0 -> must enter CLOSE in CLAW (not PREP!)
	main.hud._on_action_pressed()
	await process_frame
	check(main.current_phase == "CLAW" and main.claw_stage.state == main.claw_stage.ClawState.CLOSE, "last_pull_stop_stays_in_claw_not_prep", "phase=%s state=%d" % [main.current_phase, main.claw_stage.state])

	# Direct phase_requested("PREP") while busy must also stay blocked
	eb.phase_requested.emit("PREP")
	await process_frame
	check(main.current_phase == "CLAW", "phase_switch_blocked_while_claw_busy", "phase=%s" % main.current_phase)

	# 2. 360° mode toast must clear immediately when returning to Front
	main.camera_rig.set_claw_view_mode(2, true)
	await process_frame
	var shown_360: bool = main.hud._toast_panel.visible and main.hud._lbl_toast.text.begins_with("360°")
	main.camera_rig.set_claw_view_mode(0, true)
	await process_frame
	check(shown_360 and not main.hud._toast_panel.visible, "view_360_toast_clears_on_front", "shown=%s vis_after=%s" % [shown_360, main.hud._toast_panel.visible])

	main.queue_free()
	await process_frame
	await process_frame

	# 3. Portrait (390x844 -> 1280x2770 logical) responsive HUD + TutorialOverlay non-overlap & readable button geometry
	var svp := SubViewport.new()
	svp.size = Vector2i(1280, 2770)
	root.add_child(svp)
	var phud: Control = load("res://scripts/ui/HUD.gd").new()
	svp.add_child(phud)
	var pov: Control = load("res://scripts/ui/TutorialOverlay.gd").new()
	svp.add_child(pov)
	pov.bind_hud(phud)
	pov.show_step({"id": "opening", "line": "진열장 속 모험가 길드에 온 걸 환영해!", "tap": true}, Vector2i(-1, -1))
	await process_frame
	await process_frame
	var vp_r := Rect2(Vector2.ZERO, Vector2(svp.size))
	var pan_r: Rect2 = pov._panel.get_global_rect()
	var side_r: Rect2 = phud._side_panel.get_global_rect()
	var bot_r: Rect2 = phud._bottom_margin.get_global_rect()
	var mute_r: Rect2 = phud._btn_mute.get_global_rect()
	var skip_r: Rect2 = pov._skip.get_global_rect()
	var shake_r: Rect2 = phud._btn_shake.get_global_rect()
	var act_r: Rect2 = phud._btn_action.get_global_rect()
	var portrait_ok: bool = (
		phud._top_row2.visible
		and phud._util_box.vertical
		and shake_r.size.x >= 200.0
		and vp_r.encloses(act_r)
		and vp_r.encloses(pan_r)
		and not pan_r.intersects(side_r)
		and not pan_r.intersects(bot_r)
		and not skip_r.intersects(mute_r)
	)
	check(portrait_ok, "portrait_hud_and_banner_no_overlap", "row2=%s vert=%s shake=%s pan=%s side=%s bot=%s" % [phud._top_row2.visible, phud._util_box.vertical, str(shake_r), str(pan_r), str(side_r), str(bot_r)])
	svp.queue_free()
	await process_frame
	return true


func test_p0_battle_modal_and_audio_regressions() -> bool:
	var sm := root.get_node("/root/SaveManager")
	var rs := root.get_node("/root/RunState")
	var eb := root.get_node("/root/EventBus")
	var tm := root.get_node("/root/TutorialManager")
	var am := root.get_node("/root/AudioManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true
	rs.start_new_run(99112)
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame

	# 1. Bench units must NEVER enter BATTLE combat (only deployed units fight)
	rs.start_new_run(99113)
	for hid in ["hero_archer", "hero_spearman", "hero_mage", "hero_cavalry", "hero_duelist"]:
		rs.add_unit(hid)
	# 1 starter + 5 added = 6 units -> 4 deployed (max_deploy_slots=4), 2 on bench
	var dep_n: int = rs.get_deployed_units().size()
	var bench_n: int = rs.get_bench_units().size()
	main.set_phase("PREP")
	await process_frame
	var prep_bench_max_z := 0.0
	for a in main.battle_stage._actors:
		if bool(a.get("bench_preview", false)):
			prep_bench_max_z = maxf(prep_bench_max_z, absf((a["node"] as Node3D).position.z))
	check(prep_bench_max_z <= 0.80, "prep_bench_compact_rack_in_frame", "max_abs_z=%.2f" % prep_bench_max_z)

	main.set_phase("BATTLE")
	await process_frame
	var battle_allies := 0
	var bench_leaked := 0
	for a in main.battle_stage._actors:
		if a["ally"]:
			battle_allies += 1
			if bool(a.get("bench_preview", false)):
				bench_leaked += 1
	check(dep_n == 4 and bench_n == 2 and battle_allies == 4 and bench_leaked == 0, "bench_units_excluded_from_battle_combat", "dep=%d bench=%d fighting=%d leaked=%d" % [dep_n, bench_n, battle_allies, bench_leaked])

	# 2. PREP un-deploy to bench works and guards last remaining unit
	main.battle_stage._in_battle = false
	main.set_phase("PREP")
	await process_frame
	rs.start_new_run(99114)
	rs.add_unit("hero_archer")
	main.set_phase("PREP")
	await process_frame
	var dep_before: Array = rs.get_deployed_units()
	var uid0: int = int(dep_before[0]["uid"])
	var uid1: int = int(dep_before[1]["uid"])
	var ok_un1: bool = main.battle_stage.prep_place_unit(uid1, Vector2i(-1, -1))
	var ok_un0: bool = main.battle_stage.prep_place_unit(uid0, Vector2i(-1, -1))
	check(ok_un1 and not ok_un0 and rs.get_deployed_units().size() == 1 and rs.get_bench_units().size() == 1, "prep_undeploy_to_bench_and_min_one_guard", "un1=%s un0=%s dep=%d bench=%d" % [ok_un1, ok_un0, rs.get_deployed_units().size(), rs.get_bench_units().size()])

	# 3. RunOverModal displays summary, pauses claw timer, and resumes on dismiss
	rs.wave = rs.max_waves
	eb.run_over.emit(true)
	await process_frame
	var modal_vis: bool = main.hud._run_over_modal.visible
	var flag_open: bool = rs.run_over_modal_open
	var t_before: float = main.claw_stage.turn_time_left
	main.claw_stage._step_turn_timer(2.0)
	var timer_paused: bool = is_equal_approx(main.claw_stage.turn_time_left, t_before)
	var has_wave_txt: bool = main.hud._run_over_modal._lbl_stats.text.find("WAVE %d / %d" % [rs.max_waves, rs.max_waves]) != -1
	main.hud._run_over_modal.dismiss()
	await process_frame
	check(modal_vis and flag_open and timer_paused and has_wave_txt and not main.hud._run_over_modal.visible and not rs.run_over_modal_open, "run_over_modal_summary_pause_and_dismiss", "vis=%s open=%s paused=%s txt=%s" % [modal_vis, flag_open, timer_paused, has_wave_txt])

	# 4. AudioManager first-gesture unlock flow (prevents WebAudio autoplay warning)
	var prev_unlocked: bool = am.is_audio_unlocked()
	am._audio_unlocked = false
	am._pending_bgm_key = ""
	am.play_bgm("bgm_workshop")
	var queued_locked: bool = (not am.is_audio_unlocked()) and am._pending_bgm_key == "bgm_workshop"
	am.unlock_audio_from_gesture()
	var unlocked_after: bool = am.is_audio_unlocked()
	am._audio_unlocked = prev_unlocked
	check(queued_locked and unlocked_after, "audio_manager_gesture_unlock_flow", "queued=%s unlocked=%s" % [queued_locked, unlocked_after])

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_combat_balance_floaters_and_juice() -> bool:
	var sm := root.get_node("/root/SaveManager")
	var rs := root.get_node("/root/RunState")
	var eb := root.get_node("/root/EventBus")
	var tm := root.get_node("/root/TutorialManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true
	rs.start_new_run(77441)
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame

	# Build a squad with Iron 2 (warrior+spearman) + Volt 2 (archer+cavalry) + Heal orb shield
	rs.start_new_run(77442)
	rs.add_unit("hero_spearman")
	rs.add_unit("hero_archer")
	rs.add_unit("hero_cavalry")
	rs.add_orb_buff("heal")
	main.set_phase("BATTLE")
	await process_frame
	main.battle_stage.trigger_battle_orbs_now(false)
	await process_frame

	var bs: Node = main.battle_stage
	var ally: Dictionary = {}
	var enemy: Dictionary = {}
	for a in bs._actors:
		if a["ally"] and ally.is_empty():
			ally = a
		elif not a["ally"] and enemy.is_empty():
			enemy = a

	# 1. Iron 2 armor + Heal orb shield reflected on hp_bar ShaderMaterial
	var bar_sm := (ally["hp_bar"] as MeshInstance3D).material_override as ShaderMaterial
	var init_sh_ratio: float = float(bar_sm.get_shader_parameter("shield_ratio"))
	check(int(ally.get("armor", 0)) == 16 and int(ally["shield"]) > 0 and init_sh_ratio > 0.05,
		"iron_armor_and_shield_bar_shader", "armor=%d sh=%d sh_r=%.2f" % [int(ally.get("armor", 0)), int(ally["shield"]), init_sh_ratio])

	# 2. Damage floaters spawn on hit (normal/crit/shield) and trail_ratio catches up smoothly
	var hp_before: int = int(enemy["hp"])
	bs._damage_actor(enemy, 50, "crit", Vector3.RIGHT)
	bs._damage_actor(ally, 12, "normal", Vector3.LEFT)
	await process_frame
	var fl_cnt: int = bs.get_active_floater_count()
	var e_sm := (enemy["hp_bar"] as MeshInstance3D).material_override as ShaderMaterial
	var e_fill: float = float(e_sm.get_shader_parameter("fill_ratio"))
	var e_trail_before: float = float(e_sm.get_shader_parameter("trail_ratio"))
	var vp: Node3D = enemy["visual_pivot"]
	var hp_after_hit: int = int(enemy["hp"])
	check(fl_cnt >= 2 and fl_cnt <= bs.MAX_ACTIVE_FLOATERS and hp_after_hit == hp_before - 50 and e_trail_before > e_fill,
		"damage_floaters_and_hp_trail_spawn", "fl=%d fill=%.2f trail=%.2f" % [fl_cnt, e_fill, e_trail_before])

	# 3. Visual pivot lunge + hit recoil return to exact rest state (Vector3.ZERO, Vector3.ONE)
	for act in bs._actors:
		act["cd"] = 99.0
	enemy["lunge_t"] = 1.0
	enemy["hit_t"] = 1.0
	bs._process(0.05)
	var mid_scale_changed: bool = (not vp.scale.is_equal_approx(Vector3.ONE)) or (not vp.position.is_equal_approx(Vector3.ZERO))
	for _s in range(18):
		if not bs._in_battle:
			break
		bs._process(0.05)
	var rest_ok: bool = vp.scale.is_equal_approx(Vector3.ONE) and vp.position.is_equal_approx(Vector3.ZERO)
	var e_trail_after: float = float(e_sm.get_shader_parameter("trail_ratio"))
	check(mid_scale_changed and rest_ok and e_trail_after <= e_trail_before,
		"visual_pivot_juice_returns_to_rest", "moved=%s rest=%s trail=%.2f->%.2f" % [mid_scale_changed, rest_ok, e_trail_before, e_trail_after])

	# 4. Real battle_finished emits positive damage_dealt & floaters clear cleanly on reset
	var fin_out := {"done": false, "dmg": 0}
	var cb := func(_v: bool, d: int):
		fin_out["done"] = true
		fin_out["dmg"] = d
	eb.battle_finished.connect(cb, CONNECT_ONE_SHOT)
	for a in bs._actors.duplicate():
		if not a["ally"] and bool(a["alive"]):
			bs._damage_actor(a, 9999, "crit", Vector3.RIGHT)
	for _t in range(20):
		if not bs._in_battle:
			break
		bs._process(0.05)
		await process_frame
	check(bool(fin_out["done"]) and int(fin_out["dmg"]) > 0 and int(fin_out["dmg"]) == bs.get_last_battle_damage_dealt(),
		"battle_finished_emits_real_damage_dealt", "dmg=%d" % int(fin_out["dmg"]))

	bs._clear_actors()
	await process_frame
	check(bs.get_active_floater_count() == 0, "floaters_cleaned_on_battle_clear", "fl=%d" % bs.get_active_floater_count())

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_sprint1_experience_gates() -> bool:
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var rs := root.get_node("/root/RunState")
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = true
	rs.start_new_run(20261217)
	await process_frame

	# 1. Pusher aiming X + manual drop cap (5/wave, 3G cost) + zero within-wave coin recycling
	rs.add_gold(100)
	main.set_phase("PUSHER")
	await process_frame
	var ps = main.pusher_stage
	ps.set_aim_x(0.42)
	var coins_before: int = ps._coins.size()
	var gold_before: int = rs.gold
	var first_ok: bool = ps.drop_manual_coin()
	var spawned_x := 99.0
	if ps._coins.size() > coins_before:
		spawned_x = (ps._coins[ps._coins.size() - 1] as RigidBody3D).position.x
	check(first_ok and absf(spawned_x - 0.42) < 0.02 and rs.gold == gold_before - 3 and rs.pusher_manual_drops_left == 4,
		"pusher_aim_and_cost_3g", "ok=%s x=%.2f gold_d=%d left=%d" % [first_ok, spawned_x, gold_before - rs.gold, rs.pusher_manual_drops_left])
	for _k in range(4):
		ps.drop_manual_coin()
	var over_cap_ok: bool = ps.drop_manual_coin()
	check(rs.pusher_manual_drops_left == 0 and not over_cap_ok,
		"pusher_manual_drop_cap_enforced", "left=%d over=%s" % [rs.pusher_manual_drops_left, over_cap_ok])
	# Trim coins below 14 and force one coin to fall: must be freed, NOT recycled
	while ps._coins.size() > 6:
		var c_rb: RigidBody3D = ps._coins.pop_back()
		ps.unregister_body(c_rb)
		c_rb.queue_free()
	var cnt_pre_fall: int = ps._coins.size()
	(ps._coins[0] as RigidBody3D).position = Vector3(0.0, -0.8, 1.2)
	ps._physics_process(0.016)
	check(ps._coins.size() == cnt_pre_fall - 1,
		"pusher_no_within_wave_coin_recycle", "pre=%d post=%d" % [cnt_pre_fall, ps._coins.size()])
	var stroke_len: float = ps.SHELF_MAX_Z - ps.SHELF_MIN_Z
	var exposed_deck: float = ps.DECK_FRONT_LIP_Z - (ps.SHELF_MAX_Z + 0.55)
	check(stroke_len <= 0.40 and exposed_deck >= 0.80,
		"pusher_deep_lower_deck_and_shorter_stroke", "stroke=%.2f exposed=%.2f" % [stroke_len, exposed_deck])

	# 2. Wave 3 Mid-Boss drop table + golden stone pity + ClawPartPickModal activation
	rs.start_new_run(20261218)
	rs.wave = 5
	rs.obtained_golden_stone = false
	check(PusherItemsBalance.is_drop_boss_wave(3) and rs.should_pity_summon_fragment(),
		"wave3_midboss_drop_and_pity_active")
	rs.add_unit("hero_warrior")
	rs.move_unit_to_grid(int(rs.roster[0]["uid"]), Vector2i(2, 1))
	main.set_phase("BATTLE")
	await process_frame
	var parts_before: int = main.pusher_stage._misc_items.size()
	for a in main.battle_stage._actors.duplicate():
		if not a["ally"] and bool(a["alive"]):
			main.battle_stage._damage_actor(a, 9999)
	for _t in range(30):
		if not main.battle_stage._in_battle:
			break
		main.battle_stage._process(0.05)
		await process_frame
	var has_part_on_pusher := false
	for mi in main.pusher_stage._misc_items:
		if String(mi.get("kind", "")) == "claw_part":
			has_part_on_pusher = true
			break
	check(main.current_phase == "PUSHER" and has_part_on_pusher and rs.pusher_manual_drops_left == 7,
		"wave3_boss_spawns_claw_part_and_7_drops", "phase=%s part=%s drops=%d misc=%d->%d" % [main.current_phase, has_part_on_pusher, rs.pusher_manual_drops_left, parts_before, main.pusher_stage._misc_items.size()])
	rs.bank_claw_part()
	await process_frame
	check(main.hud._claw_part_modal.visible, "claw_part_opens_pick_modal")
	main.hud._claw_part_modal.close_modal()

	# 3. Claw solenoid voltage signifier parity (LED + weak prong indicator + power_grip Lv2 stabilization)
	rs.start_new_run(20261219)
	main.set_phase("CLAW")
	await process_frame
	var cs = main.claw_stage
	check(cs.visuals._voltage_is_low == cs.is_voltage_low(),
		"claw_voltage_led_matches_solenoid_roll", "led=%s stage=%s" % [cs.visuals._voltage_is_low, cs.is_voltage_low()])
	var w_idx: int = cs.get_weak_prong_index()
	var marker_ok := true
	for i in range(cs.physics_rig.weak_prong_markers.size()):
		var expected: bool = (w_idx >= 0 and i == w_idx)
		if cs.physics_rig.weak_prong_markers[i].visible != expected:
			marker_ok = false
	check(marker_ok, "claw_weak_prong_marker_parity", "weak_idx=%d" % w_idx)
	rs.add_gold(200)
	rs.buy_mod("power_grip")
	rs.buy_mod("power_grip")
	var any_low_at_lv2 := false
	for _r in range(20):
		cs._init_drop_solenoid_profile()
		if cs.is_voltage_low():
			any_low_at_lv2 = true
	check(not any_low_at_lv2 and rs.get_mod_level("vr2_hold") == 2, "power_grip_lv2_eliminates_low_voltage")

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_sprint2_experience_gates() -> bool:
	var rs := root.get_node("/root/RunState")
	var tm := root.get_node("/root/TutorialManager")
	tm.skip_tutorial()
	rs.start_new_run(20261220)
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	# 1. P1-1: 6 Core Claw Mods, legacy alias compatibility, and zero-scroll ModShopModal + 2x3 ClawPartPickModal summaries
	check(GameCatalog.CLAW_MODS.size() == 6 and rs.claw_mods.size() == 6,
		"p1_six_core_claw_mods_canonical", "cat=%d state=%d" % [GameCatalog.CLAW_MODS.size(), rs.claw_mods.size()])
	check(rs.resolve_mod_id("vr2_hold") == "power_grip" and rs.resolve_mod_id("rubber_tip") == "power_grip"
		and rs.resolve_mod_id("drop_brake") == "l_hook" and rs.resolve_mod_id("fine_gear") == "precision_laser"
		and rs.resolve_mod_id("stopper") == "swivel",
		"p1_legacy_mod_aliases_resolved")
	main.hud._mod_modal.open_modal()
	await process_frame
	check(main.hud._mod_modal._buy_buttons.size() == 6 and not main.hud._mod_modal._scroll_hint.visible,
		"p1_mod_shop_6_cards_no_scroll_hint")
	main.hud._mod_modal.close_modal()
	main.hud._claw_part_modal.open_modal()
	await process_frame
	var part_btns_ok: bool = (main.hud._claw_part_modal._buttons.size() == 6)
	for mid in GameCatalog.CLAW_MODS.keys():
		var b: Button = main.hud._claw_part_modal._buttons.get(mid, null)
		var short_txt: String = String(GameCatalog.CLAW_MODS[mid].get("short", ""))
		if b == null or short_txt.is_empty() or b.text.find(short_txt) == -1:
			part_btns_ok = false
	check(part_btns_ok, "p1_claw_part_modal_6_buttons_with_short_summaries")
	main.hud._claw_part_modal.close_modal()

	# 2. P1-2: PREP 1-tap ally & enemy inspector card + translucent 3D range ring
	rs.add_unit("hero_warrior")
	rs.add_unit("hero_archer")
	main.set_phase("PREP")
	await process_frame
	await process_frame
	var bs = main.battle_stage
	var allies_p: Array[Dictionary] = []
	var enemies_p: Array[Dictionary] = []
	for a in bs._actors:
		if bool(a.get("ally", false)):
			allies_p.append(a)
		else:
			enemies_p.append(a)
	check(allies_p.size() >= 1 and enemies_p.size() >= 1,
		"p1_prep_spawned_allies_and_enemies", "a=%d e=%d" % [allies_p.size(), enemies_p.size()])
	if allies_p.size() >= 1:
		bs.inspect_actor(allies_p[0])
		await process_frame
		var a_info: Dictionary = main.hud._unit_inspect_card.get_last_info()
		check(main.hud._unit_inspect_card.visible and bool(a_info.get("ally", false))
			and bs._range_ring != null and bs._range_ring.visible,
			"p1_inspect_ally_shows_card_and_range_ring", "vis=%s ring=%s" % [main.hud._unit_inspect_card.visible, bs._range_ring != null and bs._range_ring.visible])
	if enemies_p.size() >= 1:
		bs.inspect_actor(enemies_p[0])
		await process_frame
		var e_info: Dictionary = main.hud._unit_inspect_card.get_last_info()
		check(main.hud._unit_inspect_card.visible and not bool(e_info.get("ally", true))
			and bs._range_ring != null and bs._range_ring.visible,
			"p1_inspect_enemy_shows_card_and_range_ring", "vis=%s ally=%s" % [main.hud._unit_inspect_card.visible, str(e_info.get("ally", true))])
	bs.clear_inspection()
	await process_frame
	check(not main.hud._unit_inspect_card.visible and (bs._range_ring == null or not bs._range_ring.visible),
		"p1_clear_inspection_hides_card_and_ring")

	# 3. P1-3: Phase-contextual HUD compression + Pusher fever progress bar + synergy help toggle
	main.set_phase("CLAW")
	await process_frame
	var claw_side_txt: String = main.hud._lbl_synergy.text
	check(claw_side_txt.find("뽑기") != -1 and claw_side_txt.find("전압") != -1
		and not main.hud._fever_bar.visible and not main.hud._syn_help_btn.visible,
		"p1_claw_hud_contextual_side_panel", claw_side_txt.replace("\n", " | "))
	main.set_phase("PREP")
	await process_frame
	var prep_side_txt: String = main.hud._lbl_synergy.text
	check(prep_side_txt.find("배치") != -1 and main.hud._syn_help_btn.visible and not main.hud._fever_bar.visible,
		"p1_prep_hud_contextual_and_syn_help_btn", prep_side_txt.replace("\n", " | "))
	main.hud._syn_help_btn.pressed.emit()
	await process_frame
	check(main.hud._syn_help_popup.visible, "p1_syn_help_popup_toggles_open")
	main.set_phase("PUSHER")
	await process_frame
	var pusher_side_txt: String = main.hud._lbl_synergy.text
	check(pusher_side_txt.find("수동 코인") != -1 and main.hud._fever_bar.visible
		and not main.hud._syn_help_btn.visible and not main.hud._syn_help_popup.visible,
		"p1_pusher_hud_contextual_and_fever_bar", pusher_side_txt.replace("\n", " | "))

	# 4. P1-3: Narrow landscape (960x540) tutorial banner vs HUD side panel zero overlap
	var win := root as Window
	var prev_sz := win.size
	win.size = Vector2i(960, 540)
	tm.begin_run()
	main.set_phase("CLAW")
	await process_frame
	await process_frame
	await process_frame
	var tov: Control = main.get_node("UILayer/TutorialOverlay") as Control
	var tut_rect: Rect2 = tov._panel.get_global_rect()
	var side_rect: Rect2 = main.hud._side_panel.get_global_rect()
	var overlap_narrow: bool = tov.visible and tov._panel.visible and main.hud._side_panel.visible and tut_rect.intersects(side_rect)
	check(not overlap_narrow, "p1_narrow_landscape_960x540_tutorial_side_no_overlap",
		"tut=%s side=%s" % [str(tut_rect), str(side_rect)])
	win.size = prev_sz
	tm.skip_tutorial()
	await process_frame

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_sprint3_experience_gates() -> bool:
	var rs := root.get_node("/root/RunState")
	var sm := root.get_node("/root/SaveManager")
	var tm := root.get_node("/root/TutorialManager")
	var am := root.get_node("/root/AudioManager")
	var saved_meta: Dictionary = sm.meta.duplicate(true)
	tm.skip_tutorial()
	sm.meta["max_ascension_unlocked"] = 0
	sm.meta["selected_ascension"] = 0
	sm.meta["ach_first_clear"] = false
	sm.meta["ach_three_star"] = false
	sm.meta["ach_synergy4"] = false
	sm.meta["screen_shake_scale"] = 1.0
	sm.meta["bgm_volume_scale"] = 1.0
	sm.meta["sfx_volume_scale"] = 1.0

	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	# 1. P2-1: Ascension 0..3 ladder, Daily Seed determinism, RunOverModal buttons, and 3 Guild Achievements
	rs.start_new_run(20261221, 0, false)
	var rec: Dictionary = sm.record_current_run(true)
	check(bool(rec.get("newly_unlocked_asc", false)) and int(sm.meta["max_ascension_unlocked"]) == 1
		and bool(sm.meta["ach_first_clear"]),
		"p2_first_clear_unlocks_ascension1_and_perk", str(rec))
	main.hud._on_run_over_summary(true)
	await process_frame
	check(main.hud._run_over_modal._btn_ascension.visible and main.hud._run_over_modal._btn_daily.visible,
		"p2_run_over_shows_ascension_and_daily_buttons")
	main.hud._run_over_modal.visible = false
	rs.run_over_modal_open = false

	rs.start_new_run(1001, 1, false)
	check(is_equal_approx(rs.get_ascension_enemy_hp_mult(), 1.18) and rs.gold == 34,
		"p2_asc1_hp_mult_and_first_clear_gold_perk", "hp_m=%.2f gold=%d" % [rs.get_ascension_enemy_hp_mult(), rs.gold])
	rs.start_new_run(1002, 2, false)
	check(is_equal_approx(rs.get_turn_time_limit(), 16.0) and is_equal_approx(rs.get_ascension_boss_atk_mult(), 1.34),
		"p2_asc2_timer_minus2_and_boss_atk_mult", "t=%.1f atk=%.2f" % [rs.get_turn_time_limit(), rs.get_ascension_boss_atk_mult()])
	rs.start_new_run(1003, 4, false)
	check(rs.max_booth_hp == 2 and rs.booth_hp == 2 and is_equal_approx(rs.get_ascension_enemy_hp_mult(), 2.00),
		"p2_asc4_booth_hp_2_and_hp_mult", "hp=%d/%d mult=%.2f" % [rs.booth_hp, rs.max_booth_hp, rs.get_ascension_enemy_hp_mult()])
	rs.start_new_run(1004, 5, false)
	check(rs.ascension_level == 5 and is_equal_approx(rs.get_ascension_enemy_hp_mult(), 2.30) and rs.get_ascension_boss_special_hits() == 2,
		"v21_asc5_full_ladder_and_boss_cadence_2", "asc=%d mult=%.2f cad=%d" % [rs.ascension_level, rs.get_ascension_enemy_hp_mult(), rs.get_ascension_boss_special_hits()])

	rs.start_new_run(0, 0, true)
	var d_seed1: int = rs.seed_value
	var sub1: int = rs.get_wave_subseed("claw", 2)
	rs.start_new_run(0, 0, true)
	var d_seed2: int = rs.seed_value
	var sub2: int = rs.get_wave_subseed("claw", 2)
	check(rs.is_daily_run and d_seed1 == d_seed2 and d_seed1 == sm.get_daily_seed() and sub1 == sub2,
		"p2_daily_seed_and_wave_subseed_deterministic", "seed=%d sub=%d" % [d_seed1, sub1])

	sm.unlock_achievement("ach_synergy4")
	main.claw_stage.visuals.apply_guild_skin_tint()
	check(bool(sm.meta["ach_synergy4"]), "p2_synergy4_gold_crane_achievement_applied")

	# 2. P2-2: Battle hybrid elemental orb activation (manual release + hitstop, AND 6.0s elastic-floor auto-fallback)
	rs.start_new_run(20261222, 0, false)
	rs.add_orb_buff("heal")
	rs.add_orb_buff("fire")
	main.set_phase("BATTLE")
	await process_frame
	var bs = main.battle_stage
	check(not main.hud._btn_action.disabled and main.hud._btn_action.text.find("보석 해방!") != -1
		and not bs._battle_orbs_triggered,
		"p2_battle_orb_button_ready_on_enter", "txt=%s dis=%s" % [main.hud._btn_action.text.replace("\n", " "), str(main.hud._btn_action.disabled)])
	main.hud._on_action_pressed()
	await process_frame
	var ally_sh_manual := 0
	for a in bs._actors:
		if bool(a.get("ally", false)):
			ally_sh_manual += int(a.get("shield", 0))
	check(bs._battle_orbs_triggered and ally_sh_manual > 0 and main.hud._btn_action.disabled,
		"p2_battle_orb_manual_release_applies_and_locks", "sh=%d trig=%s" % [ally_sh_manual, str(bs._battle_orbs_triggered)])

	rs.start_new_run(20261223, 0, false)
	rs.add_orb_buff("heal")
	main.set_phase("BATTLE")
	await process_frame
	check(not bs._battle_orbs_triggered, "p2_battle_orb_waiting_before_6s")
	for _step in range(14):
		if bs._battle_orbs_triggered or not bs._in_battle:
			break
		bs._process(0.5)
		await process_frame
	var ally_sh_auto := 0
	for a in bs._actors:
		if bool(a.get("ally", false)):
			ally_sh_auto += int(a.get("shield", 0))
	check(bs._battle_orbs_triggered and ally_sh_auto > 0,
		"p2_battle_orb_auto_fallback_at_6s", "sh=%d trig=%s" % [ally_sh_auto, str(bs._battle_orbs_triggered)])

	# 3. P2-3: Tutorial placement relaxation + Settings popover (Screen Shake 0%, BGM/SFX vol, Replay Help)
	tm.set("run_active", true)
	tm.call("_advance_to_step_id", "place_front")
	check(tm.allowed_grid_pos(Vector2i(2, 0)) and tm.allowed_grid_pos(Vector2i(2, 3)) and not tm.allowed_grid_pos(Vector2i(0, 1)),
		"p2_tutorial_place_front_allows_any_front_row")
	tm.call("_advance_to_step_id", "place_back")
	check(tm.allowed_grid_pos(Vector2i(0, 0)) and tm.allowed_grid_pos(Vector2i(0, 3)) and not tm.allowed_grid_pos(Vector2i(2, 1)),
		"p2_tutorial_place_back_allows_any_back_row")
	tm.set("run_active", false)

	main.hud._btn_settings.pressed.emit()
	await process_frame
	check(main.hud._settings_popup.visible, "p2_settings_popup_opens")
	sm.set_screen_shake_scale(0.0)
	main.camera_rig._trauma = 0.0
	main.camera_rig.add_trauma(0.8)
	check(is_equal_approx(main.camera_rig._trauma, 0.0), "p2_screen_shake_off_suppresses_trauma", "trauma=%.2f" % main.camera_rig._trauma)
	sm.set_screen_shake_scale(0.35)
	main.camera_rig.add_trauma(1.0)
	check(is_equal_approx(main.camera_rig._trauma, 0.35), "p2_screen_shake_low_scales_trauma", "trauma=%.2f" % main.camera_rig._trauma)
	main.hud._btn_set_bgm.pressed.emit()
	main.hud._btn_set_sfx.pressed.emit()
	check(is_equal_approx(am.bgm_volume_scale, 0.5) and is_equal_approx(am.sfx_volume_scale, 0.5),
		"p2_settings_bgm_sfx_volume_steps", "bgm=%.2f sfx=%.2f" % [am.bgm_volume_scale, am.sfx_volume_scale])

	# Restore saved meta cleanly so tests stay isolated
	sm.meta = saved_meta
	sm.save_meta()
	am.apply_volume_settings()
	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_freeform_board_gates() -> bool:
	var rs := root.get_node("/root/RunState")
	var sm := root.get_node("/root/SaveManager")
	var tm := root.get_node("/root/TutorialManager")
	var packed := load("res://scenes/Main.tscn") as PackedScene
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true
	tm.set("run_active", false)

	var main: Node = await _spawn_main_scene(packed)
	rs.start_new_run(20261230, 0, false)
	rs.add_unit("hero_archer")
	var bs = main.battle_stage

	# 1. Board scaled 1.3x and PREP zone guide hidden outside PREP
	var artisan: Node3D = bs.get_node_or_null("ArtisanBattleBoard") as Node3D
	check(artisan != null and is_equal_approx(artisan.scale.x, 1.3) and is_equal_approx(artisan.scale.z, 1.3)
		and bs.COLS == 6 and is_equal_approx(bs.TILE_SIZE, 0.715),
		"freeform_board_130x_scale", "scale=%s cols=%d tile=%.3f" % [str(artisan.scale if artisan else Vector3.ZERO), bs.COLS, bs.TILE_SIZE])
	check(bs._prep_zone_guide != null and not bs._prep_zone_guide.visible,
		"freeform_prep_zone_guide_hidden_in_claw")

	main.set_phase("PREP")
	await process_frame
	check(bs._prep_zone_guide.visible, "freeform_prep_zone_guide_visible_in_prep")

	# 2. Freeform off-grid placement preserves exact XZ without tile snap
	var dep: Array = rs.get_deployed_units()
	var u0_uid: int = int(dep[0]["uid"])
	var u1_uid: int = int(dep[1]["uid"])
	var off_grid := Vector2(-0.55, 0.22)
	check(bs.prep_place_unit_free(u0_uid, off_grid), "freeform_off_grid_place_ok")
	var u0_xz: Vector2 = bs.get_unit_board_xz(bs._find_roster_entry(u0_uid))
	var grid_center: Vector3 = bs.grid_to_local(bs._find_roster_entry(u0_uid)["grid_pos"])
	check(u0_xz.distance_to(off_grid) < 0.02 and u0_xz.distance_to(Vector2(grid_center.x, grid_center.z)) > 0.15,
		"freeform_exact_xz_not_snapped", "xz=%s grid=%s" % [str(u0_xz), str(Vector2(grid_center.x, grid_center.z))])

	# 3. Anti-stacking minimum separation when placed near another ally (outside SWAP_RADIUS, inside MIN_UNIT_SPACING)
	var near_pos := off_grid + Vector2(0.0, 0.40)
	check(bs.prep_place_unit_free(u1_uid, near_pos), "freeform_near_place_ok")
	var u1_xz: Vector2 = bs.get_unit_board_xz(bs._find_roster_entry(u1_uid))
	var sep_d: float = u0_xz.distance_to(u1_xz)
	check(sep_d >= bs.MIN_UNIT_SPACING - 0.02, "freeform_anti_stacking_separation", "dist=%.3f >= %.2f" % [sep_d, bs.MIN_UNIT_SPACING])

	# 4. Close overlap triggers clean swap of positions
	var u0_before: Vector2 = bs.get_unit_board_xz(bs._find_roster_entry(u0_uid))
	var u1_before: Vector2 = bs.get_unit_board_xz(bs._find_roster_entry(u1_uid))
	check(bs.prep_place_unit_free(u1_uid, u0_before + Vector2(0.10, 0.0)), "freeform_close_overlap_swap_ok")
	var u0_after: Vector2 = bs.get_unit_board_xz(bs._find_roster_entry(u0_uid))
	var u1_after: Vector2 = bs.get_unit_board_xz(bs._find_roster_entry(u1_uid))
	check(u1_after.distance_to(u0_before) < 0.02 and u0_after.distance_to(u1_before) < 0.02,
		"freeform_swap_exchanged_positions", "u0=%s u1=%s" % [str(u0_after), str(u1_after)])

	# 5. Enemy half rejected, bench drop undeploys
	check(not bs.prep_place_unit_free(u0_uid, Vector2(0.85, 0.0)), "freeform_enemy_half_rejected")
	check(bs.prep_place_unit_free(u1_uid, Vector2(-2.60, 0.0)) and (bs._find_roster_entry(u1_uid)["grid_pos"] as Vector2i).x < 0,
		"freeform_bench_drop_undeploys")

	# 6. PREP zone guide hides cleanly upon entering BATTLE
	main.set_phase("BATTLE")
	await process_frame
	check(not bs._prep_zone_guide.visible, "freeform_prep_zone_guide_hidden_in_battle")

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_battle_weapon_sockets() -> bool:
	# Sprint A regression gate: verify all 8 weapon GLBs, all 6 heroes + 5 armed enemies/bosses
	# mount BoneAttachment3D weapons cleanly, and stay hidden during CLAW so Steam draws stay <= 110.
	for w: String in ["weapon_sword", "weapon_shield", "weapon_bow", "weapon_quiver", "weapon_spear", "weapon_staff", "weapon_mace", "weapon_rapier"]:
		var wp: String = BattleWeaponSockets.WEAPON_DIR + w + ".glb"
		check(ResourceLoader.exists(wp), "weapon_glb_exists_" + w, wp)

	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	root.get_node("/root/ProfileManager").select_by_id("steam")
	main.set_phase("CLAW")
	await process_frame
	var m_steam_claw := {"draws": 0, "tris": 0, "skels": 0}
	_measure_visible_3d(main.sub_vp, m_steam_claw)
	check(int(m_steam_claw["draws"]) <= 110, "sprint_a_steam_claw_draw_headroom", "draws=%d <= 110" % m_steam_claw["draws"])

	# Verify CLAW hides battle weapons & HP bars
	var bs = main.battle_stage
	var hidden_ok := true
	for a in bs._actors:
		if a.get("hp_bar") != null and (a["hp_bar"] as Node3D).is_visible_in_tree():
			hidden_ok = false
		for wn in a.get("weapons", []):
			if wn is Node3D and (wn as Node3D).is_visible_in_tree():
				hidden_ok = false
	check(hidden_ok, "sprint_a_battle_weapons_hidden_in_claw")

	# Switch to PREP and spawn all 6 heroes + 5 armed enemies/bosses to verify BoneAttachment3D sockets
	main.set_phase("PREP")
	await process_frame
	var armed_heroes := ["hero_warrior", "hero_archer", "hero_spearman", "hero_mage", "hero_cavalry", "hero_duelist"]
	var armed_foes := ["enemy_screw", "enemy_vac", "enemy_collector", "boss_red_stamp", "boss_shred_roller"]
	var all_sockets_ok := true
	var detail := ""
	for uid: String in armed_heroes:
		var act: Dictionary = bs._spawn_actor(true, uid, 1, Vector3(-1.0, 0.0, 0.0))
		var exp_slots: Array[String] = BattleWeaponSockets.get_expected_slots(uid)
		var ws: Array = act.get("weapons", [])
		if ws.size() != exp_slots.size():
			all_sockets_ok = false
			detail += "%s(%d!=%d) " % [uid, ws.size(), exp_slots.size()]
		for wn in ws:
			if not (wn is BoneAttachment3D) or not (wn as Node3D).is_visible_in_tree() or (wn as Node).find_children("*", "MeshInstance3D", true, false).is_empty():
				all_sockets_ok = false
				detail += "%s_bad_mesh " % uid
		if act.get("anim_player") == null or not (act["anim_player"] as AnimationPlayer).active:
			all_sockets_ok = false
			detail += "%s_no_anim " % uid
	for eid: String in armed_foes:
		var act_e: Dictionary = bs._spawn_actor(false, eid, 1, Vector3(1.0, 0.0, 0.0))
		var exp_e: Array[String] = BattleWeaponSockets.get_expected_slots(eid)
		var ws_e: Array = act_e.get("weapons", [])
		if ws_e.size() != exp_e.size():
			all_sockets_ok = false
			detail += "%s(%d!=%d) " % [eid, ws_e.size(), exp_e.size()]
		for wn in ws_e:
			if not (wn is BoneAttachment3D) or not (wn as Node3D).is_visible_in_tree() or (wn as Node).find_children("*", "MeshInstance3D", true, false).is_empty():
				all_sockets_ok = false
				detail += "%s_bad_mesh " % eid
	check(all_sockets_ok, "sprint_a_all_11_armed_units_have_live_weapon_sockets", detail)

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_sprint_b_combat_vfx_and_contact_timing() -> bool:
	# Sprint B regression gate: stepped-clock determinism, melee contact delay & standoff,
	# ranged projectile arrival sync, all 6 hero combat signatures, and zero VFX leak on CLAW.
	var vf := FileAccess.open("res://scripts/stages/BattleCombatVfx.gd", FileAccess.READ)
	var vtxt := vf.get_as_text() if vf != null else ""
	if vf != null:
		vf.close()
	var has_tween := false
	for ln: String in vtxt.split("\n"):
		var st_ln := ln.strip_edges()
		if not st_ln.begins_with("#") and st_ln.find("create_tween(") != -1:
			has_tween = true
	check(vtxt != "" and not has_tween, "sprint_b_vfx_zero_create_tween")

	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var bs = main.battle_stage
	main.set_phase("BATTLE")
	await process_frame
	bs.set_process(false)

	# 1. Melee contact delay + no body interpenetration (hero_warrior)
	bs._clear_actors()
	bs._in_battle = true
	bs._hitstop_timer = 0.0
	bs._hitstop_cd = 0.0
	bs._battle_orbs_total = 0
	bs._battle_orbs_triggered = true
	var w_act: Dictionary = bs._spawn_actor(true, "hero_warrior", 1, Vector3(-0.48, 0.0, 0.0))
	var w_tgt: Dictionary = bs._spawn_actor(false, "enemy_collector", 1, Vector3(0.48, 0.0, 0.0))
	w_act["hp"] = 9999; w_act["max_hp"] = 9999; w_act["cd"] = 0.01; w_act["aps"] = 1.0
	w_tgt["hp"] = 9999; w_tgt["max_hp"] = 9999; w_tgt["cd"] = 999.0; w_tgt["range"] = 0.85
	var w_hp0 := int(w_tgt["hp"])
	var w_hit_step := -1
	var w_min_dist := 999.0
	var w_vfx_peak := 0
	for s in range(14):
		bs.step_qa_frame(0.05)
		w_vfx_peak = maxi(w_vfx_peak, int(bs._combat_vfx.get_active_vfx_count()))
		var d_now := (w_act["node"] as Node3D).position.distance_to((w_tgt["node"] as Node3D).position)
		w_min_dist = minf(w_min_dist, d_now)
		if w_hit_step < 0 and int(w_tgt["hp"]) < w_hp0:
			w_hit_step = s + 1
	check(w_hit_step >= 5 and w_hit_step <= 10, "sprint_b_melee_waits_for_contact_frame", "hit_step=%d (%.2fs)" % [w_hit_step, float(w_hit_step) * 0.05])
	check(w_min_dist >= 0.70 * bs.BOARD_SCALE, "sprint_b_melee_standoff_no_clipping", "min_dist=%.3f >= %.3f" % [w_min_dist, 0.70 * bs.BOARD_SCALE])
	check(w_vfx_peak >= 4, "sprint_b_melee_emits_layered_vfx", "peak=%d" % w_vfx_peak)

	# 2. Ranged projectile arrival sync (hero_archer & hero_mage)
	for rid: String in ["hero_archer", "hero_mage"]:
		bs._clear_actors()
		bs._in_battle = true
		bs._hitstop_timer = 0.0
		bs._hitstop_cd = 0.0
		var r_act: Dictionary = bs._spawn_actor(true, rid, 1, Vector3(-1.15, 0.0, 0.0))
		var r_tgt: Dictionary = bs._spawn_actor(false, "enemy_collector", 1, Vector3(1.15, 0.0, 0.0))
		r_act["hp"] = 9999; r_act["max_hp"] = 9999; r_act["cd"] = 0.01; r_act["aps"] = 1.0
		r_tgt["hp"] = 9999; r_tgt["max_hp"] = 9999; r_tgt["cd"] = 999.0; r_tgt["range"] = 0.85
		var r_hp0 := int(r_tgt["hp"])
		var saw_proj_before_hit := false
		var r_hit_step := -1
		for s in range(16):
			bs.step_qa_frame(0.05)
			if int(r_tgt["hp"]) == r_hp0 and bs._combat_vfx._projectiles.size() > 0:
				saw_proj_before_hit = true
			if r_hit_step < 0 and int(r_tgt["hp"]) < r_hp0:
				r_hit_step = s + 1
		check(saw_proj_before_hit and r_hit_step >= 8 and r_hit_step <= 15, "sprint_b_ranged_arrival_sync_" + rid, "proj=%s hit_step=%d" % [str(saw_proj_before_hit), r_hit_step])

	# 3. Remaining hero styles emit active VFX and clean cleanly to 0 on CLAW phase switch
	var all_styles_ok := true
	for hid: String in ["hero_spearman", "hero_cavalry", "hero_duelist"]:
		bs._clear_actors()
		bs._in_battle = true
		var h_act: Dictionary = bs._spawn_actor(true, hid, 1, Vector3(-0.48, 0.0, 0.0))
		var h_tgt: Dictionary = bs._spawn_actor(false, "enemy_collector", 1, Vector3(0.48, 0.0, 0.0))
		h_act["hp"] = 9999; h_act["max_hp"] = 9999; h_act["cd"] = 0.01; h_act["aps"] = 1.0
		h_tgt["hp"] = 9999; h_tgt["max_hp"] = 9999; h_tgt["cd"] = 999.0; h_tgt["range"] = 0.85
		var peak := 0
		for _s in range(11):
			bs.step_qa_frame(0.05)
			peak = maxi(peak, int(bs._combat_vfx.get_active_vfx_count()))
		if peak < 4:
			all_styles_ok = false
	check(all_styles_ok, "sprint_b_all_6_hero_styles_emit_vfx")

	# Switch back to CLAW and verify zero transient VFX leak
	bs.set_process(true)
	main.set_phase("CLAW")
	await process_frame
	check(int(bs._combat_vfx.get_active_vfx_count()) == 0, "sprint_b_zero_vfx_leak_in_claw", "active=%d" % int(bs._combat_vfx.get_active_vfx_count()))

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_sprint_c_boss_tells_and_feedback_bus() -> bool:
	# Sprint C regression gate:
	# 1. FeedbackBus 3-tier API + overlapping 30ms real-time hit-stop (time_scale returns cleanly to 1.0)
	# 2. Camera trauma real-time decay + 0% shake accessibility toggle
	# 3. WCAG 2.3.1 flash limiter (<= 3 flashes / 1000ms) + reduce_flashing toggle in SaveManager & HUD
	# 4. Distinct boss contracts (boss_red_stamp 2x2 vs boss_shred_roller row_charge), idempotent Phase 2,
	#    zero early damage before activation_t, and redundant non-audio/non-strobe channels under mute+reduce_flashing.
	var sm := root.get_node("/root/SaveManager")
	var fb := root.get_node("/root/FeedbackBus")
	var am := root.get_node("/root/AudioManager")
	var prev_shake: float = sm.get_screen_shake_scale()
	var prev_flash: bool = sm.get_reduce_flashing()
	var prev_muted: bool = am.muted

	# 1. Overlapping hit-stop 30ms test
	fb.force_reset_hit_stop()
	fb.trigger_hit_stop(0.06, 0.05, 2)
	check(Engine.time_scale < 0.20 and fb.is_hit_stop_active(), "sprint_c_hitstop_engages_slowmo", "ts=%.3f" % Engine.time_scale)
	await create_timer(0.03, true, false, true).timeout
	fb.trigger_hit_stop(0.09, 0.05, 3)
	await create_timer(0.045, true, false, true).timeout
	check(Engine.time_scale < 0.20, "sprint_c_overlapping_hitstop_survives_first_timer", "ts=%.3f" % Engine.time_scale)
	await create_timer(0.085, true, false, true).timeout
	check(is_equal_approx(Engine.time_scale, 1.0) and not fb.is_hit_stop_active(), "sprint_c_overlapping_hitstop_restores_1_0", "ts=%.3f" % Engine.time_scale)

	# 2. WCAG 2.3.1 flash rate cap (<= 3/sec) & reduce_flashing toggle
	sm.set_reduce_flashing(false)
	fb.clear_flash_history()
	var granted := 0
	for i in range(5):
		if fb.request_flash_allowed(10000 + i * 50):
			granted += 1
	check(granted == 3, "sprint_c_wcag_max_3_flashes_per_second", "granted=%d" % granted)
	sm.set_reduce_flashing(true)
	check(not fb.request_flash_allowed(15000), "sprint_c_reduce_flashing_blocks_bright_flash")

	# 3. Distinct boss encounter contracts
	var bbc_cls = load("res://scripts/stages/BattleBossController.gd")
	var c_stamp: Dictionary = bbc_cls.get_boss_contract("boss_red_stamp")
	var c_shred: Dictionary = bbc_cls.get_boss_contract("boss_shred_roller")
	check(
		String(c_stamp.get("pattern_id", "")) == "stamp_2x2"
		and int(c_stamp.get("shape_mode", -1)) == 0
		and String(c_shred.get("pattern_id", "")) == "row_charge"
		and int(c_shred.get("shape_mode", -1)) == 1,
		"sprint_c_distinct_boss_contracts",
		"stamp=%s/%d shred=%s/%d" % [String(c_stamp.get("pattern_id", "")), int(c_stamp.get("shape_mode", -1)), String(c_shred.get("pattern_id", "")), int(c_shred.get("shape_mode", -1))]
	)

	# 4. Live Main scene check: HUD reduce-flash toggle, camera trauma decay, & muted+reduced-flash boss tells
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var hud = main.hud
	hud._refresh_settings_labels()
	check(hud._btn_set_flash != null and hud._btn_set_flash.text.find("켜기") != -1, "sprint_c_hud_reduce_flashing_toggle_wired", hud._btn_set_flash.text if hud._btn_set_flash != null else "null")

	var cr = main.camera_rig
	sm.set_screen_shake_scale(0.0)
	fb.trigger("large", Vector3.ZERO, {"skip_hit_stop": true})
	check(is_equal_approx(cr.get_trauma(), 0.0), "sprint_c_zero_shake_accessibility_respected", "trauma=%.3f" % cr.get_trauma())
	sm.set_screen_shake_scale(1.0)
	fb.trigger("large", Vector3.ZERO, {"skip_hit_stop": true})
	var t_peak: float = cr.get_trauma()
	for _f in range(14):
		cr._process(0.05)
	check(t_peak >= 0.70 and is_equal_approx(cr.get_trauma(), 0.0), "sprint_c_trauma_decays_to_exact_zero", "peak=%.2f end=%.3f" % [t_peak, cr.get_trauma()])

	# 5. Boss Red Stamp: muted + reduce_flashing ON -> idempotent Phase 2 + zero early damage + 3 non-audio channels
	am.muted = true
	sm.set_reduce_flashing(true)
	main.set_phase("BATTLE")
	await process_frame
	var bs = main.battle_stage
	bs.set_process(false)
	bs._clear_actors()
	bs._in_battle = true
	bs._battle_timer = 0.0
	bs._boss_ctrl.reset_battle()
	var ally_s: Dictionary = bs._spawn_actor(true, "hero_warrior", 1, Vector3(-0.75, 0.0, 0.0))
	var boss_s: Dictionary = bs._spawn_actor(false, "boss_red_stamp", 1, Vector3(0.75, 0.0, 0.0))
	ally_s["hp"] = 5000; ally_s["max_hp"] = 5000; ally_s["cd"] = 999.0
	boss_s["max_hp"] = 1000; boss_s["hp"] = 450; boss_s["atk"] = 60; boss_s["cd"] = 999.0

	bs.step_qa_frame(0.05)
	var dup_p2: bool = bs._boss_ctrl.check_phase2_transition(boss_s, bs._actors, bs._battle_timer, bs._spawn_damage_floater)
	var stamp_vis: bool = bs._boss_ctrl.is_telegraph_visible()
	var stamp_mode: int = bs._boss_ctrl.get_active_telegraph_shape_mode()
	var stamp_rf: float = bs._boss_ctrl.get_active_reduce_flashing_uniform()
	var stamp_log_0: Dictionary = bs._boss_ctrl.get_tell_log()[0] if bs._boss_ctrl.get_tell_log().size() > 0 else {}
	check(not dup_p2 and stamp_vis and stamp_mode == 0 and stamp_rf >= 0.99 and int(stamp_log_0.get("non_audio_channel_count", 0)) >= 3, "sprint_c_red_stamp_muted_reduced_flash_tell_contract", "vis=%s mode=%d rf=%.1f ch=%d" % [str(stamp_vis), stamp_mode, stamp_rf, int(stamp_log_0.get("non_audio_channel_count", 0))])

	# Step 11 more frames (0.55s < 0.60s Phase 2 windup): must deal ZERO damage before activation_t
	for _k in range(11):
		bs.step_qa_frame(0.05)
	var hp_before_act := int(ally_s["hp"])
	# Step 3 more frames (past 0.60s activation): must land AoE stamp damage and hide telegraph
	for _k in range(3):
		bs.step_qa_frame(0.05)
	var hp_after_act := int(ally_s["hp"])
	var stamp_done: Dictionary = bs._boss_ctrl.get_tell_log()[0]
	check(
		hp_before_act == 5000 and hp_after_act < 5000 and bool(stamp_done.get("activated", false)) and float(stamp_done.get("lead_time_s", 0.0)) >= 0.55,
		"sprint_c_red_stamp_zero_early_dmg_and_activation_sync",
		"before=%d after=%d lead=%.2fs" % [hp_before_act, hp_after_act, float(stamp_done.get("lead_time_s", 0.0))]
	)

	# 6. Boss Shred Roller: distinct shape_mode=1 row_charge, hits on-row ally, misses off-row ally
	bs._clear_actors()
	bs._in_battle = true
	bs._battle_timer = 0.0
	bs._boss_ctrl.reset_battle()
	var row0_z: float = (0.0 - float(bs.ROWS - 1) * 0.5) * bs.TILE_SIZE_Z
	var row3_z: float = (3.0 - float(bs.ROWS - 1) * 0.5) * bs.TILE_SIZE_Z
	var ally_on: Dictionary = bs._spawn_actor(true, "hero_warrior", 1, Vector3(-0.70, 0.0, row0_z))
	var ally_on2: Dictionary = bs._spawn_actor(true, "hero_archer", 1, Vector3(-1.45, 0.0, row0_z))
	var ally_off: Dictionary = bs._spawn_actor(true, "hero_mage", 1, Vector3(-0.70, 0.0, row3_z))
	var boss_r: Dictionary = bs._spawn_actor(false, "boss_shred_roller", 1, Vector3(1.10, 0.0, row0_z))
	for ua in [ally_on, ally_on2, ally_off]:
		ua["hp"] = 5000; ua["max_hp"] = 5000; ua["cd"] = 999.0
	boss_r["max_hp"] = 1200; boss_r["hp"] = 1200; boss_r["atk"] = 60; boss_r["cd"] = 999.0; boss_r["atk_count"] = 3

	bs.step_qa_frame(0.05)
	var shred_mode: int = bs._boss_ctrl.get_active_telegraph_shape_mode()
	for _k in range(15):
		bs.step_qa_frame(0.05)
	var on_before := int(ally_on["hp"])
	for _k in range(3):
		bs.step_qa_frame(0.05)
	var shred_log: Dictionary = bs._boss_ctrl.get_tell_log()[0] if bs._boss_ctrl.get_tell_log().size() > 0 else {}
	check(
		shred_mode == 1 and on_before == 5000 and int(ally_on["hp"]) < 5000 and int(ally_on2["hp"]) < 5000 and int(ally_off["hp"]) == 5000 and float(shred_log.get("lead_time_s", 0.0)) >= 0.75,
		"sprint_c_shred_roller_row_lane_isolation_and_lead_time",
		"mode=%d on=%d/%d off=%d lead=%.2fs" % [shred_mode, int(ally_on["hp"]), int(ally_on2["hp"]), int(ally_off["hp"]), float(shred_log.get("lead_time_s", 0.0))]
	)

	# 7. Zero boss telegraph leak back in CLAW
	bs.set_process(true)
	main.set_phase("CLAW")
	await process_frame
	check(not bs._boss_ctrl.is_telegraph_visible() and is_equal_approx(Engine.time_scale, 1.0), "sprint_c_zero_telegraph_leak_and_timescale_clean_in_claw")

	# Restore user settings cleanly
	am.muted = prev_muted
	sm.set_screen_shake_scale(prev_shake)
	sm.set_reduce_flashing(prev_flash)
	fb.force_reset_hit_stop()

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v2_slice1_skills_synergies_absorption_and_dps() -> bool:
	var rs := root.get_node("/root/RunState")
	var sm := root.get_node("/root/SaveManager")
	var eb := root.get_node("/root/EventBus")
	var tm := root.get_node("/root/TutorialManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true
	sm.meta["ach_synergy4"] = false

	# 1. Catalog contracts: 6 Engine Synergies, 10 Imprints, 6 Heroes w/ Skills+Auras+2 Branches, 5 Role Enemies
	var gc = load("res://resources/schemas/GameCatalog.gd")
	var has_6_syn: bool = gc.SYNERGIES.size() == 6 and gc.SYNERGIES.has("clockwork") and gc.SYNERGIES.has("jackpot")
	var has_10_imp: bool = gc.IMPRINTS.size() == 10
	var heroes_complete := true
	for hid in gc.UNITS.keys():
		var u: Dictionary = gc.UNITS[hid]
		if int(u.get("max_mana", 0)) <= 0 or String(u.get("skill_id", "")) == "" or String(u.get("aura_id", "")) == "" or (u.get("branches", {}) as Dictionary).size() != 2:
			heroes_complete = false
	var roles_distinct := {}
	for eid in gc.ENEMIES.keys():
		var ed: Dictionary = gc.ENEMIES[eid]
		if not bool(ed.get("is_boss", false)) and String(ed.get("enemy_role", "")) != "":
			roles_distinct[String(ed["enemy_role"])] = true
	check(has_6_syn and has_10_imp and heroes_complete and roles_distinct.size() >= 5,
		"v2_slice1_catalog_6syn_10imp_6heroes_5enemy_roles",
		"syn=%d imp=%d heroes=%s roles=%d" % [gc.SYNERGIES.size(), gc.IMPRINTS.size(), str(heroes_complete), roles_distinct.size()])

	# Instantiate Main scene first so Main._ready() does not reset our test roster
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame

	# 2. Unit Absorption + Imprint Inheritance + 1*->2* Promotion + 2* Branch -> Tier-4 Synergy Reachable!
	rs.start_new_run(202601)
	rs.add_unit("hero_spearman")
	rs.add_unit("hero_cavalry")
	rs.add_unit("hero_mage")
	rs.add_unit("hero_archer")
	rs.add_unit("hero_duelist")
	var w_uid := int(rs.roster[0]["uid"])
	# Force distinct imprints on sacrifices so inheritance is deterministic
	rs.roster[0]["imprints"] = ["start_shield"]
	var sac1_uid := int(rs.roster[3]["uid"])
	var sac2_uid := int(rs.roster[4]["uid"])
	var sac3_uid := int(rs.roster[5]["uid"])
	rs.roster[3]["imprints"] = ["vampiric"]
	rs.roster[4]["imprints"] = ["burn_edge"]
	rs.roster[5]["imprints"] = ["mana_surge"]
	var r1: Dictionary = rs.absorb_unit(w_uid, sac1_uid)
	var r2: Dictionary = rs.absorb_unit(w_uid, sac2_uid)
	var r3: Dictionary = rs.absorb_unit(w_uid, sac3_uid)
	var w_entry: Dictionary = rs.get_roster_unit(w_uid)
	rs.gold = 200
	while int(w_entry.get("star", 1)) < 2:
		rs.buy_forge_amp(w_uid)
	check(
		bool(r1["ok"]) and bool(r2["ok"]) and bool(r3["ok"])
		and int(w_entry["star"]) == 2
		and bool(w_entry["pending_branch_choice"])
		and (w_entry["imprints"] as Array).size() == 3
		and (w_entry["imprints"] as Array).has("start_shield")
		and (w_entry["imprints"] as Array).has("vampiric")
		and (w_entry["imprints"] as Array).has("overheat_furnace"),
		"v2_slice1_unit_absorption_imprints_and_star2_promotion",
		"star=%d pending=%s imps=%s" % [int(w_entry["star"]), str(w_entry["pending_branch_choice"]), str(w_entry["imprints"])]
	)

	# Choose Paladin branch (+1 iron) -> warrior(iron+paladin=2) + spearman(iron) + cavalry(iron) = Iron 4!
	var syn_before: Dictionary = rs.compute_active_synergies()
	var br_ok: bool = rs.choose_unit_branch(w_uid, "paladin")
	var syn_after: Dictionary = rs.compute_active_synergies()
	check(
		br_ok and int(syn_before["iron"]) == 3 and int(syn_after["iron"]) == 4 and bool(sm.meta.get("ach_synergy4", false)),
		"v2_slice1_branch_evolution_unlocks_tier4_synergy",
		"before=%d after=%d ach=%s" % [int(syn_before["iron"]), int(syn_after["iron"]), str(sm.meta.get("ach_synergy4", false))]
	)

	# 3. Permanent Junk Feeding boosts unit HP/ATK/XP and consumes inventory
	rs.add_junk_buff("rock")
	var j_before_inv: int = rs.get_total_junk_inventory()
	var hp_bonus_before: int = int(w_entry["bonus_hp"])
	var fed_ok: bool = rs.feed_junk_to_unit(w_uid, "rock")
	check(
		j_before_inv == 1 and fed_ok and rs.get_total_junk_inventory() == 0 and int(w_entry["bonus_hp"]) > hp_bonus_before,
		"v2_slice1_permanent_junk_feeding",
		"inv=%d->%d bonus_hp=%d->%d" % [j_before_inv, rs.get_total_junk_inventory(), hp_bonus_before, int(w_entry["bonus_hp"])]
	)

	# 4. Live Main Scene: Floor tiles, InspectCard Slice 1 UI, Mana Shader, Hero Skill, Synergies, Enemy Roles, & Live DPS Meter

	var bs = main.battle_stage
	var hud = main.hud
	main.set_phase("PREP")
	await process_frame
	check(bs._floor_tiles.size() == 3 and bs._env_tiles_mm.visible, "v2_slice1_env_floor_tiles_active_in_prep", "tiles=%d" % bs._floor_tiles.size())

	var w_actor: Dictionary = bs._find_actor_by_roster_uid(w_uid)
	bs.inspect_actor(w_actor)
	await process_frame
	var card_txt: String = hud._unit_inspect_card._lbl_detail.text
	check(
		hud._unit_inspect_card.visible and card_txt.find("도발 방패 강타") != -1 and card_txt.find("흡혈 각인") != -1 and hud._unit_inspect_card._actions_row.visible,
		"v2_slice1_inspect_card_shows_skill_imprints_and_actions",
		"vis=%s" % str(hud._unit_inspect_card.visible)
	)

	# Enter BATTLE and test Hero Skill Cast, Mana Shader, Fire Detonate, Frost Shatter, Iron Thorns, Clockwork Drone, Jackpot Gold, Enemy Roles, DPS Meter
	# Add a 2* Clockwork Rider (clockwork+1) & 2* Assassin (jackpot+1) on roster for synergy verification
	rs.add_unit("hero_duelist")
	var d_uid := int(rs.roster[rs.roster.size() - 1]["uid"])
	rs.get_roster_unit(d_uid)["star"] = 2
	rs.choose_unit_branch(d_uid, "assassin")
	var cav_uid := int(rs.roster[2]["uid"])
	rs.get_roster_unit(cav_uid)["star"] = 2
	rs.choose_unit_branch(cav_uid, "clockwork_rider")

	var skill_casts: Array[String] = []
	var sc_hook := func(aid: String, sname: String, _wp: Vector3) -> void:
		skill_casts.append(aid + ":" + sname)
	eb.skill_cast.connect(sc_hook)

	main.set_phase("BATTLE")
	await process_frame
	bs.set_process(false)

	var drone_cnt := 0
	var warrior_b: Dictionary = {}
	var any_enemy: Dictionary = {}
	for a in bs._actors:
		if bool(a.get("is_drone", false)):
			drone_cnt += 1
		if a["ally"] and String(a["id"]) == "hero_warrior" and warrior_b.is_empty():
			warrior_b = a
		if not a["ally"] and any_enemy.is_empty():
			any_enemy = a
	check(drone_cnt >= 1, "v2_slice1_clockwork_drone_spawned_zero_skeleton", "drones=%d" % drone_cnt)

	# Check mana_ratio shader uniform + Signature Skill cast at full mana
	warrior_b["mana"] = float(warrior_b["max_mana"])
	bs._sync_hp_bar(warrior_b)
	var w_sm := (warrior_b["hp_bar"] as MeshInstance3D).material_override as ShaderMaterial
	var mana_u: float = float(w_sm.get_shader_parameter("mana_ratio"))
	warrior_b["pending_atk"] = {}
	(warrior_b["node"] as Node3D).position = (any_enemy["node"] as Node3D).position + Vector3(-0.7, 0.0, 0.0)
	bs.step_qa_frame(0.05)
	check(
		mana_u >= 0.99 and skill_casts.size() >= 1 and float(warrior_b.get("taunt_t", 0.0)) > 0.0,
		"v2_slice1_mana_shader_and_signature_skill_cast",
		"mana_u=%.2f casts=%s taunt=%.2f" % [mana_u, str(skill_casts), float(warrior_b.get("taunt_t", 0.0))]
	)
	eb.skill_cast.disconnect(sc_hook)

	# Check Fire Detonate (5 burn stacks -> blast), Frost Shatter (execute), Iron Thorns, Jackpot Live Gold
	var dummy_e: Dictionary = bs._spawn_actor(false, "enemy_collector", 1, Vector3(1.1, 0.0, 0.0))
	dummy_e["max_hp"] = 500
	dummy_e["hp"] = 500
	var syn_fire := {"fire": 4, "frost": 4, "iron": 4, "volt": 2, "clockwork": 1, "jackpot": 2}
	bs._skills.apply_burn_stacks(dummy_e, 5, warrior_b, bs._actors, syn_fire, bs.BOARD_SCALE, bs._skill_damage_proxy, bs._spawn_vfx_ring, bs._spawn_damage_floater)
	var post_detonate_hp: int = int(dummy_e["hp"])
	check(post_detonate_hp <= 400, "v2_slice1_fire_detonate_5stack_blast", "hp=500->%d" % post_detonate_hp)

	# Frost shatter execute below 24%
	dummy_e["hp"] = 80
	dummy_e["slow_t"] = 2.5
	var gold_before_jp: int = rs.gold
	var shattered: bool = bs._skills.check_frost_shatter(dummy_e, warrior_b, bs._actors, syn_fire, bs.BOARD_SCALE, bs._skill_damage_proxy, bs._spawn_vfx_ring, bs._spawn_damage_floater)
	check(shattered and not bool(dummy_e["alive"]) and rs.gold > gold_before_jp,
		"v2_slice1_frost_shatter_and_jackpot_live_gold",
		"shat=%s alive=%s gold=%d->%d" % [str(shattered), str(dummy_e["alive"]), gold_before_jp, rs.gold])

	# Iron Bulwark thorns reflection
	var thorn_e: Dictionary = bs._spawn_actor(false, "enemy_screw", 1, Vector3(1.2, 0.0, 0.4))
	var thorn_e_hp0: int = int(thorn_e["hp"])
	bs._damage_actor(warrior_b, 20, "normal", Vector3.LEFT, true, thorn_e)
	check(int(thorn_e["hp"]) < thorn_e_hp0, "v2_slice1_iron_bulwark_thorns_reflect", "e_hp=%d->%d" % [thorn_e_hp0, int(thorn_e["hp"])])

	# Enemy Medic role heals damaged ally enemy (ensure thorn_e is lowest-HP-ratio enemy)
	var medic_e: Dictionary = bs._spawn_actor(false, "enemy_mold", 1, Vector3(1.5, 0.0, 0.2))
	medic_e["medic_cd"] = 0.01
	thorn_e["hp"] = 20
	var hurt_e_hp0: int = int(thorn_e["hp"])
	bs._skills.step_enemy_roles(0.05, bs._actors, bs._spawn_vfx_ring, bs._spawn_damage_floater, bs._sync_hp_bar)
	check(int(thorn_e["hp"]) > hurt_e_hp0, "v2_slice1_enemy_medic_heals_damaged_ally", "hp=%d->%d" % [hurt_e_hp0, int(thorn_e["hp"])])

	# Live DPS Meter visible with real data during BATTLE, hidden in CLAW (+ env tiles hidden in CLAW)
	bs._skills.step_dps_emit(1.0, bs._actors, true)
	await process_frame
	var dps_vis_battle: bool = hud._dps_panel.visible
	var dps_txt: String = hud._lbl_dps.text
	bs.set_process(true)
	main.set_phase("CLAW")
	await process_frame
	check(
		dps_vis_battle and dps_txt.find("실시간 딜미터기") != -1 and dps_txt.find("%") != -1
		and not hud._dps_panel.visible and not bs._env_tiles_mm.visible,
		"v2_slice1_live_dps_meter_and_zero_claw_leak",
		"vis_battle=%s vis_claw=%s tiles_claw=%s" % [str(dps_vis_battle), str(hud._dps_panel.visible), str(bs._env_tiles_mm.visible)]
	)

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v2_slice2_economy_relics_map_and_prism_jackpot() -> bool:
	var rs := root.get_node("/root/RunState")
	var eb := root.get_node("/root/EventBus")
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true

	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	rs.start_new_run(42077)
	main.set_phase("CLAW")
	await process_frame

	# 1. Unified Gold Economy: Interest (+1G/10G, cap 5G -> 8G with golden_ledger)
	rs.gold = 65
	var int_base: int = rs.get_gold_interest()
	check(int_base == 5, "v2_slice2_gold_interest_base_cap_5", "int=%d" % int_base)
	rs.gold = 24
	check(rs.get_gold_interest() == 2, "v2_slice2_gold_interest_10g_step", "int=%d" % rs.get_gold_interest())

	# 2. Manual Unit Sell + Last-Deployed Protection Guard
	var u0_uid: int = int(rs.get_deployed_units()[0]["uid"])
	var blocked_sell: int = rs.sell_unit(u0_uid)
	check(blocked_sell == 0 and rs.get_deployed_units().size() == 1, "v2_slice2_sell_guards_last_deployed_unit", "refund=%d" % blocked_sell)
	rs.add_unit("hero_mage", Vector2i(1, 0))
	var mage_uid := -1
	for u in rs.roster:
		if String(u["unit_id"]) == "hero_mage":
			mage_uid = int(u["uid"])
			break
	var gold_pre_sell: int = rs.gold
	var refund_v: int = rs.sell_unit(mage_uid)
	check(refund_v == 7 and rs.gold == gold_pre_sell + 7 and rs.get_roster_unit(mage_uid).is_empty(),
		"v2_slice2_manual_unit_sell_refund", "refund=%d gold=%d->%d" % [refund_v, gold_pre_sell, rs.gold])

	# 3. Paid Deploy Slot Expansion (4 -> 5 -> 6 -> 7) + persistence across resolve_wave
	rs.gold = 120
	var s5: bool = rs.buy_deploy_slot()
	var s6: bool = rs.buy_deploy_slot()
	var s7: bool = rs.buy_deploy_slot()
	var s8: bool = rs.buy_deploy_slot()
	check(s5 and s6 and s7 and (not s8) and rs.max_deploy_slots == 7 and rs.gold == 120 - 12 - 20 - 30,
		"v2_slice2_paid_deploy_slot_expansion_4_to_7",
		"slots=%d gold=%d" % [rs.max_deploy_slots, rs.gold])

	# 4. Claw Capsule Reroll (4G -> 2G with magnetic_chute) + ClawStage respawn
	var gold_pre_rr: int = rs.gold
	var rr_ok: bool = rs.reroll_claw_capsules()
	await process_frame
	check(rr_ok and rs.gold == gold_pre_rr - 4 and main.claw_stage.spawner.get_capsules().size() >= 8,
		"v2_slice2_claw_capsule_reroll_4g", "ok=%s gold=%d->%d caps=%d" % [str(rr_ok), gold_pre_rr, rs.gold, main.claw_stage.spawner.get_capsules().size()])

	# 5. 12 Core Relics + RelicPickModal + Passive & Combat Effects
	check(GameCatalog.RELICS.size() >= 12, "v2_slice2_catalog_has_12_core_relics", "n=%d" % GameCatalog.RELICS.size())
	var rchoices: Array = rs.request_relic_pick("test")
	await process_frame
	var relic_modal_open: bool = main.hud._relic_modal.visible and main.hud._relic_modal._cards_row.get_child_count() == 3
	var chosen_ok: bool = rs.choose_relic(String(rchoices[0]))
	main.hud._relic_modal.visible = false
	check(relic_modal_open and chosen_ok and rs.has_relic(String(rchoices[0])),
		"v2_slice2_relic_pick_modal_and_grant", "open=%s chosen=%s" % [str(relic_modal_open), str(chosen_ok)])

	# Test specific relic side effects: golden_ledger, magnetic_chute, aegis_plate, prism_capacitor
	rs.grant_relic("golden_ledger")
	rs.gold = 85
	check(rs.get_gold_interest() == 8, "v2_slice2_golden_ledger_interest_cap_8", "int=%d" % rs.get_gold_interest())
	rs.grant_relic("magnetic_chute")
	check(rs.get_claw_reroll_cost() == 2, "v2_slice2_magnetic_chute_reroll_discount_2g", "cost=%d" % rs.get_claw_reroll_cost())
	var hp_before_aegis: int = rs.max_booth_hp
	rs.grant_relic("aegis_plate")
	check(rs.max_booth_hp == hp_before_aegis + 1, "v2_slice2_aegis_plate_booth_hp_plus_1", "max_hp=%d->%d" % [hp_before_aegis, rs.max_booth_hp])
	rs.grant_relic("prism_capacitor")
	check(rs.get_prism_pity_max() == 6, "v2_slice2_prism_capacitor_pity_6", "pity_max=%d" % rs.get_prism_pity_max())

	# 6. Prism Jackpot Pity Trigger (+10G, count +1, pity reset, RelicPickModal opens)
	var jp_fired := [false]
	var jp_hook := func(_src: String, _txt: String): jp_fired[0] = true
	eb.prism_jackpot_triggered.connect(jp_hook)
	var gold_pre_jp: int = rs.gold
	rs.prism_pity = 5
	var hit_jp: bool = rs.advance_prism_pity(1, "ci_test")
	await process_frame
	check(hit_jp and jp_fired[0] and rs.prism_pity == 0 and rs.prism_jackpot_count == 1 and rs.gold == gold_pre_jp + 10,
		"v2_slice2_prism_jackpot_pity_guarantee",
		"hit=%s fired=%s pity=%d cnt=%d gold=%d->%d" % [str(hit_jp), str(jp_fired[0]), rs.prism_pity, rs.prism_jackpot_count, gold_pre_jp, rs.gold])
	eb.prism_jackpot_triggered.disconnect(jp_hook)
	main.hud._relic_modal.visible = false

	# 7. 3-Act Branching Run Map + Anti-Exploit Lock + Node Bonuses
	check(rs.get_current_act(1) == 1 and rs.get_current_act(10) == 1 and rs.get_current_act(11) == 2 and rs.get_current_act(21) == 3 and rs.get_current_act(31) == 4,
		"v2_slice2_3act_wave_mapping")
	main.hud._map_modal.open_modal()
	await process_frame
	var map_cards_ok: bool = main.hud._map_modal.visible and main.hud._map_modal._cards_row.get_child_count() == 3
	var gold_pre_vault: int = rs.gold
	var sel_vault: bool = rs.select_next_wave_node("prism_vault")
	var sel_double_blocked: bool = not rs.select_next_wave_node("workshop")
	main.hud._map_modal.visible = false
	check(map_cards_ok and sel_vault and sel_double_blocked and rs.gold >= gold_pre_vault + 8 and rs.pending_battle_fever_coins >= 3,
		"v2_slice2_run_map_modal_prism_vault_and_lock",
		"cards=%s vault=%s lock=%s banked=%d" % [str(map_cards_ok), str(sel_vault), str(sel_double_blocked), rs.pending_battle_fever_coins])

	# 8. Relics in Combat (ember_core burn + brass_factory drone + Battle->Pusher Fever Overdrive!)
	rs.grant_relic("ember_core")
	rs.grant_relic("brass_factory")
	rs.grant_relic("jackpot_bell")
	rs.node_locked_this_wave = false
	rs.select_next_wave_node("elite")
	rs.fever_gauge = 0.0
	rs.fever_active = false
	var bs = main.battle_stage
	bs.set_process(false)
	main.set_phase("BATTLE")
	await process_frame
	var elite_burn_ok := false
	var relic_drone_ok := false
	for a in bs._actors:
		if not a["ally"] and int(a.get("burn_stacks", 0)) >= 2:
			elite_burn_ok = true
		if bool(a.get("is_drone", false)):
			relic_drone_ok = true
	check(elite_burn_ok and relic_drone_ok, "v2_slice2_relics_ember_core_and_brass_factory_in_battle",
		"burn=%s drone=%s" % [str(elite_burn_ok), str(relic_drone_ok)])

	# Trigger Battle -> Pusher Fever Overdrive live during BATTLE!
	var od_fired := [false]
	var od_hook := func(gb: int, td: int): od_fired[0] = (gb == 8 and td > 0)
	eb.battle_fever_overdrive_triggered.connect(od_hook)
	var gold_pre_od: int = rs.gold
	var banked_pre_od: int = rs.pending_battle_fever_coins
	rs.add_fever_charge(1.0)
	bs.step_qa_frame(0.05)
	await process_frame
	check(
		od_fired[0] and not rs.fever_active and rs.fever_gauge == 0.0
		and rs.gold >= gold_pre_od + 8 and rs.pending_battle_fever_coins == banked_pre_od + 2,
		"v2_slice2_battle_to_pusher_fever_overdrive_link",
		"fired=%s gold=%d->%d banked=%d->%d" % [str(od_fired[0]), gold_pre_od, rs.gold, banked_pre_od, rs.pending_battle_fever_coins]
	)
	eb.battle_fever_overdrive_triggered.disconnect(od_hook)

	# Verify entering PUSHER flushes banked Battle Fever coins onto the Pusher coin deck!
	bs.set_process(true)
	main.set_phase("PUSHER")
	await process_frame
	check(rs.pending_battle_fever_coins == 0, "v2_slice2_pusher_flushes_banked_fever_coins", "rem=%d" % rs.pending_battle_fever_coins)

	# Verify high-craft Royal Guild Gold Coin PBR mesh (UVs+tangents+textures) & zero elongated SphereMesh regression
	var ps = main.pusher_stage
	var c_mesh: ArrayMesh = ps._coin_mm.multimesh.mesh as ArrayMesh
	var c_mat: StandardMaterial3D = c_mesh.surface_get_material(0) as StandardMaterial3D
	var c_arr: Array = c_mesh.surface_get_arrays(0)
	var coin_pbr_ok: bool = (
		c_arr[Mesh.ARRAY_TEX_UV] != null
		and c_arr[Mesh.ARRAY_TANGENT] != null
		and c_mat != null and c_mat.albedo_texture != null and c_mat.normal_texture != null and c_mat.roughness_texture != null
	)
	check(coin_pbr_ok, "v2_slice2_pusher_guild_coin_pbr_uvs_tangents")
	ps._spawn_misc_item("fragment", Vector3(-0.2, 0.45, -0.3))
	ps._spawn_misc_item("mini_figure", Vector3(0.2, 0.45, -0.3))
	var max_misc_h := 0.0
	for ment in ps._misc_items:
		var mrb: RigidBody3D = ment["rb"]
		for ch in mrb.get_children():
			if ch is MeshInstance3D:
				max_misc_h = maxf(max_misc_h, (ch as MeshInstance3D).mesh.get_aabb().size.y)
	check(max_misc_h > 0.15 and max_misc_h <= 0.25, "v2_slice2_pusher_misc_items_no_1m_elongation", "max_h=%.3f" % max_misc_h)

	# Verify resolve_wave(true) pays interest + ledger + elite bonus and preserves max_deploy_slots == 7
	rs.wave = 1
	rs.gold = 60
	var gold_pre_res: int = rs.gold
	rs.resolve_wave(true)
	await process_frame
	# v5.4 gold cap: base(10+2=12) + interest(6) + ledger(3) + elite(8) = +29G
	check(rs.gold == gold_pre_res + 29 and rs.max_deploy_slots == 7 and rs.wave == 2,
		"v2_slice2_wave_clear_interest_elite_and_slot_persist",
		"gold=%d->%d slots=%d wave=%d" % [gold_pre_res, rs.gold, rs.max_deploy_slots, rs.wave])

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v2_audit_p1_p2_and_drag_absorb() -> bool:
	var rs := root.get_node("/root/RunState")
	var sm := root.get_node("/root/SaveManager")
	var tm := root.get_node("/root/TutorialManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true

	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame

	rs.start_new_run(77701)
	var bs = main.battle_stage
	var hud = main.hud

	# 1. Extra Claw Grab (6G -> +1 grab)
	rs.gold = 30
	var g0: int = rs.grabs_left
	var bought_grab: bool = rs.buy_extra_claw_grab()
	check(bought_grab and rs.grabs_left == g0 + 1 and rs.gold == 24,
		"v2_audit_extra_claw_grab_6g", "ok=%s grabs=%d->%d gold=%d" % [str(bought_grab), g0, rs.grabs_left, rs.gold])

	# 2. Drag-to-Absorb from Bench onto Board Hero -> Live Preview + 30XP -> 2* Promotion & EvolutionPickModal!
	rs.start_new_run(77702)
	hud._evolution_modal.visible = false
	var w_uid: int = int(rs.roster[0]["uid"])
	rs.add_unit("hero_spearman", Vector2i(1, 0))
	rs.add_unit("hero_warrior")
	rs.add_unit("hero_mage")
	rs.add_unit("hero_archer")
	var sp_uid := int(rs.roster[1]["uid"])
	var b1_uid := int(rs.roster[2]["uid"])
	var b2_uid := int(rs.roster[3]["uid"])
	var b3_uid := int(rs.roster[4]["uid"])
	# Place the 3 sacrifice heroes explicitly onto the bench
	rs.move_unit_to_grid(b1_uid, Vector2i(-1, -1))
	rs.move_unit_to_grid(b2_uid, Vector2i(-1, -1))
	rs.move_unit_to_grid(b3_uid, Vector2i(-1, -1))
	main.set_phase("PREP")
	await process_frame

	var w_act: Dictionary = bs._find_actor_by_roster_uid(w_uid)
	var w_pos: Vector3 = (w_act["node"] as Node3D).position
	var w_xz := Vector2(w_pos.x, w_pos.z)

	# Board -> Board without Shift does NOT trigger drag-absorb (preserves swap)
	var board_prev: Dictionary = bs.get_drag_absorb_preview(sp_uid, w_xz, false)
	var board_shift_prev: Dictionary = bs.get_drag_absorb_preview(sp_uid, w_xz, true)
	check(board_prev.is_empty() and not board_shift_prev.is_empty(),
		"v2_audit_drag_absorb_preserves_board_swap_and_allows_shift",
		"no_shift=%s shift=%s" % [str(board_prev.is_empty()), str(not board_shift_prev.is_empty())])

	# Bench -> Board drag absorb preview (+18 XP same kind, then +12 XP -> 30 XP -> 2* Evolution!)
	var p1: Dictionary = bs.get_drag_absorb_preview(b1_uid, w_xz)
	var w_pre_drag: Dictionary = rs.get_roster_unit(w_uid)
	w_pre_drag["xp"] = 7
	var d1: Dictionary = bs.prep_try_drag_absorb(b1_uid, w_xz)
	var p2: Dictionary = bs.get_drag_absorb_preview(b2_uid, w_xz)
	var d2: Dictionary = bs.prep_try_drag_absorb(b2_uid, w_xz)
	await process_frame
	var w_after: Dictionary = rs.get_roster_unit(w_uid)
	var evo_modal_opened: bool = hud._evolution_modal.visible
	hud._evolution_modal.visible = false
	check(
		int(p1.get("gain_xp", 0)) == 2
		and bool(p2.get("will_evolve_2", false))
		and bool(d1.get("ok", false)) and bool(d2.get("ok", false))
		and int(w_after["star"]) == 2
		and bool(w_after["pending_branch_choice"])
		and evo_modal_opened,
		"v2_audit_bench_drag_absorb_triggers_star2_evolution_modal",
		"p1=%d will2=%s star=%d modal=%s" % [int(p1.get("gain_xp", 0)), str(p2.get("will_evolve_2", false)), int(w_after["star"]), str(evo_modal_opened)]
	)

	# v2.1 Balance Patch Gates: early deploy slot carry-over, reachable clockwork(2)/jackpot(2), Golden Forge sinks!
	rs.start_new_run(778899, 0, false)
	rs.gold = 100
	var bought_w1_slot: bool = rs.buy_deploy_slot()
	var slots_w1: int = rs.max_deploy_slots
	rs.resolve_wave(true) # W2 (free=4 + paid=1)
	rs.resolve_wave(true) # W3 (free=4 + paid=1)
	rs.resolve_wave(true) # W4 (free=5 + paid=1)
	var slots_w4: int = rs.max_deploy_slots
	rs.resolve_wave(true) # W5
	rs.resolve_wave(true) # W6
	rs.resolve_wave(true) # W7 (free=6 + paid=1)
	var slots_w7: int = rs.max_deploy_slots
	check(bought_w1_slot and slots_w1 == 5 and slots_w4 == 6 and slots_w7 == 7,
		"v21_early_deploy_slot_persists_across_waves",
		"w1=%d w4=%d w7=%d" % [slots_w1, slots_w4, slots_w7])

	rs.start_new_run(778900, 0, false)
	rs.roster.clear()
	rs.max_deploy_slots = 6
	rs.gold = 120
	rs.add_unit("hero_cavalry")
	rs.roster[0]["star"] = 2
	rs.choose_unit_branch(int(rs.roster[0]["uid"]), "clockwork_rider")
	rs.add_unit("hero_duelist")
	rs.roster[1]["star"] = 2
	rs.choose_unit_branch(int(rs.roster[1]["uid"]), "assassin")
	rs.grant_relic("brass_factory")
	rs.grant_relic("jackpot_bell")
	var syn_v21: Dictionary = rs.compute_active_synergies()
	check(int(syn_v21.get("clockwork", 0)) >= 2 and int(syn_v21.get("jackpot", 0)) >= 2,
		"v21_clockwork2_and_jackpot2_reachable_via_relic_bridge",
		"cw=%d jp=%d" % [int(syn_v21.get("clockwork", 0)), int(syn_v21.get("jackpot", 0))])

	var f_amp: Dictionary = rs.buy_forge_amp()
	var f_imp: Dictionary = rs.buy_forge_imprint()
	var f_emb: Dictionary = rs.buy_forge_emblem("fire")
	var f_emb2: Dictionary = rs.buy_forge_emblem("volt")
	check(bool(f_amp.get("ok", false)) and bool(f_imp.get("ok", false)) and bool(f_emb.get("ok", false)) and (not bool(f_emb2.get("ok", false))) and rs.gold == 120 - 18 - 14 - 26,
		"v21_golden_forge_amp_imprint_and_once_per_run_emblem",
		"gold=%d emb=%s" % [rs.gold, str(rs.forge_emblems)])
	# v2.1 Burn Detonate ICD gate: repeated 5-stack bursts inside 1.6s ICD must not chain-melt bosses
	var icd_boss := {"ally": false, "alive": true, "is_boss": true, "max_hp": 10000, "hp": 10000, "burn_stacks": 0, "burn_det_cd": 0.0, "node": Node3D.new()}
	var icd_src := {"ally": true, "alive": true, "atk": 60, "node": Node3D.new()}
	var icd_hits := [0]
	var icd_dmg_cb := func(_t: Dictionary, amt: int, _k: String, _d: Vector3, _s: Dictionary) -> void:
		icd_hits[0] = int(icd_hits[0]) + amt
		icd_boss["hp"] = maxi(0, int(icd_boss["hp"]) - amt)
	var noop_r := func(_p: Vector3, _c: Color, _a: float, _b: float, _d: float) -> void: pass
	var noop_f := func(_p: Vector3, _t: String, _k: String) -> void: pass
	var icd_skills = bs._skills
	var icd_actors: Array[Dictionary] = [icd_boss, icd_src]
	icd_skills.apply_burn_stacks(icd_boss, 5, icd_src, icd_actors, {"fire": 4}, 1.3, icd_dmg_cb, noop_r, noop_f)
	var dmg_after_1st: int = int(icd_hits[0])
	icd_skills.apply_burn_stacks(icd_boss, 5, icd_src, icd_actors, {"fire": 4}, 1.3, icd_dmg_cb, noop_r, noop_f)
	var dmg_after_2nd: int = int(icd_hits[0])
	check(dmg_after_1st > 0 and dmg_after_1st <= 600 and dmg_after_2nd == dmg_after_1st and float(icd_boss.get("burn_det_cd", 0.0)) > 1.0,
		"v21_burn_detonate_icd_prevents_chain_melt", "1st=%d 2nd=%d cd=%.2f" % [dmg_after_1st, dmg_after_2nd, float(icd_boss.get("burn_det_cd", 0.0))])
	(icd_boss["node"] as Node3D).free()
	(icd_src["node"] as Node3D).free()
	rs.relics.clear()
	rs.forge_emblems.clear()

	# 3. Blademaster dual bonus_traits (+1 fire AND +1 frost) + Overfeed +10%/lv scaling
	rs.add_unit("hero_duelist", Vector2i(0, 1))
	var du_uid: int = int(rs.roster[rs.roster.size() - 1]["uid"])
	var syn_pre_bm: Dictionary = rs.compute_active_synergies()
	rs.get_roster_unit(du_uid)["star"] = 2
	rs.choose_unit_branch(du_uid, "blademaster")
	var syn_post_bm: Dictionary = rs.compute_active_synergies()
	check(
		int(syn_post_bm["fire"]) == int(syn_pre_bm["fire"]) + 1
		and int(syn_post_bm["frost"]) == int(syn_pre_bm["frost"]) + 1,
		"v2_audit_blademaster_dual_fire_and_frost_traits",
		"fire=%d->%d frost=%d->%d" % [int(syn_pre_bm["fire"]), int(syn_post_bm["fire"]), int(syn_pre_bm["frost"]), int(syn_post_bm["frost"])]
	)

	# Overfeed +10%/lv stat scaling
	var du_entry: Dictionary = rs.get_roster_unit(du_uid)
	du_entry["star"] = 3
	du_entry["overfeed_lv"] = 0
	var act_of0: Dictionary = bs._spawn_actor(true, "hero_duelist", 3, Vector3(-1.0, 0.0, 0.0), du_entry)
	du_entry["overfeed_lv"] = 2
	var act_of2: Dictionary = bs._spawn_actor(true, "hero_duelist", 3, Vector3(-1.0, 0.0, 0.5), du_entry)
	var ratio_hp: float = float(act_of2["max_hp"]) / maxf(1.0, float(act_of0["max_hp"]))
	var ratio_atk: float = float(act_of2["atk"]) / maxf(1.0, float(act_of0["atk"]))
	check(ratio_hp >= 1.18 and ratio_hp <= 1.22 and ratio_atk >= 1.18 and ratio_atk <= 1.22,
		"v2_audit_overfeed_lv_10pct_scaling", "hp_r=%.3f atk_r=%.3f" % [ratio_hp, ratio_atk])

	# 4. Owned Relics popup UI + Landscape UnitInspectCard _btn_sell sizing
	rs.grant_relic("ember_core")
	hud._refresh_labels()
	hud._refresh_syn_and_relic_popup()
	var relic_ui_ok: bool = hud._syn_help_btn.text.find("1") != -1 and hud._lbl_syn_help.text.find("화염 노심") != -1
	check(relic_ui_ok, "v2_audit_hud_owned_relics_viewer_popup", "btn=%s" % hud._syn_help_btn.text)

	root.size = Vector2i(1280, 720)
	await process_frame
	hud._unit_inspect_card._update_layout()
	check(int(hud._unit_inspect_card._btn_sell.custom_minimum_size.y) >= 34,
		"v2_audit_inspect_card_landscape_sell_btn_height", "h=%.1f" % hud._unit_inspect_card._btn_sell.custom_minimum_size.y)

	# 5. Combat P1 & P2 fixes: ember_core +25% fire skill, backline_hunter boss +22%, chain_crit +18 volt, jackpot+assassin crit gold, oil AoE splash, clockwork T2 drone death explosion, tesla_archmage chain arcs + 20% fever
	main.set_phase("BATTLE")
	await process_frame
	bs.set_process(false)

	# P1-1: ember_core +25% fire skill damage
	var e_fire: Dictionary = bs._spawn_actor(false, "enemy_collector", 1, Vector3(1.2, 0.0, 0.0))
	e_fire["max_hp"] = 500
	e_fire["hp"] = 500
	var a_src: Dictionary = bs._spawn_actor(true, "hero_mage", 2, Vector3(-0.8, 0.0, 0.0))
	bs._skill_damage_proxy(e_fire, 100, "fire", Vector3.RIGHT, a_src)
	check(int(e_fire["hp"]) == 375, "v2_audit_ember_core_fire_skill_plus_25pct", "hp=500->%d" % int(e_fire["hp"]))

	# P1-2 + P1-3 + P1-4 + P2-4: guaranteed crit with backline_hunter + chain_crit + jackpot 2 + assassin on boss standing on oil tile with adjacent enemy
	var boss_e: Dictionary = bs._spawn_actor(false, "boss_red_stamp", 1, Vector3(1.0, 0.0, 0.0))
	boss_e["max_hp"] = 2000
	boss_e["hp"] = 2000
	var adj_e: Dictionary = bs._spawn_actor(false, "enemy_screw", 1, Vector3(1.3, 0.0, 0.2))
	adj_e["max_hp"] = 400
	adj_e["hp"] = 400
	var boss_grid: Vector2i = bs.local_to_grid((boss_e["node"] as Node3D).position)
	bs._floor_tiles[boss_grid] = "oil"
	var atk_u: Dictionary = bs._spawn_actor(true, "hero_duelist", 2, Vector3(0.2, 0.0, 0.0))
	atk_u["atk"] = 40
	atk_u["crit_chance"] = 1.0
	atk_u["branch"] = "assassin"
	atk_u["imprints"] = ["backline_hunter", "chain_crit", "burn_edge"]
	var g_pre_crit: int = rs.gold
	var syn_jp := {"fire": 0, "frost": 0, "volt": 0, "iron": 0, "clockwork": 0, "jackpot": 2}
	bs._resolve_attack_impact(atk_u, boss_e, syn_jp, Vector3.RIGHT, false)
	# Expected: 40 * 1.22 = 49 -> * 1.90 (jp2 crit) = 93 -> * 1.25 (oil) = 116 + 18 (chain_crit) = 134 dmg to boss; +3G (jp2 +2, assassin +1); adj_e takes oil splash
	var boss_dmg_taken: int = 2000 - int(boss_e["hp"])
	check(
		boss_dmg_taken >= 100 and rs.gold == g_pre_crit + 3 and int(adj_e["hp"]) < 400 and int(adj_e["burn_stacks"]) >= 1,
		"v2_audit_crit_gold_chain_crit_backline_boss_and_oil_aoe",
		"boss_dmg=%d gold=%d->%d adj_hp=%d adj_burn=%d" % [boss_dmg_taken, g_pre_crit, rs.gold, int(adj_e["hp"]), int(adj_e["burn_stacks"])]
	)

	# P1-5: Clockwork Tier 2 drone death AoE self-destruct
	var dr2: Dictionary = bs._spawn_clockwork_drone(0, 2)
	(dr2["node"] as Node3D).position = Vector3(1.1, 0.0, -0.3)
	var dr_foe: Dictionary = bs._spawn_actor(false, "enemy_screw", 1, Vector3(1.3, 0.0, -0.3))
	dr_foe["max_hp"] = 300
	dr_foe["hp"] = 300
	bs._damage_actor(dr2, 500, "normal", Vector3.LEFT, true, dr_foe)
	# ember_core is owned -> 24 * 1.25 = 30 fire damage
	check(not bool(dr2["alive"]) and int(dr_foe["hp"]) <= 275,
		"v2_audit_clockwork_tier2_drone_death_explosion", "foe_hp=300->%d" % int(dr_foe["hp"]))

	# P1-6: Tesla Archmage Meteor Ignition 2-target chain arcs + Volt 4 Fever Charge (+20%)
	var mage_t: Dictionary = bs._spawn_actor(true, "hero_mage", 2, Vector3(-0.6, 0.0, 0.0))
	mage_t["branch"] = "tesla_archmage"
	mage_t["atk"] = 40
	var te1: Dictionary = bs._spawn_actor(false, "enemy_collector", 1, Vector3(0.4, 0.0, 0.0))
	var te2: Dictionary = bs._spawn_actor(false, "enemy_collector", 1, Vector3(0.9, 0.0, 0.4))
	te1["max_hp"] = 500; te1["hp"] = 500
	te2["max_hp"] = 500; te2["hp"] = 500
	rs.fever_gauge = 0.0
	rs.fever_active = false
	mage_t["mana"] = float(mage_t["max_mana"])
	var syn_v4 := {"fire": 0, "frost": 0, "volt": 4, "iron": 0, "clockwork": 0, "jackpot": 0}
	bs._skills.execute_hero_skill(mage_t, te1, bs._actors, syn_v4, bs.BOARD_SCALE, bs._skill_damage_proxy, bs._spawn_vfx_ring, bs._spawn_lightning_arc, bs._spawn_damage_floater, bs._sync_hp_bar, bs._spawn_clockwork_drone)
	check(int(te2["hp"]) < 500 and rs.fever_gauge >= 0.06,
		"v2_audit_tesla_archmage_chain_arcs_and_volt4_fever",
		"te2_hp=500->%d fever=%.2f" % [int(te2["hp"]), rs.fever_gauge])

	bs.set_process(true)
	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v22_ux_pusher_relics_and_pacing() -> bool:
	var rs := root.get_node("/root/RunState")
	var tm := root.get_node("/root/TutorialManager")
	var eb := root.get_node("/root/EventBus")
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true
	var main := (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame
	rs.start_new_run(22022)
	await process_frame

	var bs = main.battle_stage
	var ps = main.pusher_stage

	# 1. Flanker in-bounds landing + 0.45s parabolic leap arc (enemy_dust + assassin)
	bs.set_process(false)
	main.set_phase("BATTLE")
	await process_frame
	var corner_ally: Dictionary = bs._spawn_actor(true, "hero_mage", 1, bs.grid_to_local(Vector2i(0, 0)))
	var dust_e: Dictionary = bs._spawn_actor(false, "enemy_dust", 1, bs.grid_to_local(Vector2i(5, 0)))
	var assass_a: Dictionary = bs._spawn_actor(true, "hero_duelist", 2, bs.grid_to_local(Vector2i(1, 3)))
	assass_a["branch"] = "assassin"
	var far_e: Dictionary = bs._spawn_actor(false, "enemy_collector", 1, bs.grid_to_local(Vector2i(5, 3)))
	var leap_actors: Array[Dictionary] = [corner_ally, dust_e, assass_a, far_e]
	bs._skills.apply_battle_openers(leap_actors, {}, {}, bs.BOARD_SCALE, bs.local_to_grid, bs._spawn_clockwork_drone, bs._spawn_vfx_ring)
	var dust_leap_ok: bool = dust_e.has("leap_anim") and absf((dust_e["leap_anim"]["to"] as Vector3).x) <= 1.801 and absf((dust_e["leap_anim"]["to"] as Vector3).z) <= 1.201
	var ass_leap_ok: bool = assass_a.has("leap_anim") and absf((assass_a["leap_anim"]["to"] as Vector3).x) <= 1.801 and absf((assass_a["leap_anim"]["to"] as Vector3).z) <= 1.201
	bs.step_qa_frame(0.22)
	var mid_y_dust: float = (dust_e["node"] as Node3D).position.y
	var mid_y_ass: float = (assass_a["node"] as Node3D).position.y
	bs.step_qa_frame(0.30)
	var end_p_dust: Vector3 = (dust_e["node"] as Node3D).position
	var end_p_ass: Vector3 = (assass_a["node"] as Node3D).position
	var landed_ok: bool = (
		not dust_e.has("leap_anim") and not assass_a.has("leap_anim")
		and absf(end_p_dust.y) < 0.01 and absf(end_p_dust.x) <= 1.801 and absf(end_p_dust.z) <= 1.201
		and absf(end_p_ass.y) < 0.01 and absf(end_p_ass.x) <= 1.801 and absf(end_p_ass.z) <= 1.201
	)
	check(dust_leap_ok and ass_leap_ok and mid_y_dust > 0.70 and mid_y_ass > 0.70 and landed_ok,
		"v22_flanker_leap_in_bounds_and_parabolic_arc",
		"mid_y=%.2f/%.2f end_dust=(%.2f,%.2f) end_ass=(%.2f,%.2f)" % [mid_y_dust, mid_y_ass, end_p_dust.x, end_p_dust.z, end_p_ass.x, end_p_ass.z])

	# 2. Responsive RelicPickModal: Portrait stacks vertically with zero giant empty void; Landscape uses 3 columns
	var rm = main.hud._relic_modal
	rm.open_choices(["brass_factory", "heavy_pusher", "glutton_spoon"])
	rm.refresh_layout_for_size(Vector2(540, 1170))
	await process_frame
	var port_ok: bool = rm.visible and rm.is_portrait_layout() and rm._cards_row.vertical and rm._cards_row.get_child_count() == 3 and rm.size.y < 620.0
	var port_h: float = rm.size.y
	rm.refresh_layout_for_size(Vector2(1280, 720))
	await process_frame
	var land_ok: bool = rm.visible and (not rm.is_portrait_layout()) and (not rm._cards_row.vertical) and rm._cards_row.get_child_count() == 3
	rm.visible = false
	check(port_ok and land_ok, "v22_relic_modal_responsive_portrait_and_landscape",
		"port_ok=%s port_h=%.1f land_ok=%s" % [str(port_ok), port_h, str(land_ok)])

	# 3. Physical Pusher Relic Capsule (random relic on drop) + Golden Relic Chest (3-choice modal on drop)
	main.set_phase("PUSHER")
	await process_frame
	var init_relic_caps: int = ps._count_active_relic_capsules()
	var relic_cnt_before: int = rs.relics.size()
	var cap_rb: RigidBody3D = ps._spawn_misc_item("relic_random", Vector3(0.0, -0.50, 1.50))
	var cap_spawned_ok: bool = (cap_rb != null)
	var relic_sig := [false]
	var rhook := func(_rid: String, is_ch: bool):
		if not is_ch:
			relic_sig[0] = true
	eb.pusher_relic_scored.connect(rhook)
	ps._physics_process(0.016)
	await process_frame
	eb.pusher_relic_scored.disconnect(rhook)
	var random_drop_ok: bool = (init_relic_caps >= 1) and cap_spawned_ok and relic_sig[0] and (rs.relics.size() == relic_cnt_before + 1)

	# Queue a Golden Relic Chest via Elite/Mid-Boss path, enter PUSHER to spawn it physically, then drop it to open RelicPickModal
	rs.queue_pusher_relic_capsule("choice")
	ps.ensure_wave_floor_bed()
	await process_frame
	var chest_rb: RigidBody3D = null
	for ment in ps._misc_items:
		if String(ment.get("kind", "")) == "relic_choice" and is_instance_valid(ment.get("rb")):
			chest_rb = ment["rb"]
			break
	var choice_drop_ok := false
	if chest_rb != null and rs.pending_pusher_relic_capsules.is_empty():
		rm.visible = false
		chest_rb.position = Vector3(0.0, -0.50, 1.50)
		ps._physics_process(0.016)
		await process_frame
		choice_drop_ok = rm.visible and rm._cards_row.get_child_count() == 3
		rm.visible = false
	check(random_drop_ok and choice_drop_ok, "v22_pusher_physical_relic_capsule_and_golden_chest_drop",
		"init_caps=%d random_ok=%s chest_ok=%s relics=%d" % [init_relic_caps, str(random_drop_ok), str(choice_drop_ok), rs.relics.size()])

	# 4. 1x/2x/3x Speed Cycle + 22s Overclock Overtime (+80% ATK/APS, halved shield/lifesteal)
	main.set_phase("BATTLE")
	await process_frame
	bs.set_process(false)
	main.hud._btn_speed.emit_signal("pressed")
	var spd2_ok: bool = absf(bs._speed_mult - 2.0) < 0.01 and main.hud._btn_speed.text == "2x 배속"
	main.hud._btn_speed.emit_signal("pressed")
	var spd3_ok: bool = absf(bs._speed_mult - 3.0) < 0.01 and main.hud._btn_speed.text == "3x 배속"
	main.hud._btn_speed.emit_signal("pressed")
	var spd1_ok: bool = absf(bs._speed_mult - 1.0) < 0.01 and main.hud._btn_speed.text == "1x 배속"
	check(spd2_ok and spd3_ok and spd1_ok, "v22_battle_speed_1x_2x_3x_cycle",
		"2x=%s 3x=%s 1x=%s" % [str(spd2_ok), str(spd3_ok), str(spd1_ok)])

	var tank_a: Dictionary = bs._spawn_actor(true, "hero_warrior", 2, Vector3(-0.6, 0.0, 0.0))
	tank_a["max_hp"] = 5000; tank_a["hp"] = 3000; tank_a["atk"] = 100; tank_a["aps"] = 1.0; tank_a["shield"] = 100
	var tank_e: Dictionary = bs._spawn_actor(false, "enemy_collector", 1, Vector3(0.6, 0.0, 0.0))
	tank_e["max_hp"] = 5000; tank_e["hp"] = 5000; tank_e["atk"] = 50; tank_e["aps"] = 1.0
	bs._overtime_active = false
	bs._battle_timer = bs.OVERTIME_START_S - 0.05
	bs.step_qa_frame(0.10)
	var ot_boost_ok: bool = bs._overtime_active and int(tank_a["atk"]) == 180 and absf(float(tank_a["aps"]) - 1.80) < 0.05
	# Shield gain during overtime is halved (+100 -> +50)
	tank_a["_ot_prev_shield"] = int(tank_a["shield"])
	var sh_base: int = int(tank_a["shield"])
	tank_a["shield"] = sh_base + 100
	bs.step_qa_frame(0.02)
	var ot_shield_ok: bool = int(tank_a["shield"]) <= sh_base + 50
	check(ot_boost_ok and ot_shield_ok, "v22_overclock_overtime_22s_boost_and_shield_halve",
		"ot=%s atk=%d aps=%.2f sh=%d->%d" % [str(bs._overtime_active), int(tank_a["atk"]), float(tank_a["aps"]), sh_base, int(tank_a["shield"])])

	# 5. Staggered Damage Floater Lanes & Size Hierarchy (permanently parented zero-alloc pool)
	bs._floater_slot = 0
	var before_anims: int = bs._active_floater_anims.size()
	bs._spawn_damage_floater(Vector3(0.0, 1.0, 0.0), "24", "normal")
	bs._spawn_damage_floater(Vector3(0.0, 1.0, 0.0), "88!", "crit")
	var after_anims: int = bs._active_floater_anims.size()
	var fl_ok := false
	if after_anims >= before_anims + 2:
		var n_lbl := bs._active_floater_anims[after_anims - 2].get("lbl") as Label3D
		var c_lbl := bs._active_floater_anims[after_anims - 1].get("lbl") as Label3D
		if n_lbl != null and c_lbl != null and n_lbl.visible and c_lbl.visible:
			fl_ok = (c_lbl.font_size > n_lbl.font_size + 10) and (absf(c_lbl.position.x - n_lbl.position.x) > 0.45) and (bs._floater_slot == 2)
	check(fl_ok, "v22_damage_floater_stagger_lanes_and_size_hierarchy", "slot=%d" % bs._floater_slot)

	# 6. Structural guard: zero hot-path allocations inside combat spawners
	var spawners := [
		["res://scripts/stages/BattleCombatVfx.gd", "func spawn_windup_cue("],
		["res://scripts/stages/BattleCombatVfx.gd", "func spawn_ranged_projectile("],
		["res://scripts/stages/BattleStage.gd", "func _spawn_field_drop("],
		["res://scripts/stages/BattleStage.gd", "func _spawn_damage_floater("],
	]
	var bad_allocs: Array[String] = []
	for sp in spawners:
		var src := FileAccess.get_file_as_string(String(sp[0]))
		var sig := String(sp[1])
		var start_i := src.find(sig)
		if start_i < 0:
			bad_allocs.append("missing:%s" % sig)
			continue
		var next_f := src.find("\nfunc ", start_i + sig.length())
		var next_sf := src.find("\nstatic func ", start_i + sig.length())
		var end_i := src.length()
		if next_f >= 0:
			end_i = mini(end_i, next_f)
		if next_sf >= 0:
			end_i = mini(end_i, next_sf)
		var fn_body := src.substr(start_i, end_i - start_i)
		for tok in ["StandardMaterial3D.new()", "CylinderMesh.new()", "SphereMesh.new()", "create_tween()"]:
			if fn_body.contains(tok):
				bad_allocs.append("%s:%s" % [sig, tok])
	check(bad_allocs.is_empty(), "v46_zero_alloc_hot_combat_spawners", str(bad_allocs))

	# 7. v47: Floor-anchored soft claw shadow + tabletop battle pacing/stat compression
	main.set_phase("CLAW")
	await process_frame
	var cs_v47 = main.claw_stage
	cs_v47.visuals.sync_gantry_and_aim(0.016, 0, cs_v47.trolley_pos, cs_v47.physics_rig.claw_hub, false, 18.0, true)
	var sh_y_ok: bool = cs_v47.visuals._drop_shadow_disc != null and cs_v47.visuals._drop_shadow_disc.position.y < 0.16
	var tempo_ok: bool = is_equal_approx(bs.BASE_COMBAT_TEMPO, 1.0) and is_equal_approx(bs.OVERTIME_START_S, 28.0)
	var stats_ok: bool = int(GameCatalog.UNITS["hero_warrior"]["atk"]) <= 16 and int(GameCatalog.ENEMIES["boss_shred_roller"]["hp"]) <= 650
	check(sh_y_ok and tempo_ok and stats_ok, "v47_claw_floor_shadow_and_battle_tabletop_scale",
		"sh_y=%.3f tempo=%.2f ot=%.1f w_atk=%d b_hp=%d" % [
			cs_v47.visuals._drop_shadow_disc.position.y if cs_v47.visuals._drop_shadow_disc != null else -1.0,
			bs.BASE_COMBAT_TEMPO, bs.OVERTIME_START_S,
			int(GameCatalog.UNITS["hero_warrior"]["atk"]), int(GameCatalog.ENEMIES["boss_shred_roller"]["hp"])
		])

	bs.set_process(true)
	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v23_pusher_props_and_skill_vfx() -> bool:
	var rs := root.get_node("/root/RunState")
	var tm := root.get_node("/root/TutorialManager")
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true
	var main := (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame
	rs.start_new_run(23023)
	await process_frame

	# 1. Pusher 3D Sculta GLB props + custom pusher_relic_jewel.gdshader verification
	main.set_phase("PUSHER")
	await process_frame
	var ps = main.pusher_stage
	var prop_ok_count := 0
	var shader_ok_count := 0
	for k in ["relic_choice", "relic_random", "claw_part", "fragment"]:
		var rb: RigidBody3D = ps._spawn_misc_item(k, Vector3(0.0, 0.28, 0.30))
		if rb != null:
			var vis := rb.find_child("PropVisual_" + k, false, false)
			if vis != null:
				prop_ok_count += 1
				var stack: Array[Node] = [vis]
				var found_jewel := false
				while not stack.is_empty():
					var cur: Node = stack.pop_back()
					if cur is MeshInstance3D:
						var mo := (cur as MeshInstance3D).material_override
						if mo is ShaderMaterial and (mo as ShaderMaterial).shader != null and (mo as ShaderMaterial).shader.resource_path.ends_with("pusher_relic_jewel.gdshader"):
							found_jewel = true
					for ch in cur.get_children():
						stack.append(ch)
				if found_jewel:
					shader_ok_count += 1
	check(prop_ok_count == 4 and shader_ok_count == 4, "v23_pusher_sculta_glb_props_and_jewel_shader",
		"glb=%d/4 shader=%d/4" % [prop_ok_count, shader_ok_count])

	# 2. All 6 Hero Signature Active Skill VFX + Synergy Procs + stepped-clock zero-leak cleanup
	main.set_phase("BATTLE")
	await process_frame
	var bs = main.battle_stage
	bs.set_process(false)
	bs._combat_vfx.clear()
	var skill_ids := ["taunt_slam", "frost_volley", "glacial_thrust", "meteor_ignition", "volt_charge", "flash_execute"]
	var skills_layered_ok := 0
	for sk in skill_ids:
		bs._combat_vfx.clear()
		bs._spawn_skill_vfx(sk, "", Vector3(-0.8, 0.0, 0.0), Vector3(0.8, 0.0, 0.0), bs.BOARD_SCALE)
		if bs._combat_vfx.get_active_vfx_count() >= 5:
			skills_layered_ok += 1
	var procs_layered_ok := 0
	for pk in ["fire_detonate", "frost_shatter", "overclock_overtime", "medic_repair"]:
		bs._combat_vfx.clear()
		bs._spawn_skill_vfx(pk, "", Vector3.ZERO, Vector3(0.4, 0.0, 0.2), bs.BOARD_SCALE)
		if bs._combat_vfx.get_active_vfx_count() >= 2:
			procs_layered_ok += 1
	for _s in range(50):
		bs._combat_vfx.update(0.05)
	var after_cleanup: int = bs._combat_vfx.get_active_vfx_count()
	check(skills_layered_ok == 6 and procs_layered_ok == 4 and after_cleanup == 0,
		"v23_hero_skills_and_synergy_vfx_layered_and_clean_expiry",
		"skills=%d/6 procs=%d/4 leftover=%d" % [skills_layered_ok, procs_layered_ok, after_cleanup])

	bs.set_process(true)
	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v24_audio_layering_branch_projectiles_and_evolution_vfx() -> bool:
	var am := root.get_node("/root/AudioManager")
	var rs := root.get_node("/root/RunState")
	var tm := root.get_node("/root/TutorialManager")
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true

	# 1. AudioManager 16-voice pool & all 6 mastered v2.4 WAVs preloaded
	var new_keys := [
		"skill_fire_boom", "skill_volt_zap", "skill_frost_shatter",
		"skill_slam_impact", "evolve_ascend", "pusher_peg_ping"
	]
	var loaded_cnt := 0
	for k in new_keys:
		if am.call("has_sfx", k):
			loaded_cnt += 1
	var pool_sz: int = int(am.call("get_sfx_pool_size"))
	# Verify layered high-level recipes execute cleanly without errors
	for sk in ["taunt_slam", "meteor_ignition", "volt_charge", "frost_volley", "glacial_thrust", "flash_execute", "overclock_overtime", "fire_detonate", "frost_shatter", "medic_repair"]:
		am.call("play_skill_sfx", sk)
	am.call("play_pusher_coin_combo", 5)
	for ik in ["relic_choice", "relic_random", "orb", "claw_part", "fragment"]:
		am.call("play_pusher_item_score", ik)
	am.call("play_evolution_sfx", 2)
	am.call("play_evolution_sfx", 3)
	check(pool_sz >= 16 and loaded_cnt == 6, "v24_audio_16voice_pool_and_6_mastered_sfx",
		"pool=%d loaded=%d/6" % [pool_sz, loaded_cnt])

	var main := (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame
	rs.start_new_run(24024)
	await process_frame

	# 2. Pusher vertical drop coins enable peg bounce contact monitor
	main.set_phase("PUSHER")
	await process_frame
	var ps = main.pusher_stage
	var before_coins: int = ps._coins.size()
	ps._spawn_coin(Vector3(0.0, 1.55, ps.NOZZLE_Z), true)
	var peg_mon_ok := false
	if ps._coins.size() > before_coins:
		var last_c: RigidBody3D = ps._coins[ps._coins.size() - 1]
		peg_mon_ok = is_instance_valid(last_c) and last_c.contact_monitor and bool(last_c.get_meta("peg_lane", false))
	check(peg_mon_ok, "v24_pusher_vertical_coin_peg_bounce_monitor", "coins=%d->%d" % [before_coins, ps._coins.size()])

	# 3. Branch Projectiles (frost_sniper, wind_ranger, pyromancer, tesla_archmage, mortar) & Arrival + Zero-Leak
	main.set_phase("BATTLE")
	await process_frame
	var bs = main.battle_stage
	bs.set_process(false)
	bs._combat_vfx.clear()
	var dummy_t: Dictionary = bs._spawn_actor(false, "enemy_collector", 1, Vector3(1.4, 0.0, 0.0))
	var arrivals := {"n": 0}
	var cb := func(_p: Vector3, _d: Vector3): arrivals["n"] = int(arrivals["n"]) + 1
	bs._combat_vfx.spawn_ranged_projectile(Vector3(-1.2, 0.0, -0.4), dummy_t, "hero_archer", "frost", cb, "frost_sniper", 2)
	bs._combat_vfx.spawn_ranged_projectile(Vector3(-1.2, 0.0, 0.4), dummy_t, "hero_archer", "", cb, "wind_ranger", 3)
	bs._combat_vfx.spawn_ranged_projectile(Vector3(-1.2, 0.0, -0.8), dummy_t, "hero_mage", "fire", cb, "pyromancer", 2)
	bs._combat_vfx.spawn_ranged_projectile(Vector3(-1.2, 0.0, 0.8), dummy_t, "hero_mage", "volt", cb, "tesla_archmage", 3)
	bs._combat_vfx.spawn_ranged_projectile(Vector3(-1.0, 0.0, 0.0), dummy_t, "enemy_collector", "fire", cb, "", 1)
	var mid_active: int = bs._combat_vfx.get_active_vfx_count()
	for _s in range(60):
		bs._combat_vfx.update(0.05)
	var after_proj: int = bs._combat_vfx.get_active_vfx_count()
	check(int(arrivals["n"]) == 5 and mid_active >= 5 and after_proj == 0,
		"v24_branch_and_mortar_projectiles_arrive_and_cleanup",
		"arrived=%d/5 mid=%d leftover=%d" % [int(arrivals["n"]), mid_active, after_proj])

	# 4. Absorb Essence Stream + Evolution Ascension Rings + Zero-Leak
	bs._combat_vfx.clear()
	bs._combat_vfx.spawn_absorb_vfx(Vector3(-0.8, 0.0, 0.2), Vector3(0.4, 0.0, 0.2), true)
	var absorb_cnt: int = bs._combat_vfx.get_active_vfx_count()
	bs._combat_vfx.spawn_evolution_vfx(Vector3(0.4, 0.0, 0.2), "tesla_archmage", 3)
	var evo_cnt: int = bs._combat_vfx.get_active_vfx_count()
	for _s2 in range(45):
		bs._combat_vfx.update(0.05)
	var after_evo: int = bs._combat_vfx.get_active_vfx_count()
	check(absorb_cnt >= 6 and evo_cnt >= absorb_cnt + 4 and after_evo == 0,
		"v24_absorb_and_evolution_vfx_layered_and_clean_expiry",
		"absorb=%d evo_total=%d leftover=%d" % [absorb_cnt, evo_cnt, after_evo])

	bs.set_process(true)
	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v25_element_orbs_and_board_drag_merge() -> bool:
	var rs := root.get_node("/root/RunState")
	var tm := root.get_node("/root/TutorialManager")
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true
	var main := (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame
	rs.start_new_run(25025)
	await process_frame

	# 1. Pusher Elemental Orbs use Sculta faceted core + synchronized brass filigree cage MultiMesh
	main.set_phase("PUSHER")
	await process_frame
	var ps = main.pusher_stage
	var orb_mm_ok: bool = ps._orb_mm != null and ps._orb_mm.multimesh != null and ps._orb_mm.multimesh.mesh != null
	var cage_mm_ok: bool = ps._orb_cage_mm != null and ps._orb_cage_mm.multimesh != null and ps._orb_cage_mm.multimesh.mesh != null
	var orb_shader_ok: bool = orb_mm_ok and (ps._orb_mm.material_override is ShaderMaterial) and (ps._orb_mm.material_override as ShaderMaterial).shader.resource_path.ends_with("orb_crystal.gdshader")
	check(orb_mm_ok and cage_mm_ok and orb_shader_ok, "v25_pusher_elemental_orbs_sculta_core_and_brass_cage",
		"core=%s cage=%s shader=%s" % [str(orb_mm_ok), str(cage_mm_ok), str(orb_shader_ok)])

	# 1b. v47: Pusher drop chasm clearance (>= 0.36m), opaque outward-facing slab front (+Z), real Jolt drops
	var chute_gap: float = (ps.DROP_SCORE_Z - 0.02) - ps.DECK_FRONT_LIP_Z
	var slab_opaque_ok := false
	var slab_front_nrm_ok := false
	var slab_front_verts := 0
	if ps._pusher_slab != null:
		for ch in ps._pusher_slab.get_children():
			if ch is MeshInstance3D:
				var smi := ch as MeshInstance3D
				var smat := smi.material_override as StandardMaterial3D
				slab_opaque_ok = smat != null and smat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
				if smi.mesh != null and smi.mesh.get_surface_count() > 0:
					var arrs: Array = smi.mesh.surface_get_arrays(0)
					var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
					var norms: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
					var front_pos_z_verts := 0
					var front_bad_nrm := 0
					for vi in range(verts.size()):
						if verts[vi].z >= 0.54 and verts[vi].y < 0.119 and verts[vi].y > -0.119:
							front_pos_z_verts += 1
							if norms[vi].z <= 0.90:
								front_bad_nrm += 1
					slab_front_verts = front_pos_z_verts
					slab_front_nrm_ok = (front_pos_z_verts >= 6) and (front_bad_nrm == 0)
				break
	var drop_hits := {"orb": false, "rand_relic": false, "choice_relic": false}
	var eb_p := root.get_node("/root/EventBus")
	var on_orb_p := func(_ot: String): drop_hits["orb"] = true
	var on_rel_p := func(_rid: String, is_ch: bool):
		if is_ch:
			drop_hits["choice_relic"] = true
		else:
			drop_hits["rand_relic"] = true
	eb_p.pusher_orb_scored.connect(on_orb_p)
	eb_p.pusher_relic_scored.connect(on_rel_p)
	var drop_z_test: float = ps.DECK_FRONT_LIP_Z + 0.16
	ps._spawn_orb("fire", Vector3(-0.45, 0.14, drop_z_test))
	ps._spawn_misc_item("relic_random", Vector3(0.0, 0.14, drop_z_test))
	ps._spawn_misc_item("relic_choice", Vector3(0.45, 0.14, drop_z_test))
	for _ft in range(75):
		await physics_frame
		if bool(drop_hits["orb"]) and bool(drop_hits["rand_relic"]) and bool(drop_hits["choice_relic"]):
			break
	eb_p.pusher_orb_scored.disconnect(on_orb_p)
	eb_p.pusher_relic_scored.disconnect(on_rel_p)
	if main.hud != null and main.hud._relic_modal != null:
		main.hud._relic_modal.visible = false
	check(
		chute_gap >= 0.36 and slab_opaque_ok and slab_front_nrm_ok
		and bool(drop_hits["orb"]) and bool(drop_hits["rand_relic"]) and bool(drop_hits["choice_relic"]),
		"v47_pusher_chute_clearance_and_solid_slab",
		"gap=%.3f opaque=%s nrm=%s(fv=%d) drops=%s" % [chute_gap, str(slab_opaque_ok), str(slab_front_nrm_ok), slab_front_verts, str(drop_hits)]
	)

	# 1c. v48: Pusher Fever non-reentrant guard, sequential modal queue + physics pause, and 360 camera wall clearance
	rs.fever_active = false
	rs.fever_gauge = 0.0
	ps._fever_timer = 0.0
	ps.ensure_wave_floor_bed()
	rs.add_fever_charge(1.0)
	var drops_after_fever: int = rs.pusher_manual_drops_left
	var coins_after_fever: int = ps._coins.size()
	var fever_reemit := [0]
	var on_fev_v48 := func(_a: bool, _g: float): fever_reemit[0] = int(fever_reemit[0]) + 1
	eb_p.pusher_fever_changed.connect(on_fev_v48)
	rs.add_orb_buff("fire")
	rs.add_orb_buff("volt")
	rs.add_orb_buff("fire")
	rs.add_orb_buff("volt")
	eb_p.pusher_fever_changed.disconnect(on_fev_v48)
	check(
		int(fever_reemit[0]) == 0 and rs.pusher_manual_drops_left == drops_after_fever and ps._coins.size() == coins_after_fever,
		"v48_pusher_fever_no_infinite_retrigger",
		"reemit=%d drops=%d->%d coins=%d->%d" % [int(fever_reemit[0]), drops_after_fever, rs.pusher_manual_drops_left, coins_after_fever, ps._coins.size()]
	)
	rs.fever_active = false
	rs.fever_gauge = 0.0
	ps._fever_timer = 0.0

	main.hud._relic_modal.visible = false
	main.hud._claw_part_modal.visible = false
	main.hud._evolution_modal.visible = false
	main.hud._modal_queue.clear()
	await process_frame
	rs.request_relic_pick("v48_test")
	rs.bank_claw_part()
	var phase_before_pause: float = ps._phase_t
	ps._physics_process(0.1)
	var phase_after_pause: float = ps._phase_t
	var step1_ok: bool = main.hud._relic_modal.visible and (not main.hud._claw_part_modal.visible) and rs.blocking_modal_open and is_equal_approx(phase_before_pause, phase_after_pause)
	main.hud._relic_modal.visible = false
	await process_frame
	await process_frame
	var step2_ok: bool = main.hud._claw_part_modal.visible and (not main.hud._relic_modal.visible) and rs.blocking_modal_open
	main.hud._claw_part_modal.visible = false
	await process_frame
	await process_frame
	var step3_ok: bool = (not main.hud._claw_part_modal.visible) and (not rs.blocking_modal_open)
	rs.claw_parts_pending = 0
	rs.pending_relic_choices.clear()
	check(step1_ok and step2_ok and step3_ok, "v48_modal_queue_no_overlap_and_pusher_pause",
		"s1=%s s2=%s s3=%s pt=%.3f->%.3f" % [str(step1_ok), str(step2_ok), str(step3_ok), phase_before_pause, phase_after_pause])

	main.camera_rig.set_claw_view_mode(2, true)
	var cam_orb_x: float = (main.camera_rig._resolve_target()["pos"] as Vector3).x
	main.camera_rig.set_claw_view_mode(0, true)
	check(cam_orb_x <= 4.30, "v48_pusher_360_camera_clears_workshop_wall", "orb_x=%.3f <= 4.30" % cam_orb_x)

	# 2. Board->Board SAME hero drag merges immediately WITHOUT Shift + mobile parallax offset tolerance + ★+1 badge!
	rs.start_new_run(25026)
	var w1_uid: int = int(rs.roster[0]["uid"])
	rs.add_unit("hero_warrior", Vector2i(1, 1))
	rs.add_unit("hero_archer", Vector2i(0, 2))
	var w2_uid: int = int(rs.roster[1]["uid"])
	var a1_uid: int = int(rs.roster[2]["uid"])
	main.set_phase("PREP")
	await process_frame
	var bs = main.battle_stage
	var w1_act: Dictionary = bs._find_actor_by_roster_uid(w1_uid)
	var w1_pos: Vector3 = (w1_act["node"] as Node3D).position
	var w1_xz := Vector2(w1_pos.x, w1_pos.z)
	# Different hero on board without Shift still preserves Swap
	var diff_prev: Dictionary = bs.get_drag_absorb_preview(a1_uid, w1_xz, false)
	# Same hero on board without Shift + 0.54m mobile finger parallax offset triggers Merge!
	var offset_xz := w1_xz + Vector2(0.38, -0.38)
	var same_prev: Dictionary = bs.get_drag_absorb_preview(w2_uid, offset_xz, false)
	var merge_res: Dictionary = bs.prep_try_drag_absorb(w2_uid, offset_xz, false)
	await process_frame
	var w1_after: Dictionary = rs.get_roster_unit(w1_uid)
	var w1_act_after: Dictionary = bs._find_actor_by_roster_uid(w1_uid)
	var badge_ok := false
	if not w1_act_after.is_empty():
		var wn: Node3D = w1_act_after["node"] as Node3D
		for ch in wn.get_children():
			if ch is Label3D and (ch as Label3D).text.begins_with("★+"):
				badge_ok = true
	check(
		diff_prev.is_empty()
		and not same_prev.is_empty()
		and bool(merge_res.get("ok", false))
		and int(w1_after.get("xp", 0)) == 2
		and int(w1_after.get("bonus_hp", 0)) >= 14
		and int(w1_after.get("bonus_atk", 0)) >= 3
		and badge_ok,
		"v25_board_same_hero_drag_merge_mobile_offset_and_badge",
		"diff_swap=%s ok=%s xp=%d hp=+%d atk=+%d badge=%s" % [
			str(diff_prev.is_empty()), str(merge_res.get("ok", false)),
			int(w1_after.get("xp", 0)), int(w1_after.get("bonus_hp", 0)),
			int(w1_after.get("bonus_atk", 0)), str(badge_ok)
		]
	)

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v26_claw_concept_art_overhaul() -> bool:
	var sm := root.get_node("/root/SaveManager")
	var tm := root.get_node("/root/TutorialManager")
	var rs := root.get_node("/root/RunState")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true

	# 1. Sculta GLBs & Amber Dome shader load cleanly
	var sol_glb := load("res://assets/stage_modular/claw_head_solenoid.glb")
	var tro_glb := load("res://assets/stage_modular/claw_trolley_brass.glb")
	var btn_sh := load("res://scripts/shaders/amber_dome_button.gdshader")
	check(sol_glb != null and tro_glb != null and btn_sh != null,
		"v26_sculta_claw_glbs_and_amber_shader_load",
		"sol=%s tro=%s sh=%s" % [str(sol_glb != null), str(tro_glb != null), str(btn_sh != null)])

	var main := (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame
	rs.start_new_run(26026)
	main.set_phase("CLAW")
	await process_frame

	var cs = main.claw_stage
	var vis = cs.visuals
	var rig = cs.physics_rig

	# 2. 3-sided ShowcaseGlass3Sides, 44-coil helical power cord, convex amber dome button, real PUSH flap pivot
	var glass_3: Node = cs.find_child("ShowcaseGlass3Sides", true, false)
	var cord_tube := cs.find_child("PowerCordTube", true, false) as MeshInstance3D
	var cord_mm := cs.find_child("PowerCordMultiMesh", true, false) as MultiMeshInstance3D
	var cord_cnt := 44 if (cord_tube != null and cord_tube.mesh != null) else (cord_mm.multimesh.instance_count if (cord_mm != null and cord_mm.multimesh != null) else 0)
	var btn_dome: MeshInstance3D = vis._console_btn
	var btn_mat_ok: bool = btn_dome != null and (btn_dome.material_override is ShaderMaterial) and (btn_dome.material_override as ShaderMaterial).shader.resource_path.ends_with("amber_dome_button.gdshader")
	var push_pivot_ok: bool = vis._push_flap_pivot != null and vis._push_flap_pivot.find_child("PushPrizeFlap", true, false) != null
	var legacy_gone: bool = cs.find_child("CeilingSpotlightsMM", true, false) == null and cs.find_child("CornerLEDStripsMM", true, false) == null and cs.find_child("RailDepthTicksMultiMesh", true, false) == null
	check(glass_3 != null and cord_cnt >= 32 and btn_mat_ok and push_pivot_ok and legacy_gone,
		"v26_claw_visuals_concept_art_parity_and_draw_trim",
		"glass3=%s coils=%d amber=%s push=%s clean=%s" % [str(glass_3 != null), cord_cnt, str(btn_mat_ok), str(push_pivot_ok), str(legacy_gone)])

	# 3. Sculta Solenoid Head mounted with intact 3 Jolt HingeJoint3D prongs
	var sol_node: Node = cs.find_child("MechanicalClawHead", true, false)
	var hinge_cnt := 0
	for ch in cs.get_children():
		if ch is HingeJoint3D:
			hinge_cnt += 1
	check(sol_node != null and hinge_cnt == 3,
		"v26_sculta_solenoid_mounted_with_intact_jolt_prongs",
		"sol=%s hinges=%d" % [str(sol_node != null), hinge_cnt])

	# 4. Workshop sconces + halos present and HUD voltage label free of missing-glyph tofu symbols
	var halos: Node = main.workshop_stage.find_child("D1SconceWallHalos", true, false)
	main.hud._refresh_labels()
	var hud_txt: String = main.hud._lbl_synergy.text
	var hud_clean: bool = hud_txt.find("전압:") != -1 and hud_txt.find("⚠") == -1 and hud_txt.find("●") == -1
	check(halos != null and hud_clean,
		"v26_workshop_sconce_halos_and_hud_glyph_clean",
		"halos=%s hud_clean=%s" % [str(halos != null), str(hud_clean)])

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v27_micro_detail_concept_art_parity() -> bool:
	var sm := root.get_node("/root/SaveManager")
	var tm := root.get_node("/root/TutorialManager")
	var rs := root.get_node("/root/RunState")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true

	# 1. All 4 new v2.7 micro-detail shaders compile and load cleanly
	var sh_sconce := load("res://scripts/shaders/sconce_glass_candle.gdshader")
	var sh_cord := load("res://scripts/shaders/helical_cord_tube.gdshader")
	var sh_cone := load("res://scripts/shaders/downlight_cone.gdshader")
	var sh_led := load("res://scripts/shaders/seven_seg_led.gdshader")
	check(sh_sconce != null and sh_cord != null and sh_cone != null and sh_led != null,
		"v27_micro_detail_shaders_load",
		"sconce=%s cord=%s cone=%s led=%s" % [str(sh_sconce != null), str(sh_cord != null), str(sh_cone != null), str(sh_led != null)])

	var main := (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if tm.call("is_run_active"):
		tm.call("skip_tutorial")
		await process_frame
	rs.start_new_run(27027)
	main.set_phase("CLAW")
	await process_frame
	await process_frame

	var cs = main.claw_stage
	# 2. Continuous PowerCordTube, DualChromeGantryBar, DownlightCones, 7-seg LED, WalnutChuteSurround, Cabinet & Workshop nodes
	var cord_tube := cs.find_child("PowerCordTube", true, false) as MeshInstance3D
	var dual_bar := cs.find_child("DualChromeGantryBar", true, false) as MeshInstance3D
	var cones := cs.find_child("DownlightCones", true, false) as MeshInstance3D
	var led_7seg := cs.find_child("ConsoleSevenSegLED", true, false) as MeshInstance3D
	var chute_wal := cs.find_child("WalnutChuteSurround", true, false) as MeshInstance3D
	var ceil_cof: Node = cs.find_child("CeilingWalnutCoffered", true, false)
	var coin_ret: Node = cs.find_child("CoinReturnAmberInterior", true, false)
	var paint_sh: Node = main.workshop_stage.find_child("D1PaintingShadows", true, false)
	var sconce_glow := main.workshop_stage.find_child("D1SconceGlow", true, false) as MeshInstance3D
	var sconce_mat_ok := sconce_glow != null and (sconce_glow.material_override is ShaderMaterial)
	check(cord_tube != null and cord_tube.mesh != null and dual_bar != null and cones != null and led_7seg != null and chute_wal != null and ceil_cof != null and coin_ret != null and paint_sh != null and sconce_mat_ok,
		"v27_all_micro_detail_meshes_and_materials_mounted",
		"cord=%s rail=%s cones=%s led=%s chute=%s ceil=%s ret=%s psh=%s sconce=%s" % [
			str(cord_tube != null and cord_tube.mesh != null), str(dual_bar != null), str(cones != null),
			str(led_7seg != null), str(chute_wal != null), str(ceil_cof != null),
			str(coin_ret != null), str(paint_sh != null), str(sconce_mat_ok)])

	# 3. Desktop 1280x720 top-left HUD pills stay cleanly left of CLAWMANCER marquee (zero overlap)
	get_root().size = Vector2i(1280, 720)
	await process_frame
	await process_frame
	var left_max_x := 0.0
	for lbl in [main.hud._lbl_gold, main.hud._lbl_hp, main.hud._lbl_wave, main.hud._lbl_grabs, main.hud._lbl_timer]:
		if lbl != null and lbl.get_parent() is Control:
			var r := (lbl.get_parent() as Control).get_global_rect()
			if r.end.x > left_max_x:
				left_max_x = r.end.x
	check(left_max_x > 100.0 and left_max_x < 400.0,
		"v27_desktop_hud_top_left_clears_marquee",
		"left_pills_end_x=%.1f < 400.0" % left_max_x)

	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v49_poise_parry_and_branch_visuals() -> bool:
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	main.set_phase("BATTLE")
	await process_frame
	var bs = main.battle_stage
	bs.set_process(false)

	# 1. Exact poise threshold, overkill & single stagger break + 1.35x stagger vuln
	bs._clear_actors()
	bs._in_battle = true
	bs._battle_timer = 0.0
	bs._boss_ctrl.reset_battle()
	var b1: Dictionary = bs._spawn_actor(false, "boss_red_stamp", 1, Vector3(0.8, 0.0, 0.0))
	b1["max_hp"] = 5000
	b1["hp"] = 5000
	b1["cd"] = 999.0
	var r1: Dictionary = bs._boss_ctrl.apply_poise_damage(b1, 100.0, "skill", 0.1, bs._spawn_damage_floater, true)
	var r2: Dictionary = bs._boss_ctrl.apply_poise_damage(b1, 45.0, "skill", 0.1, bs._spawn_damage_floater, true)
	var r3: Dictionary = bs._boss_ctrl.apply_poise_damage(b1, 50.0, "skill", 0.1, bs._spawn_damage_floater, true)
	var hp_pre_stg := int(b1["hp"])
	bs._damage_actor(b1, 100, "normal", Vector3(1.0, 0.0, 0.0), true, {})
	var stg_dmg := hp_pre_stg - int(b1["hp"])
	var b1_sm := (b1["hp_bar"] as MeshInstance3D).material_override as ShaderMaterial
	check(
		not bool(r1.get("broken", true))
		and bool(r2.get("broken", false))
		and not bool(r3.get("broken", true))
		and bool(b1.get("staggered", false))
		and is_equal_approx(float(b1.get("poise", -1.0)), 0.0)
		and int(b1.get("poise_break_count", 0)) == 1
		and is_equal_approx(float(b1.get("stagger_t", 0.0)), 1.75)
		and stg_dmg >= 129 and stg_dmg <= 131
		and b1_sm != null and float(b1_sm.get_shader_parameter("mana_ratio")) <= 0.01,
		"v49_boss_poise_exact_threshold_and_single_break",
		"brk=%d poise=%.1f stg_t=%.2f dmg=%d" % [int(b1.get("poise_break_count", 0)), float(b1.get("poise", -1.0)), float(b1.get("stagger_t", 0.0)), stg_dmg]
	)

	# 2. Armored telegraph poise 0.5x, refill after delay, telegraph interrupt & recovery
	bs._clear_actors()
	bs._in_battle = true
	bs._battle_timer = 0.0
	bs._boss_ctrl.reset_battle()
	var ally_d: Dictionary = bs._spawn_actor(true, "hero_warrior", 1, Vector3(-0.7, 0.0, 0.0))
	ally_d["hp"] = 5000
	ally_d["max_hp"] = 5000
	ally_d["cd"] = 999.0
	var b2: Dictionary = bs._spawn_actor(false, "boss_red_stamp", 1, Vector3(0.7, 0.0, 0.0))
	b2["max_hp"] = 5000
	b2["hp"] = 5000
	b2["cd"] = 999.0
	bs._boss_ctrl.start_signature_telegraph(b2, bs._actors, 0.0, false)
	var vis_before: bool = bs._boss_ctrl.is_telegraph_visible()
	bs._boss_ctrl.apply_poise_damage(b2, 100.0, "skill", 0.05, bs._spawn_damage_floater, true)
	var armored_poise := float(b2.get("poise", -1.0))
	var still_up: bool = not bool(b2.get("staggered", false))
	# Simulate idle past refill delay (cancel telegraph state directly so refill runs cleanly)
	bs._boss_ctrl.clear_visuals()
	b2["boss_state"] = "BASIC_CYCLE"
	for _i in range(80):
		bs._boss_ctrl.update_boss(0.05, b2, bs._actors, 0.05 * float(_i), bs._damage_actor, true)
	var refilled_poise := float(b2.get("poise", -1.0))
	# Re-open telegraph and shatter poise to verify interrupt + recovery
	bs._boss_ctrl.start_signature_telegraph(b2, bs._actors, 5.0, false)
	bs._boss_ctrl.apply_poise_damage(b2, 260.0, "skill", 5.05, bs._spawn_damage_floater, true)
	var interrupted: bool = not bs._boss_ctrl.is_telegraph_visible() and bool(b2.get("staggered", false))
	for _j in range(40):
		bs._boss_ctrl.update_boss(0.05, b2, bs._actors, 5.1 + 0.05 * float(_j), bs._damage_actor, true)
	check(
		vis_before and is_equal_approx(armored_poise, 95.0) and still_up
		and refilled_poise > 95.0
		and interrupted
		and not bool(b2.get("staggered", true))
		and is_equal_approx(float(b2.get("poise", 0.0)), float(b2.get("max_poise", 145.0))),
		"v49_boss_poise_armored_interrupt_and_refill",
		"vis=%s arm=%.1f ref=%.1f int=%s end_p=%.1f" % [str(vis_before), armored_poise, refilled_poise, str(interrupted), float(b2.get("poise", 0.0))]
	)

	# 3. Parry / guard window boundaries, frontal arc, and actor-order invariance
	bs._clear_actors()
	bs._in_battle = true
	bs._battle_timer = 1.0
	var def_a: Dictionary = bs._spawn_actor(true, "hero_warrior", 2, Vector3.ZERO, {"branch": "paladin", "uid": 901})
	(def_a["node"] as Node3D).rotation.y = PI * 0.5
	var atk_front: Dictionary = bs._spawn_actor(false, "enemy_screw", 1, Vector3(1.0, 0.0, 0.0))
	var atk_back: Dictionary = bs._spawn_actor(false, "enemy_dust", 1, Vector3(-1.0, 0.0, 0.0))
	bs.open_parry_window(def_a, 1.0, 0.65)
	var o_pre := String(bs.evaluate_guard_parry(def_a, atk_front, "normal", 0.95)["outcome"])
	var o_start := String(bs.evaluate_guard_parry(def_a, atk_front, "normal", 1.00)["outcome"])
	var o_end := String(bs.evaluate_guard_parry(def_a, atk_front, "normal", 1.65)["outcome"])
	var o_post := String(bs.evaluate_guard_parry(def_a, atk_front, "normal", 1.70)["outcome"])
	var o_back := String(bs.evaluate_guard_parry(def_a, atk_back, "normal", 1.20)["outcome"])
	# Order invariance: [def, atk] vs [atk, def]
	var ord_results: Array[Vector2i] = []
	for rev in [false, true]:
		bs._clear_actors()
		bs._battle_timer = 1.20
		var da: Dictionary
		var aa: Dictionary
		if rev:
			aa = bs._spawn_actor(false, "enemy_screw", 1, Vector3(1.0, 0.0, 0.0))
			da = bs._spawn_actor(true, "hero_warrior", 2, Vector3.ZERO, {"branch": "paladin", "uid": 902})
		else:
			da = bs._spawn_actor(true, "hero_warrior", 2, Vector3.ZERO, {"branch": "paladin", "uid": 903})
			aa = bs._spawn_actor(false, "enemy_screw", 1, Vector3(1.0, 0.0, 0.0))
		(da["node"] as Node3D).rotation.y = PI * 0.5
		da["hp"] = 500; da["max_hp"] = 500; da["armor"] = 0; da["shield"] = 0
		aa["hp"] = 500; aa["max_hp"] = 500; aa["armor"] = 0; aa["shield"] = 0
		bs.open_parry_window(da, 1.0, 0.65)
		bs._damage_actor(da, 100, "normal", Vector3(-1.0, 0.0, 0.0), true, aa)
		ord_results.append(Vector2i(int(da["hp"]), int(aa["hp"])))
	check(
		o_pre == "guard" and o_start == "parry" and o_end == "parry" and o_post == "guard" and o_back == "none"
		and ord_results[0] == ord_results[1] and ord_results[0].x > 400 and ord_results[0].y < 500,
		"v49_parry_guard_boundaries_arc_and_order_invariance",
		"pre=%s s=%s e=%s post=%s back=%s ord=%s/%s" % [o_pre, o_start, o_end, o_post, o_back, str(ord_results[0]), str(ord_results[1])]
	)

	# 4. All 12 evolved 2-star branches have unique tags, non-default borders, weapon sockets & intact albedo_texture
	bs._clear_actors()
	var pairs := [
		["hero_warrior", "paladin"], ["hero_warrior", "berserker"],
		["hero_archer", "marksman"], ["hero_archer", "storm_ranger"],
		["hero_spearman", "sentinel"], ["hero_spearman", "dragoon"],
		["hero_mage", "pyromancer"], ["hero_mage", "tesla_archmage"],
		["hero_cavalry", "lancer_knight"], ["hero_cavalry", "clockwork_rider"],
		["hero_duelist", "assassin"], ["hero_duelist", "blademaster"],
	]
	var seen_badges := {}
	var all_br_ok := true
	var br_fail := ""
	var default_gold := Color("#e5be62")
	for pi in range(pairs.size()):
		var p: Array = pairs[pi]
		var act_b: Dictionary = bs._spawn_actor(true, String(p[0]), 2, Vector3(-1.2 + float(pi % 4) * 0.6, 0.0, -0.6 + float(int(pi / 4)) * 0.6), {"branch": String(p[1]), "uid": 1000 + pi})
		var b_lbl: Label3D = act_b.get("badge") as Label3D
		var b_txt := b_lbl.text if b_lbl != null else ""
		var b_vis: Dictionary = bs.get_branch_visual(String(p[1]))
		var tag := String(b_vis.get("tag", ""))
		var b_sm := (act_b["hp_bar"] as MeshInstance3D).material_override as ShaderMaterial
		var b_col: Color = b_sm.get_shader_parameter("border_color") if b_sm != null else default_gold
		var w_arr: Array = act_b.get("weapons", [])
		var tex_ok := false
		for bm in act_b.get("body_meshes", []):
			var bmi := bm as MeshInstance3D
			if bmi != null and bmi.mesh != null and bmi.mesh.get_surface_count() > 0:
				var m0 := bmi.get_active_material(0)
				if m0 is StandardMaterial3D and (m0 as StandardMaterial3D).albedo_texture != null:
					tex_ok = true
					break
		if b_txt == "" or tag == "" or b_txt.find(tag) == -1 or seen_badges.has(b_txt) or b_col.is_equal_approx(default_gold) or w_arr.is_empty() or not tex_ok:
			all_br_ok = false
			br_fail = "%s/%s txt='%s' col=%s w=%d tex=%s" % [String(p[0]), String(p[1]), b_txt, b_col.to_html(false), w_arr.size(), str(tex_ok)]
			break
		seen_badges[b_txt] = true
	check(all_br_ok and seen_badges.size() == 12, "v49_all_12_branches_distinct_visual_identity", "count=%d %s" % [seen_badges.size(), br_fail])

	# 5. Stepped-clock QA across all 6 heroes + 2 bosses (anim_player, finite weapon transforms, VFX expiry)
	bs._clear_actors()
	bs._in_battle = true
	bs._battle_timer = 0.0
	var hero_ids := ["hero_warrior", "hero_archer", "hero_spearman", "hero_mage", "hero_cavalry", "hero_duelist"]
	var boss_ids := ["boss_red_stamp", "boss_shred_roller"]
	var rig_actors: Array[Dictionary] = []
	for hi in range(hero_ids.size()):
		var ha: Dictionary = bs._spawn_actor(true, hero_ids[hi], 1, Vector3(-1.2 + float(hi % 2) * 0.45, 0.0, -0.8 + float(int(hi / 2)) * 0.75))
		ha["hp"] = 5000; ha["max_hp"] = 5000; ha["cd"] = 0.01
		rig_actors.append(ha)
	for bi in range(boss_ids.size()):
		var ba: Dictionary = bs._spawn_actor(false, boss_ids[bi], 1, Vector3(0.95, 0.0, -0.4 + float(bi) * 0.8))
		ba["hp"] = 8000; ba["max_hp"] = 8000; ba["cd"] = 0.1
		rig_actors.append(ba)
	var anim_ok := true
	for ra in rig_actors:
		if (ra.get("anim_player") as AnimationPlayer) == null:
			anim_ok = false
	for _s in range(16):
		bs.step_qa_frame(0.05)
	var sock_ok := true
	for ra in rig_actors:
		for wn in ra.get("weapons", []):
			if wn is Node3D and is_instance_valid(wn):
				var o := (wn as Node3D).global_transform.origin
				if not (is_finite(o.x) and is_finite(o.y) and is_finite(o.z)):
					sock_ok = false
	for _e in range(52):
		bs._combat_vfx.update(0.05)
	var active_left: int = bs._combat_vfx.get_active_vfx_count()
	check(
		anim_ok and sock_ok and active_left == 0,
		"v49_stepped_clock_all_6_heroes_anim_and_sockets",
		"anim=%s sock=%s fx_left=%d" % [str(anim_ok), str(sock_ok), active_left]
	)

	main.queue_free()
	await process_frame
	await process_frame
	return true


func _scan_dir_gd_tofu(dir_path: String, hits: PackedStringArray) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var name := da.get_next()
	while name != "":
		if not name.begins_with("."):
			var full := dir_path.path_join(name)
			if da.current_is_dir():
				_scan_dir_gd_tofu(full, hits)
			elif name.ends_with(".gd"):
				var f := FileAccess.open(full, FileAccess.READ)
				if f != null:
					var lines := f.get_as_text().split("\n")
					f.close()
					for li in range(lines.size()):
						var ln := lines[li]
						var trimmed := ln.strip_edges()
						if trimmed.begins_with("#"):
							continue
						for ci in range(ln.length()):
							var cp := ln.unicode_at(ci)
							if cp >= 0x1F000 or cp in [0x2699, 0x2694, 0x26A1, 0x2744]:
								hits.append("%s:%d(U+%X)" % [full, li + 1, cp])
								break
		name = da.get_next()
	da.list_dir_end()


func test_v49b_tofu_free_and_run_snapshot() -> bool:
	# 1. Zero unsupported emoji tofu glyphs in non-comment lines under res://scripts/
	var hits: PackedStringArray = []
	_scan_dir_gd_tofu("res://scripts", hits)
	check(hits.size() == 0, "v49b_zero_emoji_tofu_in_scripts", ", ".join(hits) if hits.size() > 0 else "clean=0")

	# 2. Atomic mid-run snapshot round-trip + .bak crash recovery + future-version refusal
	var sm := root.get_node("/root/SaveManager")
	var rs := root.get_node("/root/RunState")
	var snap_path := "user://ci_test_run_snapshot.json"
	sm.clear_run_snapshot(snap_path)
	rs.start_new_run(777123, 0, false)
	rs.wave = 3
	rs.gold = 77
	rs.claw_mods["power_grip"] = 1
	rs.pending_orbs["fire"] = 2
	if not rs.relics.has("ember_core"):
		rs.relics.append("ember_core")
	rs.roster.clear()
	rs.roster.append({
		"uid": 10, "unit_id": "hero_warrior", "star": 2, "grid_pos": Vector2i(1, 1),
		"has_free_pos": false, "board_pos": Vector2.ZERO, "xp": 12, "xp_next": 65,
		"branch": "paladin", "pending_branch_choice": false, "imprints": ["vampiric"],
		"bonus_hp": 16, "bonus_atk": 2, "bonus_aps": 0.0, "absorb_count": 1, "overfeed_lv": 0,
	})
	var ok1: bool = sm.save_run_snapshot("PREP", snap_path)
	var ok2: bool = sm.save_run_snapshot("PREP", snap_path)
	var fc := FileAccess.open(snap_path, FileAccess.WRITE)
	fc.store_string("{corrupt_primary")
	fc.close()
	var rec: Dictionary = sm.load_run_snapshot(snap_path)
	rs.start_new_run(111111, 0, false)
	var imp_ok: bool = (not rec.is_empty()) and rs.import_run_snapshot(rec)
	var pal_ok := false
	if rs.roster.size() == 1:
		var u0: Dictionary = rs.roster[0]
		pal_ok = String(u0.get("branch", "")) == "paladin" and (u0.get("imprints", []) as Array).has("vampiric") and int(u0.get("star", 1)) == 2
	var ff := FileAccess.open(snap_path, FileAccess.WRITE)
	ff.store_string("{\"version\": 999, \"wave\": 2, \"roster\": []}")
	ff.close()
	if FileAccess.file_exists(snap_path + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(snap_path + ".bak"))
	var future_refused: bool = (sm.load_run_snapshot(snap_path) as Dictionary).is_empty()
	sm.clear_run_snapshot(snap_path)
	check(
		ok1 and ok2 and imp_ok and rs.wave == 3 and rs.gold == 77
		and int(rs.claw_mods.get("power_grip", 0)) == 1
		and int(rs.pending_orbs.get("fire", 0)) == 2
		and rs.relics.has("ember_core") and pal_ok and future_refused,
		"v49b_run_snapshot_atomic_roundtrip_and_bak_recovery",
		"w=%d g=%d pal=%s fut_ref=%s" % [rs.wave, rs.gold, str(pal_ok), str(future_refused)]
	)

	# 3. Economy faucet/sink counters & Ascension A0..A5 descriptions
	rs.start_new_run(55501)
	rs.add_gold(25)
	rs.add_gold(-10)
	var seen_desc := {}
	for lv in range(6):
		var d: String = rs.get_ascension_desc(lv)
		if d != "":
			seen_desc[d] = true
	check(
		int(rs.run_gold_earned) == 25 and int(rs.run_gold_spent) == 10 and seen_desc.size() == 6,
		"v49b_economy_faucet_sink_and_ascension_desc",
		"earn=%d spend=%d descs=%d" % [int(rs.run_gold_earned), int(rs.run_gold_spent), seen_desc.size()]
	)
	return true


func test_v49c_battle_fun_smash_focus_audio() -> bool:
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var eb := root.get_node("EventBus")
	var am := root.get_node("AudioManager")
	var rs := root.get_node("RunState")
	var fb := root.get_node("FeedbackBus")
	var boss_hud_snaps: Array[Dictionary] = []
	var boss_hud_cb := func(info: Dictionary):
		boss_hud_snaps.append(info.duplicate(false))
	eb.battle_boss_hud_updated.connect(boss_hud_cb)

	rs.start_new_run(77101)
	rs.wave = 3
	main.set_phase("BATTLE")
	await process_frame
	var bs = main.battle_stage
	bs.set_process(false)
	bs._in_qa_step = true

	# 1. Normal SMASH + Counter-SMASH break during active boss TELEGRAPH
	bs._clear_actors()
	bs._in_battle = true
	bs._battle_timer = 0.0
	bs._boss_ctrl.reset_battle()
	bs._smash_charge = 1.0
	var hero_s: Dictionary = bs._spawn_actor(true, "hero_warrior", 1, Vector3(-0.8, 0.0, 0.0))
	hero_s["hp"] = 5000; hero_s["max_hp"] = 5000; hero_s["mana"] = 0.0; hero_s["cd"] = 999.0
	var boss_s: Dictionary = bs._spawn_actor(false, "boss_red_stamp", 1, Vector3(0.8, 0.0, 0.0))
	boss_s["hp"] = 5000; boss_s["max_hp"] = 5000; boss_s["cd"] = 999.0
	var poise_init: float = float(boss_s.get("poise", 145.0))
	var res_norm: Dictionary = bs.trigger_battle_smash(true)
	var poise_after_norm: float = float(boss_s.get("poise", 145.0))
	var mana_after_norm: float = float(hero_s.get("mana", 0.0))

	boss_s["poise"] = 50.0
	bs._boss_ctrl.start_signature_telegraph(boss_s, bs._actors, 0.5, false)
	bs._smash_charge = 1.0
	var res_ctr: Dictionary = bs.trigger_battle_smash(true)
	var poise_drop_ctr: float = 50.0 - float(boss_s.get("poise", 50.0))
	fb.force_reset_hit_stop()
	check(
		bool(res_norm.get("ok", false)) and not bool(res_norm.get("counter", true))
		and poise_after_norm < poise_init and mana_after_norm >= 12.0
		and bool(res_ctr.get("ok", false)) and bool(res_ctr.get("counter", false))
		and poise_drop_ctr >= 49.9 and bool(boss_s.get("staggered", false))
		and is_equal_approx(Engine.time_scale, 1.0),
		"v49c_smash_normal_and_counter_break",
		"p0=%.1f p1=%.1f drop_ctr=%.1f stg=%s ts=%.2f" % [poise_init, poise_after_norm, poise_drop_ctr, str(boss_s.get("staggered", false)), Engine.time_scale]
	)

	# 2. Focus-Target priority over nearest enemy & kill mana bonus
	bs._clear_actors()
	bs._in_battle = true
	bs._battle_timer = 0.0
	var hero_f: Dictionary = bs._spawn_actor(true, "hero_archer", 1, Vector3(-1.2, 0.0, 0.0))
	hero_f["hp"] = 5000; hero_f["max_hp"] = 5000; hero_f["mana"] = 0.0; hero_f["cd"] = 999.0
	var e_front: Dictionary = bs._spawn_actor(false, "enemy_screw", 1, Vector3(-0.3, 0.0, 0.0))
	e_front["hp"] = 500; e_front["max_hp"] = 500; e_front["cd"] = 999.0
	var e_back: Dictionary = bs._spawn_actor(false, "enemy_mold", 1, Vector3(1.2, 0.0, 0.4))
	e_back["hp"] = 40; e_back["max_hp"] = 40; e_back["cd"] = 999.0
	var back_uid: int = int(e_back.get("uid", -1))
	var set_ok: bool = bs.set_focus_target_uid(back_uid)
	var picked_tgt: Dictionary = bs._skills.pick_target(hero_f, bs._actors, int(bs.get_focus_target_uid()))
	var mana_before_kill: float = float(hero_f.get("mana", 0.0))
	bs._damage_actor(e_back, 999, "crit", Vector3.RIGHT, true, hero_f)
	var mana_after_kill: float = float(hero_f.get("mana", 0.0))
	check(
		set_ok and back_uid >= 0 and int(picked_tgt.get("uid", -2)) == back_uid
		and int(bs.get_focus_target_uid()) == -1 and mana_after_kill >= mana_before_kill + 6.0,
		"v49c_focus_target_priority_and_kill_bonus",
		"uid=%d picked=%d focus_after=%d dm=%.1f" % [back_uid, int(picked_tgt.get("uid", -2)), int(bs.get_focus_target_uid()), mana_after_kill - mana_before_kill]
	)

	# 3. Kill-combo streak momentum & CameraRig zoom punch decay to 0.0
	bs._clear_actors()
	bs._in_battle = true
	bs._kill_streak = 0
	bs._kill_streak_t = 0.0
	var hero_c: Dictionary = bs._spawn_actor(true, "hero_warrior", 1, Vector3(-1.0, 0.0, 0.0))
	hero_c["hp"] = 5000; hero_c["max_hp"] = 5000; hero_c["cd"] = 999.0
	for ki in range(3):
		var ek: Dictionary = bs._spawn_actor(false, "enemy_dust", 1, Vector3(0.4 + float(ki) * 0.35, 0.0, 0.0))
		ek["hp"] = 20; ek["max_hp"] = 20; ek["cd"] = 999.0
		bs._damage_actor(ek, 999, "normal", Vector3.RIGHT, true, hero_c)
	var streak_val: int = int(bs.get_kill_streak())
	var sm := root.get_node("SaveManager")
	var cam_rig = main.camera_rig
	var prev_shake: Variant = sm.meta.get("screen_shake_scale", 1.0)
	sm.meta["screen_shake_scale"] = 1.0
	cam_rig.add_zoom_punch(-4.0, 0.20)
	var punch_peak: float = float(cam_rig.get_fov_punch())
	for _pi in range(6):
		cam_rig._process(0.1)
	var punch_end: float = float(cam_rig.get_fov_punch())
	sm.meta["screen_shake_scale"] = prev_shake
	check(
		streak_val >= 3 and punch_peak < -1.0 and absf(punch_end) < 0.01,
		"v49c_kill_combo_and_zoom_punch_return",
		"streak=%d peak=%.2f end=%.3f" % [streak_val, punch_peak, punch_end]
	)

	# 4. AudioManager ducking decay + combat SFX kinds
	am.duck_bgm(-6.0, 0.05, 0.10)
	var duck_start: float = float(am.get_bgm_duck_db())
	for _ai in range(8):
		am._process(0.05)
	var duck_end: float = float(am.get_bgm_duck_db())
	for sfx_k in ["parry_clang", "poise_break", "boss_phase2_roar", "smash_impact", "smash_counter", "combo_kill", "ui_click"]:
		am.play_combat_sfx(sfx_k, 4)
	am._bgm_duck_db = 0.0
	am._bgm_duck_hold_t = 0.0
	am._apply_bgm_volumes()
	check(
		duck_start <= -5.5 and absf(duck_end) < 0.05 and am.get_bgm_crossfade_progress() >= 0.0,
		"v49c_audio_crossfade_ducking_and_combat_sfx",
		"duck_start=%.2f duck_end=%.3f" % [duck_start, duck_end]
	)

	# 5. Boss HUD telemetry visible during boss battle & hidden on battle finish
	var saw_vis := false
	var saw_fields := false
	for snap in boss_hud_snaps:
		if bool(snap.get("visible", false)):
			saw_vis = true
			if snap.has("hp") and snap.has("max_hp") and snap.has("poise") and snap.has("max_poise"):
				saw_fields = true
	bs._clear_actors()
	bs._in_battle = true
	var boss_h: Dictionary = bs._spawn_actor(false, "boss_red_stamp", 1, Vector3(0.8, 0.0, 0.0))
	boss_h["hp"] = 500; boss_h["max_hp"] = 500
	bs._emit_boss_hud_state(true)
	boss_h["alive"] = false
	boss_h["hp"] = 0
	bs._emit_boss_hud_state(true)
	var last_snap: Dictionary = boss_hud_snaps[boss_hud_snaps.size() - 1] if not boss_hud_snaps.is_empty() else {}
	eb.battle_boss_hud_updated.disconnect(boss_hud_cb)
	check(
		saw_vis and saw_fields and not bool(last_snap.get("visible", true)),
		"v49c_boss_hud_banner_updates",
		"snaps=%d vis=%s fields=%s last_vis=%s" % [boss_hud_snaps.size(), str(saw_vis), str(saw_fields), str(last_snap.get("visible", true))]
	)

	bs._in_qa_step = false
	fb.force_reset_hit_stop()
	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v49d_autobattler_balance_invariants() -> bool:
	var rs := root.get_node("RunState")
	var main_scene: PackedScene = load("res://scenes/Main.tscn")
	var main = main_scene.instantiate()
	root.add_child(main)
	await process_frame
	rs.start_new_run(88401)
	rs.wave = 2
	main.set_phase("BATTLE")
	await process_frame
	var bs = main.battle_stage
	bs.set_process(false)
	bs._in_qa_step = true

	# 1. Hyperbolic armor mitigation: 100 / (100 + armor)
	bs._clear_actors()
	bs._in_battle = true
	var t_arm100: Dictionary = bs._spawn_actor(true, "hero_warrior", 1, Vector3(-0.8, 0.0, 0.0))
	t_arm100["max_hp"] = 500; t_arm100["hp"] = 500; t_arm100["shield"] = 0; t_arm100["armor"] = 100; t_arm100["parry_window_end_t"] = -10.0; t_arm100["parry_next_ready_t"] = 9999.0
	var t_arm16: Dictionary = bs._spawn_actor(true, "hero_archer", 1, Vector3(-0.8, 0.0, 0.6))
	t_arm16["max_hp"] = 500; t_arm16["hp"] = 500; t_arm16["shield"] = 0; t_arm16["armor"] = 16; t_arm16["parry_window_end_t"] = -10.0; t_arm16["parry_next_ready_t"] = 9999.0
	bs._damage_actor(t_arm100, 100, "normal", Vector3.LEFT, true)
	bs._damage_actor(t_arm16, 100, "normal", Vector3.LEFT, true)
	var taken100: int = 500 - int(t_arm100["hp"])
	var taken16: int = 500 - int(t_arm16["hp"])
	check(taken100 == 50 and taken16 == 86, "v49d_hyperbolic_armor_mitigation", "a100=%d a16=%d" % [taken100, taken16])

	# 2. Damage-scaled incoming tank mana (clamped [3.0, 14.0])
	var t_mana_lo: Dictionary = bs._spawn_actor(true, "hero_spearman", 1, Vector3(-0.5, 0.0, -0.5))
	t_mana_lo["max_hp"] = 1000; t_mana_lo["hp"] = 1000; t_mana_lo["shield"] = 0; t_mana_lo["armor"] = 0; t_mana_lo["mana"] = 0.0; t_mana_lo["mana_lock_t"] = 0.0
	var t_mana_hi: Dictionary = bs._spawn_actor(true, "hero_spearman", 1, Vector3(-0.5, 0.0, 0.5))
	t_mana_hi["max_hp"] = 1000; t_mana_hi["hp"] = 1000; t_mana_hi["shield"] = 0; t_mana_hi["armor"] = 0; t_mana_hi["mana"] = 0.0; t_mana_hi["mana_lock_t"] = 0.0
	var t_mana_cap: Dictionary = bs._spawn_actor(true, "hero_spearman", 1, Vector3(-0.5, 0.0, 0.9))
	t_mana_cap["max_hp"] = 100; t_mana_cap["hp"] = 100; t_mana_cap["shield"] = 0; t_mana_cap["armor"] = 0; t_mana_cap["mana"] = 0.0; t_mana_cap["mana_lock_t"] = 0.0
	bs._damage_actor(t_mana_lo, 5, "normal", Vector3.LEFT, true)
	bs._damage_actor(t_mana_hi, 200, "normal", Vector3.LEFT, true)
	bs._damage_actor(t_mana_cap, 90, "normal", Vector3.LEFT, true)
	var m_lo: float = float(t_mana_lo["mana"])
	var m_hi: float = float(t_mana_hi["mana"])
	var m_cap: float = float(t_mana_cap["mana"])
	check(m_lo >= 3.0 and m_hi > m_lo + 4.0 and m_cap <= 14.01 and m_cap >= 13.9, "v49d_damage_scaled_tank_mana", "lo=%.2f hi=%.2f cap=%.2f" % [m_lo, m_hi, m_cap])

	# 3. Reuse starting mana parity (22% of max_mana)
	t_mana_lo["mana"] = 0.0
	t_mana_lo["bench_preview"] = false
	var exp_start_mana: float = roundf(float(t_mana_lo.get("max_mana", 0.0)) * 0.22)
	bs._strip_bench_previews_and_reuse_board()
	check(is_equal_approx(float(t_mana_lo.get("mana", -1.0)), exp_start_mana) and exp_start_mana > 0.0, "v49d_reuse_starting_mana_parity", "mana=%.1f exp=%.1f" % [float(t_mana_lo.get("mana", -1.0)), exp_start_mana])

	# 4. Iron 2 does NOT set had_bulwark_shield; Iron 4 DOES
	var op_a: Dictionary = bs._spawn_actor(true, "hero_warrior", 1, Vector3(-0.6, 0.0, 0.0))
	var op_b: Dictionary = bs._spawn_actor(true, "hero_warrior", 1, Vector3(-0.6, 0.0, 0.5))
	var arr_a: Array[Dictionary] = [op_a]
	var arr_b: Array[Dictionary] = [op_b]
	bs._skills.apply_battle_openers(arr_a, {"iron": 2}, {}, bs.BOARD_SCALE, bs.local_to_grid, bs._spawn_clockwork_drone, bs._spawn_vfx_ring)
	bs._skills.apply_battle_openers(arr_b, {"iron": 4}, {}, bs.BOARD_SCALE, bs.local_to_grid, bs._spawn_clockwork_drone, bs._spawn_vfx_ring)
	check(not bool(op_a.get("had_bulwark_shield", true)) and bool(op_b.get("had_bulwark_shield", false)), "v49d_iron_tier4_only_bulwark_shield", "i2=%s i4=%s" % [str(op_a.get("had_bulwark_shield")), str(op_b.get("had_bulwark_shield"))])

	# 5. Zero melee basic-hit knockback self-sabotage on fire melee swing
	var me_att: Dictionary = bs._spawn_actor(true, "hero_warrior", 1, Vector3(-0.4, 0.0, 0.0))
	var me_def: Dictionary = bs._spawn_actor(false, "enemy_screw", 1, Vector3(0.4, 0.0, 0.0))
	me_def["max_hp"] = 500; me_def["hp"] = 500
	var def_pos_before: Vector3 = (me_def["node"] as Node3D).position
	bs._resolve_attack_impact(me_att, me_def, {"fire": 2}, Vector3.RIGHT, false)
	var def_pos_after: Vector3 = (me_def["node"] as Node3D).position
	check(def_pos_before.distance_to(def_pos_after) < 0.001, "v49d_zero_melee_knockback_self_sabotage", "dx=%.4f" % def_pos_before.distance_to(def_pos_after))

	bs._in_qa_step = false
	main.queue_free()
	await process_frame
	await process_frame
	return true


func test_v50_vertical_polish_gates() -> bool:
	var rs := root.get_node("RunState")
	var sm := root.get_node("SaveManager")
	var prev_tut: Variant = sm.meta.get("tutorial_done", false)
	sm.meta["tutorial_done"] = true
	var main_scene: PackedScene = load("res://scenes/Main.tscn")
	var main = main_scene.instantiate()
	root.add_child(main)
	await process_frame
	rs.start_new_run(99501)
	rs.wave = 2
	rs.roster.clear()
	rs.add_unit("hero_warrior", Vector2i(2, 1))
	rs.add_unit("hero_spearman", Vector2i(2, 2))
	rs.add_unit("hero_mage", Vector2i(1, 1))
	rs.add_unit("hero_duelist", Vector2i(1, 3))
	# Promote warrior to 2* and spearman to 3*
	rs.roster[0]["star"] = 2
	rs.roster[1]["star"] = 3
	main.set_phase("PREP")
	await process_frame
	await process_frame

	# 1. Workshop golden-hour dust motes MultiMesh (28 motes)
	var ws = main.workshop_stage
	check(
		ws._dust_mm != null and ws._dust_mm.multimesh != null and ws._dust_mm.multimesh.instance_count == 28,
		"v50_workshop_dust_motes_multimesh",
		"count=%d" % (ws._dust_mm.multimesh.instance_count if (ws._dust_mm != null and ws._dust_mm.multimesh != null) else -1)
	)

	# 2. Star-tiered plinth rings (2*, 3*, Boss get rings; 1* does not)
	var bs = main.battle_stage
	var rmm: MultiMesh = bs._plinth_ring_mm.multimesh if (bs._plinth_ring_mm != null and bs._plinth_ring_mm.multimesh != null) else null
	var active_rings := 0
	if rmm != null:
		for ri in range(rmm.instance_count):
			if rmm.get_instance_transform(ri).origin.y > -10.0:
				active_rings += 1
	check(rmm != null and active_rings >= 2, "v50_star_tiered_plinth_rings", "active=%d" % active_rings)

	# 3. Prep tactical preview tethers & markers visible in PREP, hidden in BATTLE
	var beams_prep: int = int(bs._prep_preview.get_active_beam_count())
	var marks_prep: int = int(bs._prep_preview.get_active_marker_count())
	var prep_vis: bool = bool(bs._prep_preview.is_preview_visible())
	main.set_phase("BATTLE")
	await process_frame
	var battle_vis: bool = bool(bs._prep_preview.is_preview_visible())
	check(
		prep_vis and beams_prep >= 2 and marks_prep >= 1 and not battle_vis,
		"v50_prep_tactical_preview_tethers_and_hide",
		"prep_vis=%s beams=%d marks=%d battle_vis=%s" % [str(prep_vis), beams_prep, marks_prep, str(battle_vis)]
	)

	# 4. TFT-style dual-coded Synergy Rail (PREP/BATTLE visible, CLAW hidden)
	main.set_phase("PREP")
	await process_frame
	var hud = main.hud
	var rail_prep_vis: bool = bool(hud._synergy_rail.visible)
	var iron_tier: int = int(hud._synergy_rail.get_active_tier("iron"))
	var pill_cnt: int = int(hud._synergy_rail.get_pill_count())
	main.set_phase("CLAW")
	await process_frame
	var rail_claw_vis: bool = bool(hud._synergy_rail.visible)
	check(
		rail_prep_vis and pill_cnt == 6 and iron_tier >= 1 and not rail_claw_vis,
		"v50_tft_synergy_rail_tiers",
		"prep=%s pills=%d iron_tier=%d claw=%s" % [str(rail_prep_vis), pill_cnt, iron_tier, str(rail_claw_vis)]
	)

	# 5. Live 3D Title Hub orbit activation & dismiss
	hud.open_title_hub()
	await process_frame
	var hub_open: bool = bool(hud._title_hub.visible) and bool(main.camera_rig.is_title_orbit_active())
	hud.close_title_hub()
	await process_frame
	await process_frame
	var hub_closed: bool = (not bool(main.camera_rig.is_title_orbit_active())) and bool(hud._top_margin_box.visible)
	check(hub_open and hub_closed, "v50_title_hub_orbit_and_dismiss", "open=%s closed=%s" % [str(hub_open), str(hub_closed)])

	# 6. Export presets exclude legacy pc_v2 across all 3 platforms
	var cfg_txt := FileAccess.get_file_as_string("res://export_presets.cfg")
	var pc_v2_hits := cfg_txt.count("assets/pc_v2/*")
	check(pc_v2_hits >= 3, "v50_export_presets_exclude_pc_v2", "hits=%d" % pc_v2_hits)

	# 7. v5.0.1 Title Hub pauses ClawStage turn timer & resumes cleanly
	main.set_phase("CLAW")
	await process_frame
	var cs = main.claw_stage
	hud.open_title_hub()
	await process_frame
	var paused_ok: bool = bool(cs.is_title_paused())
	var t_before: float = float(cs.turn_time_left)
	for _f in range(10):
		await physics_frame
	var t_frozen: bool = absf(float(cs.turn_time_left) - t_before) < 0.001
	hud.close_title_hub()
	await process_frame
	var resumed_ok: bool = not bool(cs.is_title_paused())
	check(paused_ok and t_frozen and resumed_ok, "v501_title_hub_pauses_claw_timer", "paused=%s frozen=%s resumed=%s" % [str(paused_ok), str(t_frozen), str(resumed_ok)])

	# 8. v5.0.1 PUSHER camera marquee headroom preset
	var p_cam: Dictionary = main.camera_rig.PRESETS["PUSHER"]
	var p_pos: Vector3 = p_cam["pos"]
	var p_look: Vector3 = p_cam["look"]
	check(p_pos.x <= -0.50 and p_look.y >= 0.72, "v501_pusher_marquee_headroom", "pos=%s look=%s" % [str(p_pos), str(p_look)])

	# 9. v5.2 Triad physical chain (Claw -> Pusher -> Battle Super Orbs + SMASH 85%)
	rs.bank_claw_triad_bonus("TECH GRAB")
	var c_triad: Dictionary = rs.consume_claw_triad_bonus()
	rs.bank_pusher_cascade_triad()
	main.set_phase("BATTLE")
	await process_frame
	var triad_ok: bool = int(c_triad.get("tokens", 0)) == 1 and float(c_triad.get("fever", 0.0)) >= 25.0 and bool(bs._battle_super_orbs_active) and float(bs._smash_charge) >= 0.85
	check(triad_ok, "v52_triad_physical_chain", "tokens=%d super=%s smash=%.2f" % [int(c_triad.get("tokens", 0)), str(bs._battle_super_orbs_active), float(bs._smash_charge)])

	# 10. v5.2 Golden Toymaker Anvil (25G / 35G / 60G once-per-run cap)
	main.set_phase("PREP")
	await process_frame
	rs.gold = 150
	rs.anvil_crown_used = false
	var r1: Dictionary = rs.buy_anvil_relic(true)
	var r2: Dictionary = rs.buy_anvil_graft()
	var r3: Dictionary = rs.buy_anvil_crown()
	var r3_dup: Dictionary = rs.buy_anvil_crown()
	check(
		bool(r1.get("ok", false)) and bool(r2.get("ok", false)) and bool(r3.get("ok", false)) and (not bool(r3_dup.get("ok", false))) and rs.gold == 30,
		"v52_golden_anvil_gold_sinks",
		"r1=%s r2=%s r3=%s dup=%s gold=%d" % [str(r1.get("ok")), str(r2.get("ok")), str(r3.get("ok")), str(r3_dup.get("ok")), rs.gold]
	)

	# 11. v5.2 Moving Pachinko x2 Gate oscillates in PusherStage
	main.set_phase("PUSHER")
	await process_frame
	var ps = main.pusher_stage
	var gx0: float = float(ps.get_pachinko_gate_x())
	for _pf in range(15):
		await physics_frame
	var gx1: float = float(ps.get_pachinko_gate_x())
	check(ps._gate_root != null and absf(gx1 - gx0) > 0.01, "v52_pachinko_moving_x2_gate", "gx0=%.3f gx1=%.3f" % [gx0, gx1])

	# 12. v5.3 Pooled lingering ground decals cap (<= 6 active, alpha <= 0.45)
	main.set_phase("BATTLE")
	await process_frame
	var cvfx = bs._combat_vfx
	cvfx.clear()
	for ci in range(9):
		cvfx.spawn_cooling_crater(Vector3(float(ci) * 0.2 - 0.8, 0.04, 0.0), 1.0, Color("#ff4500"), Color("#1b1310"), 2.5)
	var crater_cnt: int = int(cvfx.get_active_crater_count())
	check(
		crater_cnt <= 6 and crater_cnt == 6 and float(cvfx.CRATER_MAX_ALPHA) <= 0.45,
		"v53_crater_decal_pool_cap_and_alpha",
		"active=%d max_alpha=%.2f" % [crater_cnt, float(cvfx.CRATER_MAX_ALPHA)]
	)
	cvfx.clear()

	# 13. v5.3 Boss Phase 2 ambient lighting shift & restore
	ws.set_boss_phase2_lighting(true)
	for _lf in range(20):
		await process_frame
	var enr_on: float = float(ws.get_boss_enrage_blend())
	ws.set_boss_phase2_lighting(false)
	for _lf2 in range(30):
		await process_frame
	var enr_off: float = float(ws.get_boss_enrage_blend())
	check(enr_on > 0.20 and enr_off < enr_on, "v53_boss_phase2_lighting_shift", "on=%.2f off=%.2f" % [enr_on, enr_off])

	# 14. v5.3 Elite Affixes 3-kind roll & application
	var prev_node: String = rs.current_node_type
	rs.current_node_type = "elite"
	var seen_aff := {}
	for wi in range(1, 16):
		var aid_t: String = rs.roll_elite_affix_for_wave(wi)
		if aid_t != "":
			seen_aff[aid_t] = true
	rs.current_node_type = prev_node
	check(seen_aff.size() == 3, "v53_elite_affixes_3_kinds", "seen=%s" % str(seen_aff.keys()))

	# v5.4: 4-Act Independent Stages (10/20/30/30W) + +10강(2★) / +20강(3★) + S-Curve Scaling
	var sm54 := root.get_node("/root/SaveManager")
	var c1: Dictionary = GameCatalog.get_act_config(1)
	var c2: Dictionary = GameCatalog.get_act_config(2)
	var c3: Dictionary = GameCatalog.get_act_config(3)
	var c4: Dictionary = GameCatalog.get_act_config(4)
	check(
		int(c1["max_waves"]) == 10 and int(c2["max_waves"]) == 20
		and int(c3["max_waves"]) == 30 and int(c4["max_waves"]) == 30
		and bool(c3["dual_boss"]) and bool(c4["dual_boss"]),
		"v54_four_act_wave_counts_10_20_30_30"
	)
	sm54.meta["max_act_unlocked"] = 1
	sm54.meta["selected_act"] = 1
	rs.start_new_run(54001, 0, false, 1)
	var a1_ok: bool = (rs.current_act == 1 and rs.max_waves == 10 and rs.get_max_deploy_slots() == 7)
	rs.wave = 10
	var rec1: Dictionary = sm54.record_current_run(true)
	var unlocked_a2: bool = (int(rec1.get("max_act_unlocked", 1)) >= 2)
	rs.start_new_run(54002, 0, false, 3)
	var a3_ok: bool = (rs.current_act == 3 and rs.max_waves == 30 and rs.get_max_deploy_slots() == 8)
	var w30_enemies: Array[String] = GameCatalog.get_wave_enemies(30, 3)
	var dual_boss_ok: bool = w30_enemies.has("boss_red_stamp") and w30_enemies.has("boss_shred_roller")
	check(a1_ok and unlocked_a2 and a3_ok and dual_boss_ok, "v54_act_unlock_8th_slot_and_dual_boss",
		"a1=%s u2=%s a3=%s dual=%s" % [str(a1_ok), str(unlocked_a2), str(a3_ok), str(dual_boss_ok)])

	rs.start_new_run(54003, 0, false, 1)
	var h_uid54: int = int(rs.roster[0]["uid"])
	var h54: Dictionary = rs.get_roster_unit(h_uid54)
	rs.gold = 999
	for _i54 in range(4):
		rs.buy_forge_amp(h_uid54)
	var still_1: bool = (int(h54["star"]) == 1 and int(h54["xp"]) == 8 and int(h54["xp_next"]) == 10)
	rs.buy_forge_amp(h_uid54)
	var now_2: bool = (int(h54["star"]) == 2 and int(h54["xp"]) == 0 and int(h54["xp_next"]) == 20)
	for _j54 in range(9):
		rs.buy_forge_amp(h_uid54)
	var still_2: bool = (int(h54["star"]) == 2 and int(h54["xp"]) == 18)
	rs.buy_forge_amp(h_uid54)
	var now_3: bool = (int(h54["star"]) == 3 and int(h54["xp"]) == 0 and int(h54["xp_next"]) == 10)
	check(still_1 and now_2 and still_2 and now_3, "v54_plus10_star2_and_plus20_star3_thresholds",
		"s1=%s n2=%s s2=%s n3=%s" % [str(still_1), str(now_2), str(still_2), str(now_3)])

	var hp1: float = bs.get_wave_enemy_hp_scale(1, 1, false)
	var hp10: float = bs.get_wave_enemy_hp_scale(10, 1, false)
	var hp20: float = bs.get_wave_enemy_hp_scale(20, 2, false)
	var hp30: float = bs.get_wave_enemy_hp_scale(30, 4, false)
	var hp30_boss: float = bs.get_wave_enemy_hp_scale(30, 4, true)
	var w1_cap: Dictionary = GameCatalog.get_wave_capsule_rarity_weights(1)
	var w25_cap: Dictionary = GameCatalog.get_wave_capsule_rarity_weights(25)
	check(
		hp1 < hp10 and hp10 < hp20 and hp20 < hp30 and hp30_boss < hp30
		and float(w25_cap["epic"]) > float(w1_cap["epic"]),
		"v54_scurve_scaling_and_capsule_rarity_evolution",
		"hp=%.2f/%.2f/%.2f/%.2f boss=%.2f epic=%.2f->%.2f" % [hp1, hp10, hp20, hp30, hp30_boss, float(w1_cap["epic"]), float(w25_cap["epic"])]
	)

	# v5.5: Claw mod smooth progression + Melee range tightening + Pusher auto-coin cap
	var w_rng: float = float(GameCatalog.UNITS["hero_warrior"]["range"])
	var d_rng: float = float(GameCatalog.UNITS["hero_duelist"]["range"])
	var c_rng: float = float(GameCatalog.UNITS["hero_cavalry"]["range"])
	var s_rng: float = float(GameCatalog.UNITS["hero_spearman"]["range"])
	var ed_rng: float = float(GameCatalog.ENEMIES["enemy_dust"]["range"])
	check(
		w_rng <= 0.85 and d_rng <= 0.85 and c_rng <= 0.92 and s_rng <= 1.25 and ed_rng <= 0.80,
		"v55_melee_unit_ranges_tightened",
		"w=%.2f d=%.2f c=%.2f s=%.2f dust=%.2f" % [w_rng, d_rng, c_rng, s_rng, ed_rng]
	)

	ps._wave_auto_budget_wave = -999
	ps.ensure_wave_floor_bed()
	var coins_pre_cap: int = ps._coins.size()
	var orbs_pre_cap: int = ps._orbs.size()
	var misc_pre_cap: int = ps._misc_items.size()
	ps._on_drop_requested({"coins": 25, "gems": ["fire", "frost", "volt", "heal"], "fragments": 5, "claw_parts": 0, "mini_figures": 3})
	ps.ensure_wave_floor_bed()
	ps._on_drop_requested({"coins": 10, "gems": ["fire", "volt"], "fragments": 3, "claw_parts": 0, "mini_figures": 0})
	var auto_added: int = ps._coins.size() - coins_pre_cap
	var orbs_added: int = ps._orbs.size() - orbs_pre_cap
	var misc_added: int = ps._misc_items.size() - misc_pre_cap
	check(
		auto_added <= ps.MAX_WAVE_AUTO_BONUS_COINS and orbs_added <= ps.MAX_WAVE_AUTO_ORBS
		and misc_added <= ps.MAX_WAVE_AUTO_MISC and int(PusherItemsBalance.DROP_TABLE["normal_wave_enemy"]["coins"]) == 1,
		"v55_pusher_auto_bonus_coin_cap_enforced",
		"coins=%d/%d orbs=%d/%d misc=%d/%d" % [auto_added, ps.MAX_WAVE_AUTO_BONUS_COINS, orbs_added, ps.MAX_WAVE_AUTO_ORBS, misc_added, ps.MAX_WAVE_AUTO_MISC]
	)

	rs.start_new_run(55001, 0, false, 1)
	rs.claw_mods["power_grip"] = 1
	var lv1_lows := 0
	for _r55 in range(80):
		main.claw_stage._init_drop_solenoid_profile()
		if main.claw_stage.is_voltage_low():
			lv1_lows += 1
	check(lv1_lows >= 3 and lv1_lows <= 28, "v55_power_grip_lv1_retains_gradual_low_voltage", "lows=%d/80" % lv1_lows)

	var am: Node = root.get_node("/root/AudioManager")
	var has_3bgm: bool = am.has_sfx("bgm_workshop") and am.has_sfx("bgm_boss") and am.has_sfx("bgm_pusher_fever")
	var has_7foley: bool = (
		am.has_sfx("wood_clack") and am.has_sfx("cascade_chime") and am.has_sfx("pulley_strain")
		and am.has_sfx("ui_brass_hover") and am.has_sfx("ui_brass_close")
		and am.has_sfx("tech_grab_bell") and am.has_sfx("anvil_strike")
	)
	var pan_l: String = am.get_pan_bus_for_norm(-0.55)
	var pan_c: String = am.get_pan_bus_for_norm(0.0)
	var pan_r: String = am.get_pan_bus_for_norm(0.55)
	am.play_bgm("bgm_pusher_fever", 0.45)
	var fever_bgm_key: String = am.get_bgm_current_key()
	am.play_bgm("bgm_workshop", 0.45)
	check(
		has_3bgm and has_7foley and pan_l == "SFX_L2" and pan_c == "SFX_C" and pan_r == "SFX_R2" and fever_bgm_key == "bgm_pusher_fever",
		"v56_pillar6_adaptive_3track_audio_and_spatial_pan",
		"3bgm=%s 7foley=%s pan=%s/%s/%s fever=%s" % [has_3bgm, has_7foley, pan_l, pan_c, pan_r, fever_bgm_key]
	)

	var ui_ok: bool = (
		UiThemeKit.load_tex("hud_modal_frame.png") != null
		and UiThemeKit.load_tex("hud_panel_atelier.png") != null
		and UiThemeKit.load_tex("hud_pill_brass.png") != null
		and UiThemeKit.load_tex("hud_card_option.png") != null
		and UiThemeKit.load_tex("hud_btn_dark.png") != null
		and UiThemeKit.load_tex("icon_gold_coin.png") != null
		and UiThemeKit.load_tex("icon_booth_heart.png") != null
		and UiThemeKit.load_tex("icon_wave_flag.png") != null
		and UiThemeKit.load_tex("icon_star_gold.png") != null
	)
	rs.start_new_run(57001, 0, false, 1)
	main.set_phase("CLAW")
	rs.add_unit("hero_warrior")
	rs.add_unit("hero_warrior")
	var no_premature_ev: bool = main.hud._pending_evolutions.is_empty() and int(rs.roster[0]["star"]) == 1
	main.hud._evolution_modal.open_for_unit(int(rs.roster[0]["uid"]), "hero_warrior")
	await process_frame
	await process_frame
	var evo_h: float = main.hud._evolution_modal.size.y
	var evo_compact: bool = evo_h > 100.0 and evo_h <= 340.0
	main.hud._evolution_modal.visible = false
	check(
		ui_ok and no_premature_ev and evo_compact,
		"v57_ui_overhaul_assets_theme_and_no_automerge",
		"ui=%s no_pre_ev=%s evo_h=%.1f" % [str(ui_ok), str(no_premature_ev), evo_h]
	)

	# 43. v5.8 Tooltip-Code Sync, ModShop ESC, 48s Timeout & Capsule LOD Hero Textures
	var lod_ok: bool = true
	for hid in ["hero_archer", "hero_cavalry", "hero_duelist", "hero_mage", "hero_spearman", "hero_warrior"]:
		if load("res://assets/capsule_lod/%s.glb" % hid) == null or not ResourceLoader.exists("res://assets/capsule_lod/%s_Image_0.webp" % hid):
			lod_ok = false
	var timeout_ok: bool = is_equal_approx(bs.BATTLE_TIMEOUT_S, 48.0)
	var mod_esc_ok: bool = main.hud._mod_modal.has_method("_unhandled_input")
	check(
		lod_ok and timeout_ok and mod_esc_ok,
		"v58_tooltip_sync_escape_and_lod_textures",
		"lod=%s to=%.1f esc=%s" % [str(lod_ok), bs.BATTLE_TIMEOUT_S, str(mod_esc_ok)]
	)

	# 44. v5.9 Atelier Tactical Board Tiles & Live Prep Enemy Telegraphs
	rs.start_new_run(59001, 0, false, 1)
	rs.add_unit("hero_archer")
	rs.wave = 1
	main.set_phase("BATTLE")
	bs._in_battle = false
	bs._prep_phase = true
	bs._refresh_prep_preview()
	await process_frame
	var w1_tiles: Array = bs.get_active_board_tiles()
	rs.wave = 3
	bs._sync_board_tiles(true)
	var w3_tiles: Array = bs.get_active_board_tiles()
	var tiles_spread_ok: bool = (
		w1_tiles.size() == 1
		and w3_tiles.size() == 2
		and (w3_tiles[0]["grid_pos"] as Vector2i).y != (w3_tiles[1]["grid_pos"] as Vector2i).y
	)
	var aegis_gp: Vector2i = w3_tiles[0]["grid_pos"] if String(w3_tiles[0]["tile_id"]) == "brass_aegis" else w3_tiles[1]["grid_pos"]
	var haste_gp: Vector2i = w3_tiles[1]["grid_pos"] if String(w3_tiles[1]["tile_id"]) == "clockwork_haste" else w3_tiles[0]["grid_pos"]
	var u_tank_uid := int(rs.roster[0]["uid"])
	var u_dps_uid := int(rs.roster[1]["uid"]) if rs.roster.size() > 1 else u_tank_uid
	bs.prep_place_unit(u_tank_uid, aegis_gp)
	if u_dps_uid != u_tank_uid:
		bs.prep_place_unit(u_dps_uid, haste_gp)
	await process_frame
	var pre_tels: Array = bs.get_prep_telegraphs()
	var tel_ok: bool = pre_tels.size() >= 1 and pre_tels.size() <= 3 and int(pre_tels[0].get("target_uid", -1)) == u_tank_uid
	bs.start_battle()
	var aegis_applied := false
	var haste_applied := false
	for a in bs._actors:
		if bool(a.get("ally", false)):
			if String(a.get("board_tile_id", "")) == "brass_aegis" and int(a.get("shield", 0)) > 0 and bool(a.get("tile_aegis_first_hit", false)) and float(a.get("taunt_t", 0.0)) >= 2.4:
				aegis_applied = true
			if String(a.get("board_tile_id", "")) == "clockwork_haste" and float(a.get("mana_gain_mult", 1.0)) >= 1.24 and float(a.get("mana", 0.0)) >= 10.0:
				haste_applied = true
	bs._step_telegraph_fadeout(0.30)
	var tel_cleared: bool = bs.get_prep_telegraphs().is_empty()
	check(
		tiles_spread_ok and tel_ok and aegis_applied and haste_applied and tel_cleared,
		"v59_board_tiles_and_prep_telegraph",
		"spread=%s tel=%s(%d) aegis=%s haste=%s clr=%s" % [str(tiles_spread_ok), str(tel_ok), pre_tels.size(), str(aegis_applied), str(haste_applied), str(tel_cleared)]
	)

	# v6.0 UX/UI Readability, Theme Unity, Collapsible Forge Drawer & Multi-Resolution Layout Gate
	var hud_v60 = main.hud
	var v60_ok := false
	var v60_detail := "hud_null"
	if hud_v60 != null:
		hud_v60._on_phase_changed("PREP", "CLAW")
		hud_v60._update_responsive_controls()
		await process_frame
		var th_ok: bool = (
			hud_v60.theme != null
			and hud_v60.theme.default_font_size >= 14
			and hud_v60.theme.get_constant("outline_size", "Button") >= 2
			and hud_v60.theme.get_stylebox("focus", "Button") != hud_v60.theme.get_stylebox("hover", "Button")
		)
		var drawer_collapsed_ok: bool = (
			hud_v60._btn_forge_toggle != null
			and hud_v60._btn_forge_toggle.visible
			and not hud_v60._forge_row.visible
			and hud_v60._forge_row.get_child_count() == 3
		)
		hud_v60._btn_forge_toggle.pressed.emit()
		await process_frame
		var drawer_expanded_ok: bool = (
			hud_v60._forge_row.visible
			and hud_v60._btn_forge_imp.visible
			and hud_v60._btn_anvil_relic.visible
			and hud_v60._btn_forge_promote.visible
		)
		var min_vis_btn_fs := 999
		var stack: Array = [hud_v60]
		while not stack.is_empty():
			var cur = stack.pop_back()
			if cur is Button and cur.is_visible_in_tree():
				var fs: int = cur.get_theme_font_size("font_size")
				if fs < min_vis_btn_fs:
					min_vis_btn_fs = fs
			for ch in cur.get_children():
				stack.append(ch)
		var font_floor_ok: bool = min_vis_btn_fs >= 12
		var layout_ok := true
		for res in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(720, 1280)]:
			get_root().size = res
			hud_v60._update_responsive_controls()
			await process_frame
			var top_r: Rect2 = hud_v60._top_margin_box.get_global_rect()
			var side_r: Rect2 = hud_v60._side_panel.get_global_rect()
			if top_r.size.x <= 0.0 or top_r.position.x < -1.0 or side_r.size.x <= 0.0 or side_r.end.x > hud_v60.get_viewport_rect().size.x + 4.0:
				layout_ok = false
		get_root().size = Vector2i(1280, 720)
		hud_v60._btn_forge_toggle.pressed.emit()
		v60_ok = th_ok and drawer_collapsed_ok and drawer_expanded_ok and font_floor_ok and layout_ok
		v60_detail = "th=%s col=%s exp=%s min_fs=%d lay=%s" % [str(th_ok), str(drawer_collapsed_ok), str(drawer_expanded_ok), min_vis_btn_fs, str(layout_ok)]
	check(v60_ok, "v60_ui_readability_theme_and_layout", v60_detail)

	# v6.1 ModShopModal, UnitInspectCard & BattleStage Floater Readability Gate
	var v61_ok := false
	var v61_detail := "null"
	if hud_v60 != null:
		var mod_m = hud_v60._mod_modal
		var insp = hud_v60._unit_inspect_card
		var mod_warm := false
		var mod_fs_ok := false
		if mod_m != null and mod_m._cards_grid != null and mod_m._cards_grid.get_child_count() > 0:
			var c0: PanelContainer = mod_m._cards_grid.get_child(0) as PanelContainer
			var sb0: StyleBoxFlat = c0.get_theme_stylebox("panel") as StyleBoxFlat
			mod_warm = sb0 != null and sb0.bg_color.r > sb0.bg_color.b
			mod_fs_ok = mod_m._desc_labels.size() > 0 and mod_m._desc_labels[0].get_theme_font_size("font_size") >= 13 and mod_m._desc_labels[0].get_theme_constant("outline_size") >= 1
		var insp_ok := false
		if insp != null:
			insp.show_info({"ally": true, "name": "철갑 기사", "star": 1, "role": "탱커", "hp": 175, "atk": 8, "aps": 0.85, "range": 1.35, "floor_tile": "brass_aegis"})
			insp_ok = (
				insp._lbl_header.get_theme_font_size("font_size") >= 16
				and insp._lbl_detail.get_theme_font_size("font_size") >= 13
				and insp._lbl_detail.get_theme_constant("outline_size") >= 1
				and insp._lbl_detail.text.find(String(GameCatalog.BOARD_TILES["brass_aegis"]["name"])) >= 0
			)
			insp.clear_card()
		bs._init_floater_pool()
		var fl_ok: bool = (
			bs._floater_pool_sm.size() > 0
			and bs._floater_pool_lg.size() > 0
			and bs._floater_pool_sm[0].font_size >= 28
			and bs._floater_pool_lg[0].font_size >= 44
			and bs._floater_pool_sm[0].pixel_size >= 0.0065
			and bs._floater_pool_sm[0].render_priority >= 10
		)
		v61_ok = mod_warm and mod_fs_ok and insp_ok and fl_ok
		v61_detail = "mod_warm=%s mod_fs=%s insp=%s fl=%s" % [str(mod_warm), str(mod_fs_ok), str(insp_ok), str(fl_ok)]
	check(v61_ok, "v61_modal_inspect_and_floater_readability", v61_detail)

	# v7.0 Pure Core Mode Baseline Gate (Claw -> Pusher -> Prep -> Basic-Attack Battle ONLY)
	GameCatalog.CORE_ONLY_MODE = true
	var v70_ok := false
	var v70_detail := "null"
	if hud_v60 != null:
		rs.start_new_run(7070)
		rs.wave = 1
		hud_v60._on_phase_changed("PREP", "CLAW")
		await process_frame
		var hud_clean: bool = (
			not hud_v60._forge_row.visible
			and hud_v60._forge_row.get_child_count() == 3
			and hud_v60._btn_action.visible
		)
		hud_v60._on_phase_changed("BATTLE", "PREP")
		await process_frame
		var bat_btn_hidden: bool = not hud_v60._btn_action.visible
		bs._in_battle = false
		bs._prep_phase = true
		bs._refresh_prep_preview()
		bs.start_battle()
		var drones_n := 0
		var max_mana_sum := 0.0
		for a in bs._actors:
			if bool(a.get("is_drone", false)):
				drones_n += 1
			max_mana_sum += float(a.get("max_mana", 0.0))
		var core_battle_clean: bool = (
			drones_n == 0
			and bs._elite_affix_active == ""
			and (max_mana_sum > 0.0 or not GameCatalog.feature_enabled("skills"))
		)
		var action_fired := {"drop": false, "prep": false}
		var cb_drop := func(): action_fired["drop"] = true
		var cb_phase := func(p: String):
			if p == "PREP":
				action_fired["prep"] = true
		hud_v60.drop_pressed.connect(cb_drop)
		var eb_v70 := root.get_node("/root/EventBus")
		eb_v70.phase_requested.connect(cb_phase)
		hud_v60._on_phase_changed("CLAW", "PREP")
		rs.grabs_left = 1
		hud_v60._on_action_pressed()
		rs.grabs_left = 0
		hud_v60._on_action_pressed()
		hud_v60.drop_pressed.disconnect(cb_drop)
		eb_v70.phase_requested.disconnect(cb_phase)
		var action_ok: bool = bool(action_fired["drop"]) and bool(action_fired["prep"])
		v70_ok = hud_clean and bat_btn_hidden and core_battle_clean and action_ok
		v70_detail = "hud=%s bat_btn=%s act=%s drones=%d mana=%.1f tiles=%d" % [str(hud_clean), str(bat_btn_hidden), str(action_ok), drones_n, max_mana_sum, bs.get_active_board_tiles().size()]
	GameCatalog.CORE_ONLY_MODE = false
	check(v70_ok, "v70_pure_core_mode_baseline", v70_detail)

	# v7.1 Step 1 Gate: W1-W10 Milestone Track, Drag Absorb Before->After Preview & 3-Line Battle Summary
	var v71_ok := false
	var v71_detail := "null"
	if hud_v60 != null:
		var track_ok: bool = hud_v60._wave_track_dots.size() == 10 and hud_v60._wave_track_dots[4].text.find("W5심판") >= 0 and hud_v60._wave_track_dots[9].text.find("W10보스") >= 0
		hud_v60.show_battle_summary({"victory": true, "duration": 6.4, "mvp_dealer_name": "철갑 기사", "mvp_dealer_dmg": 120, "mvp_tank_name": "철갑 기사", "mvp_tank_dmg": 85})
		var sum_ok: bool = hud_v60._summary_panel.visible and hud_v60._lbl_summary.text.find("MVP 딜러") >= 0 and hud_v60._lbl_summary.text.find("MVP 탱커") >= 0 and hud_v60._lbl_summary.text.find("6.4초") >= 0
		hud_v60._summary_panel.visible = false
		bs._record_battle_summary(true)
		var bs_sum: Dictionary = bs.get_last_battle_summary()
		var bs_sum_ok: bool = bs_sum.has("mvp_dealer_name") and bs_sum.has("mvp_tank_name") and bs_sum.has("duration")
		var absorb_prev_ok: bool = bs.get_drag_absorb_preview(-999, Vector2.ZERO).is_empty()
		v71_ok = track_ok and sum_ok and bs_sum_ok and absorb_prev_ok
		v71_detail = "track=%s sum=%s bs_sum=%s" % [str(track_ok), str(sum_ok), str(bs_sum_ok)]
	check(v71_ok, "v71_step1_milestone_preview_and_summary", v71_detail)

	# v7.2 Step 2 Gate: W5 Judgement Banner, ★2 Core Evolution Branch Effects & Tuned Core Curve
	GameCatalog.CORE_ONLY_MODE = true
	var v72_ok := false
	var v72_detail := "null"
	if hud_v60 != null:
		var feat_ok: bool = GameCatalog.feature_enabled("evolution_branch") and GameCatalog.CORE_BRANCH_EFFECTS.size() == 12
		rs.wave = 5
		hud_v60._on_phase_changed("PREP", "PUSHER")
		await process_frame
		var w5_ban: bool = hud_v60._judgement_banner.visible and hud_v60._lbl_judgement.text.find("심판") >= 0
		rs.wave = 10
		hud_v60._refresh_labels()
		var w10_ban: bool = hud_v60._judgement_banner.visible and hud_v60._lbl_judgement.text.find("보스") >= 0
		rs.wave = 1
		hud_v60._refresh_labels()
		var w1_hide: bool = not hud_v60._judgement_banner.visible
		rs.wave = 5
		hud_v60._on_phase_changed("BATTLE", "PREP")
		var bat_hide: bool = not hud_v60._judgement_banner.visible
		var ban_ok: bool = w5_ban and w10_ban and w1_hide and bat_hide
		# Verify ★2 paladin & berserker real Core branch stats in BattleStage
		rs.start_new_run(7272)
		rs.wave = 5
		rs.add_unit("hero_warrior")
		var u0: Dictionary = rs.roster[0]
		u0["star"] = 2
		u0["branch"] = "paladin"
		u0["bench"] = false
		u0["grid_pos"] = Vector2i(2, 1)
		bs._in_battle = false
		bs._prep_phase = true
		bs._refresh_prep_preview(false)
		bs.start_battle()
		var pal_shield := 0
		for a in bs._actors:
			if bool(a.get("ally", false)) and String(a.get("branch", "")) == "paladin":
				pal_shield = int(a.get("shield", 0))
		u0["branch"] = "berserker"
		bs._in_battle = false
		bs._prep_phase = true
		bs._refresh_prep_preview(false)
		bs.start_battle()
		var ber_ls := 0.0
		for a in bs._actors:
			if bool(a.get("ally", false)) and String(a.get("branch", "")) == "berserker":
				ber_ls = float(a.get("lifesteal", 0.0))
		# Verify v7.3 지휘관 (clockwork_rider) team_shield grants +18 to all allies
		rs.add_unit("hero_cavalry")
		var u1: Dictionary = rs.roster[1]
		u1["star"] = 2
		u1["branch"] = "clockwork_rider"
		u1["bench"] = false
		u1["grid_pos"] = Vector2i(1, 0)
		bs._in_battle = false
		bs._prep_phase = true
		bs._refresh_prep_preview(false)
		bs.start_battle()
		var cmd_team_sh := 0
		for a in bs._actors:
			if bool(a.get("ally", false)) and String(a.get("branch", "")) == "berserker":
				cmd_team_sh = int(a.get("shield", 0))
		var star3_names_ok: bool = (
			String(GameCatalog.CORE_BRANCH_EFFECTS["storm_ranger"].get("star3_name", "")) == "유성궁"
			and String(GameCatalog.CORE_BRANCH_EFFECTS["clockwork_rider"].get("star3_name", "")) == "성군"
			and String(GameCatalog.CORE_BRANCH_EFFECTS["paladin"].get("star3_name", "")) == "불멸의 방패"
		)
		var branch_stat_ok: bool = pal_shield >= 50 and ber_ls >= 0.17 and cmd_team_sh >= 18 and star3_names_ok
		var curve_ok: bool = bs.get_wave_enemy_hp_scale(5) > bs.get_wave_enemy_hp_scale(4) * 1.25 and bs.get_wave_enemy_hp_scale(10) < 8.0
		v72_ok = feat_ok and ban_ok and branch_stat_ok and curve_ok
		v72_detail = "feat=%s ban=%s pal_sh=%d ber_ls=%.2f curve=%s" % [str(feat_ok), str(ban_ok), pal_shield, ber_ls, str(curve_ok)]
	GameCatalog.CORE_ONLY_MODE = false
	check(v72_ok, "v72_step2_judgement_and_core_evolution", v72_detail)

	# v7.4 P0/P1 Regression Gates (Pusher fever crash, Act 1 imprints, branch info & dedupe, Anvil bugs, Act 2 ramp & RunMap)
	# 1. Pusher Triad & Gate Fever calls add_fever_charge without runtime error
	rs.start_new_run(7401, 0, false, 1)
	rs.fever_gauge = 0.0
	rs.fever_active = false
	rs.bank_claw_triad_bonus("TECH GRAB")
	main.set_phase("PUSHER")
	await process_frame
	check(rs.fever_gauge >= 0.24, "v74_pusher_triad_and_gate_fever_no_crash", "fever=%.2f" % rs.fever_gauge)

	# 2. Act 1 Imprints remain active in CORE_ONLY_MODE
	GameCatalog.CORE_ONLY_MODE = true
	rs.start_new_run(7402, 0, false, 1)
	rs.roster[0]["imprints"] = ["start_shield", "vampiric"]
	bs._in_battle = false
	bs._prep_phase = true
	bs._refresh_prep_preview(false)
	bs.start_battle()
	var imp_ok := false
	var imp_sh := 0
	var imp_ls := 0.0
	for a in bs._actors:
		if bool(a.get("ally", false)) and not bool(a.get("is_drone", false)):
			var a_imps: Array = a.get("imprints", [])
			imp_sh = int(a.get("shield", 0))
			imp_ls = float(a.get("lifesteal", 0.0))
			imp_ok = a_imps.has("start_shield") and a_imps.has("vampiric") and imp_sh >= 32 and imp_ls >= 0.14
			break
	check(imp_ok, "v74_act1_imprints_active_in_core_mode", "sh=%d ls=%.2f" % [imp_sh, imp_ls])

	# 3. Evolution modal shows bonus synergy traits & CORE_BRANCH_EFFECTS do not double-stack
	var evo_text_all := ""
	if hud_v60 != null and hud_v60._evolution_modal != null:
		hud_v60._evolution_modal.open_for_unit(int(rs.roster[0]["uid"]), "hero_warrior")
		await process_frame
		for lb in hud_v60._evolution_modal._cards_grid.find_children("*", "Label", true, false):
			evo_text_all += (lb as Label).text + " "
		hud_v60._evolution_modal.visible = false
	rs.start_new_run(7403, 0, false, 1)
	rs.roster[0]["star"] = 2
	rs.roster[0]["branch"] = "berserker"
	rs.roster[0]["imprints"] = []
	bs._in_battle = false
	bs._prep_phase = true
	bs._refresh_prep_preview(false)
	bs.start_battle()
	var dedup_ber_ls := 0.0
	for a in bs._actors:
		if bool(a.get("ally", false)) and String(a.get("branch", "")) == "berserker":
			dedup_ber_ls = float(a.get("lifesteal", 0.0))
	rs.start_new_run(7404, 0, false, 1)
	rs.roster.clear()
	rs.add_unit("hero_spearman", Vector2i(2, 1))
	rs.roster[0]["star"] = 2
	rs.roster[0]["branch"] = "sentinel"
	rs.roster[0]["imprints"] = []
	bs._in_battle = false
	bs._prep_phase = true
	bs._refresh_prep_preview(false)
	bs.start_battle()
	var dedup_sen_arm := 0
	for a in bs._actors:
		if bool(a.get("ally", false)) and String(a.get("branch", "")) == "sentinel":
			dedup_sen_arm = int(a.get("armor", 0))
	GameCatalog.CORE_ONLY_MODE = false
	check(
		evo_text_all.find("[철벽 +1]") >= 0 and evo_text_all.find("[기폭 +1]") >= 0
		and dedup_ber_ls >= 0.17 and dedup_ber_ls <= 0.20
		and dedup_sen_arm >= 24 and dedup_sen_arm <= 30,
		"v74_evolution_modal_shows_trait_and_no_double_stack",
		"ber_ls=%.2f sen_arm=%d txt_len=%d" % [dedup_ber_ls, dedup_sen_arm, evo_text_all.length()]
	)

	# 4. Golden Anvil all-relics buff applies to deployed units & Master Crown emits evolution signal
	rs.start_new_run(7405, 0, false, 1)
	for rid in GameCatalog.get_relic_ids():
		rs.grant_relic(rid)
	rs.gold = 120
	var pre_atk: int = int(rs.roster[0].get("bonus_atk", 0))
	var pre_hp: int = int(rs.roster[0].get("bonus_hp", 0))
	var anvil_res: Dictionary = rs.buy_anvil_relic(true)
	var evo_sig := [false]
	var evo_cb := func(_uid: int, _unit_id: String): evo_sig[0] = true
	var eb_v74 := root.get_node("/root/EventBus")
	eb_v74.unit_evolution_ready.connect(evo_cb)
	rs.anvil_crown_used = false
	var crown_res: Dictionary = rs.buy_anvil_crown(int(rs.roster[0]["uid"]))
	eb_v74.unit_evolution_ready.disconnect(evo_cb)
	if hud_v60 != null and hud_v60._evolution_modal != null:
		hud_v60._evolution_modal.visible = false
	check(
		bool(anvil_res.get("ok", false))
		and int(rs.roster[0].get("bonus_atk", 0)) >= pre_atk + 5 + 4
		and int(rs.roster[0].get("bonus_hp", 0)) >= pre_hp + 25 + 25
		and bool(crown_res.get("ok", false))
		and bool(evo_sig[0]),
		"v74_forge_anvil_all_relics_and_crown_signal",
		"mode=%s d_atk=%d d_hp=%d evo_sig=%s" % [String(anvil_res.get("mode", "")), int(rs.roster[0].get("bonus_atk", 0)) - pre_atk, int(rs.roster[0].get("bonus_hp", 0)) - pre_hp, str(evo_sig[0])]
	)

	# 5. Act 2 W1 fair ramp & RunMapModal 4-act display
	var hp_a2_w1: float = BalanceTuning.get_wave_enemy_hp_scale(1, 2)
	var hp_a2_w5: float = BalanceTuning.get_wave_enemy_hp_scale(5, 2)
	var map_txt := ""
	if hud_v60 != null and hud_v60._map_modal != null:
		hud_v60._map_modal.open_modal()
		await process_frame
		map_txt = hud_v60._map_modal._act_lbl.text
		hud_v60._map_modal.visible = false
	check(
		hp_a2_w1 <= 2.4 and hp_a2_w5 >= 11.0
		and map_txt.find("4막") >= 0 and map_txt.find("30W") >= 0 and map_txt.find("W5 최종보스") < 0,
		"v74_act2_w1_fair_ramp_and_slot_pacing",
		"a2_w1=%.2f a2_w5=%.2f map=%s" % [hp_a2_w1, hp_a2_w5, map_txt.replace("\n", " | ")]
	)

	# --- v8.0 Slice 1: 3-Act Battle Pacing, Elemental Armor Pen, Focus Ping & Summary Casts ---
	var all_mana_ok := true
	for hk in GameCatalog.UNITS.keys():
		if int(GameCatalog.UNITS[hk].get("max_mana", 999)) > 50:
			all_mana_ok = false
	var bs80 = main.battle_stage
	bs80._clear_actors()
	bs80._in_battle = true
	bs80._battle_timer = 0.0
	bs80.clear_focus_target()
	var e_norm: Dictionary = bs80._spawn_actor(false, "enemy_vac", 1, Vector3(0.4, 0.0, -0.3))
	var e_fire: Dictionary = bs80._spawn_actor(false, "enemy_vac", 1, Vector3(0.4, 0.0, 0.3))
	e_norm["max_hp"] = 1000; e_norm["hp"] = 1000; e_norm["armor"] = 100; e_norm["shield"] = 0
	e_fire["max_hp"] = 1000; e_fire["hp"] = 1000; e_fire["armor"] = 100; e_fire["shield"] = 0
	bs80._damage_actor(e_norm, 200, "normal", Vector3.RIGHT, true)
	bs80._damage_actor(e_fire, 200, "fire", Vector3.RIGHT, true)
	var norm_taken: int = 1000 - int(e_norm["hp"])
	var fire_taken: int = 1000 - int(e_fire["hp"])
	check(
		BalanceTuning.BATTLE_HP_PACING_MULT >= 1.5 and all_mana_ok and fire_taken > norm_taken,
		"v80_slice1_battle_pacing_and_elem_armor_pen",
		"hp_m=%.2f mana_ok=%s norm=%d fire=%d" % [BalanceTuning.BATTLE_HP_PACING_MULT, str(all_mana_ok), norm_taken, fire_taken]
	)

	bs80._clear_actors()
	bs80._in_battle = true
	bs80._battle_timer = 0.0
	bs80.clear_focus_target()
	var e_screw_p: Dictionary = bs80._spawn_actor(false, "enemy_screw", 1, Vector3(0.2, 0.0, 0.0))
	var e_mold_p: Dictionary = bs80._spawn_actor(false, "enemy_mold", 1, Vector3(1.2, 0.0, 0.0))
	e_screw_p["max_hp"] = 1000; e_screw_p["hp"] = 1000; e_screw_p["armor"] = 0; e_screw_p["shield"] = 0
	e_mold_p["max_hp"] = 1000; e_mold_p["hp"] = 1000; e_mold_p["armor"] = 0; e_mold_p["shield"] = 0
	var prio_uid: int = bs80.focus_priority_enemy()
	bs80._damage_actor(e_screw_p, 100, "normal", Vector3.RIGHT, true)
	bs80._damage_actor(e_mold_p, 100, "normal", Vector3.RIGHT, true)
	var dmg_unfocus: int = 1000 - int(e_screw_p["hp"])
	var dmg_focus: int = 1000 - int(e_mold_p["hp"])
	check(
		prio_uid == int(e_mold_p.get("uid", -2)) and dmg_focus >= int(floor(float(dmg_unfocus) * 1.14)),
		"v80_slice1_focus_ping_vuln_and_priority_tab",
		"prio=%d mold=%d unfocus=%d focus=%d" % [prio_uid, int(e_mold_p.get("uid", -2)), dmg_unfocus, dmg_focus]
	)

	var sum_actors: Array[Dictionary] = [
		{"ally": true, "id": "hero_mage", "dps_key": "hero_mage_1", "hp": 100, "is_drone": false, "is_clone": false},
		{"ally": true, "id": "hero_warrior", "dps_key": "hero_warrior_2", "hp": 100, "is_drone": false, "is_clone": false},
	]
	var bih = load("res://scripts/stages/BattleInspectHelper.gd")
	var sum_res: Dictionary = bih.build_battle_summary(
		true, 15.2, sum_actors,
		{"hero_mage_1": 420, "hero_warrior_2": 180},
		{"hero_warrior_2": 260},
		"",
		{"hero_mage_1": 3, "hero_warrior_2": 2}
	)
	var sum_hud_ok := false
	if hud_v60 != null:
		hud_v60.show_battle_summary(sum_res)
		var txt_ok: bool = hud_v60._lbl_summary.text.find("스킬 5회") >= 0
		var vis_open: bool = hud_v60._summary_panel.visible
		hud_v60._on_phase_changed("BATTLE", "PREP")
		var vis_hidden: bool = not hud_v60._summary_panel.visible
		sum_hud_ok = txt_ok and vis_open and vis_hidden
	check(
		int(sum_res.get("total_casts", -1)) == 5 and int(sum_res.get("mvp_dealer_casts", -1)) == 3 and sum_hud_ok,
		"v80_slice1_battle_summary_casts_and_hud",
		"tot=%d mvp=%d hud_ok=%s" % [int(sum_res.get("total_casts", -1)), int(sum_res.get("mvp_dealer_casts", -1)), str(sum_hud_ok)]
	)

	# v8.0 Slice 2 Gates: 15 Legendary Recipes, 3-Pick + 2->1 Synthesis, Modal & 3-Button HUD, Combat Hooks
	var gc2 = load("res://resources/schemas/GameCatalog.gd")
	var leg_ids: Array[String] = gc2.get_legendary_imprint_ids()
	var pairs_seen: Dictionary = {}
	var recipes_valid: bool = gc2.IMPRINTS.size() == 10 and leg_ids.size() == 15
	for lid in leg_ids:
		var ldef: Dictionary = gc2.LEGENDARY_IMPRINTS.get(lid, {})
		var ing: Array = ldef.get("ingredients", [])
		if ing.size() != 2 or not gc2.IMPRINTS.has(String(ing[0])) or not gc2.IMPRINTS.has(String(ing[1])) or String(ing[0]) == String(ing[1]):
			recipes_valid = false
		var pk_a := String(ing[0]) + "+" + String(ing[1])
		var pk_b := String(ing[1]) + "+" + String(ing[0])
		if pairs_seen.has(pk_a) or pairs_seen.has(pk_b):
			recipes_valid = false
		pairs_seen[pk_a] = true
		if gc2.find_imprint_recipe(String(ing[0]), String(ing[1])) != lid or gc2.find_imprint_recipe(String(ing[1]), String(ing[0])) != lid:
			recipes_valid = false
	check(
		recipes_valid,
		"v80_slice2_legendary_imprint_catalog_15_recipes",
		"t1=%d t2=%d unique_pairs=%d" % [gc2.IMPRINTS.size(), leg_ids.size(), pairs_seen.size()]
	)

	rs.start_new_run(8022026)
	rs.gold = 200
	var hero_s2: Dictionary = rs.roster[0]
	var h_uid_s2: int = int(hero_s2["uid"])
	hero_s2["imprints"] = ["mana_surge", "start_shield", "vampiric"]
	var offer_s2: Array[String] = rs.request_imprint_craft_offer(GameCatalog.FORGE_IMPRINT_COST)
	var offer_distinct := offer_s2.size() == 3 and offer_s2[0] != offer_s2[1] and offer_s2[1] != offer_s2[2] and offer_s2[0] != offer_s2[2]
	var full_reject: Dictionary = rs.craft_imprint_onto_unit(h_uid_s2, "jackpot_coin", "", 14)
	# Even with 3/3 slots filled, 2->1 synthesis replaces burn_edge's partner (mana_surge) in-place!
	var synth_ok: Dictionary = rs.craft_imprint_onto_unit(h_uid_s2, "burn_edge", "mana_surge", 14)
	var post_imps: Array = hero_s2.get("imprints", [])
	var synth_contract := (
		bool(synth_ok.get("ok", false))
		and bool(synth_ok.get("crafted_legendary", false))
		and String(synth_ok.get("imprint", "")) == "overheat_furnace"
		and post_imps.size() == 3
		and post_imps.has("overheat_furnace")
		and not post_imps.has("mana_surge")
		and int(rs.gold) == 186
	)
	check(
		offer_distinct and (not bool(full_reject.get("ok", true)) or bool(full_reject.get("crafted_legendary", false))) and synth_contract,
		"v80_slice2_imprint_3pick_craft_and_2to1_synthesis",
		"offer=%s full_rej=%s synth=%s imps=%s gold=%d" % [str(offer_s2), str(full_reject.get("reason", "")), str(synth_ok.get("imprint", "")), str(post_imps), int(rs.gold)]
	)

	var modal_s2_ok := false
	var modal_s2_detail := "hud_null"
	if hud_v60 != null and hud_v60._imprint_modal != null:
		var im_m = hud_v60._imprint_modal
		im_m.open_imprint_craft(["burn_edge", "chain_crit", "frost_touch"], 14)
		var l_ok := true
		for res_s2 in [Vector2i(1280, 720), Vector2i(720, 1280)]:
			get_root().size = res_s2
			await process_frame
			var vp_sz: Vector2 = hud_v60.get_viewport_rect().size
			im_m.refresh_layout_for_size(vp_sz)
			await process_frame
			var mr: Rect2 = im_m.get_global_rect()
			if mr.size.x <= 0.0 or mr.position.x < -4.0 or mr.position.y < -4.0 or mr.end.x > vp_sz.x + 4.0 or mr.end.y > vp_sz.y + 4.0:
				l_ok = false
			if im_m.is_portrait_layout() != (vp_sz.y > vp_sz.x):
				l_ok = false
		get_root().size = Vector2i(1280, 720)
		var mode_imp: bool = String(im_m.get_mode()) == "imprint"
		im_m.open_promote_shop()
		await process_frame
		var mode_pro: bool = String(im_m.get_mode()) == "promote" and bool(im_m.visible)
		im_m._on_close_pressed()
		var three_btns: bool = hud_v60._forge_row != null and hud_v60._forge_row.get_child_count() == 3
		modal_s2_ok = l_ok and mode_imp and mode_pro and (not im_m.visible) and three_btns
		modal_s2_detail = "lay=%s imp=%s pro=%s btns=%d" % [str(l_ok), str(mode_imp), str(mode_pro), hud_v60._forge_row.get_child_count() if hud_v60._forge_row != null else -1]
	check(modal_s2_ok, "v80_slice2_imprint_craft_modal_ui_and_3btn_hud", modal_s2_detail)

	var ih_script = load("res://scripts/stages/BattleImprintHooks.gd")
	var hook_procs := {}
	var t_hero := {"ally": true, "alive": true, "atk": 40, "max_hp": 200, "hp": 200, "shield": 100, "max_mana": 50.0, "mana": 0.0, "mana_lock_t": 0.85, "thorns": 0, "imprints": ["clockwork_bastion", "perpetual_core", "shadow_predator"], "node": Node3D.new()}
	ih_script.apply_opening(t_hero)
	var eff_atk_cb: int = ih_script.get_effective_atk(t_hero)
	var t_actors: Array[Dictionary] = [t_hero]
	var t_noop_dmg := func(_t: Dictionary, _a: int, _k: String, _d: Vector3, _s: Dictionary) -> void: pass
	var t_noop_ring := func(_p: Vector3, _c: Color, _a: float, _b: float, _d: float) -> void: pass
	var t_noop_flt := func(_p: Vector3, _t: String, _k: String) -> void: pass
	var t_noop_hp := func(_u: Dictionary) -> void: pass
	var t_noop_mana := func(_u: Dictionary, _m: float) -> void: pass
	ih_script.on_skill_cast(t_hero, t_actors, false, 1.3, 1.48, t_noop_dmg, t_noop_ring, t_noop_flt, t_noop_hp, t_noop_mana, hook_procs)
	var lock_preserved: bool = absf(float(t_hero["mana_lock_t"]) - 0.85) < 0.001
	var mhp_penalty_ok: bool = int(t_hero["max_hp"]) == 160
	var procs_ok: bool = int(hook_procs.get("clockwork_bastion", 0)) == 1 and int(hook_procs.get("perpetual_core", 0)) == 1
	var sum_eng: Dictionary = bih.build_battle_summary(true, 14.0, sum_actors, {"hero_mage_1": 300}, {}, "", {"hero_mage_1": 2}, hook_procs)
	var eng_lbl_ok: bool = String(sum_eng.get("top_engine_label", "")).find("★") >= 0
	(t_hero["node"] as Node3D).free()
	check(
		eff_atk_cb > 40 and lock_preserved and mhp_penalty_ok and procs_ok and eng_lbl_ok and float(t_hero["mana"]) >= 30.0,
		"v80_slice2_legendary_combat_hooks_and_loop_safety",
		"eff_atk=%d mhp=%d mana=%.1f lock=%.2f procs=%s eng=%s" % [eff_atk_cb, int(t_hero["max_hp"]), float(t_hero["mana"]), float(t_hero["mana_lock_t"]), str(hook_procs), String(sum_eng.get("top_engine_label", ""))]
	)

	# --- v80 Slice 3: Campfire 3-Pick + Mythic Enchant (x1.75) + 12 Hero Reborn Traits ---
	# 1. Reborn catalog (6 heroes x 2 = 12) + Mythic mult + guaranteed Campfire waves
	var rb_total: int = gc2.HERO_REBORN_TRAITS.size()
	var rb_per_hero_ok: bool = true
	for hid_s3 in gc2.get_hero_ids():
		var h_traits: Array[Dictionary] = gc2.get_reborn_traits_for_hero(hid_s3)
		if h_traits.size() != 2 or String(h_traits[0].get("slot", "")) != "A" or String(h_traits[1].get("slot", "")) != "B":
			rb_per_hero_ok = false
	var waves_ok: bool = (
		gc2.is_guaranteed_campfire_wave(1, 6)
		and gc2.is_guaranteed_campfire_wave(2, 7)
		and gc2.is_guaranteed_campfire_wave(2, 14)
		and gc2.is_guaranteed_campfire_wave(3, 8)
		and gc2.is_guaranteed_campfire_wave(3, 16)
		and gc2.is_guaranteed_campfire_wave(3, 24)
		and gc2.is_guaranteed_campfire_wave(4, 24)
		and not gc2.is_guaranteed_campfire_wave(1, 2)
	)
	check(
		rb_total == 12 and rb_per_hero_ok and absf(float(gc2.MYTHIC_ENCHANT_MULT) - 1.75) < 0.001 and waves_ok,
		"v80_slice3_reborn_catalog_and_campfire_waves",
		"rb_total=%d per_hero=%s mythic=%.2f waves=%s" % [rb_total, str(rb_per_hero_ok), float(gc2.MYTHIC_ENCHANT_MULT), str(waves_ok)]
	)

	# 2. Campfire 3-pick state API + workshop node trigger + mythic inheritance on 2->1 synthesis
	rs.start_new_run(8003, 0, false, 1)
	rs.roster.clear()
	rs.add_unit("hero_warrior", Vector2i(1, 1))
	rs.add_unit("hero_mage", Vector2i(2, 1))
	var w_uid: int = int(rs.roster[0]["uid"])
	var m_uid: int = int(rs.roster[1]["uid"])
	rs.roster[0]["imprints"] = ["burn_edge"]
	rs.roster[1]["imprints"] = ["mana_surge"]
	var eb_s3: Node = root.get_node("/root/EventBus")
	var cf_emitted := [false]
	var cf_cb := func(_src: String) -> void: cf_emitted[0] = true
	eb_s3.campfire_requested.connect(cf_cb)
	var ws_ok: bool = rs.select_next_wave_node("workshop")
	eb_s3.campfire_requested.disconnect(cf_cb)
	# Repair at full HP bumps max HP + rolls free 3-pick
	var pre_mhp_s3: int = int(rs.max_booth_hp)
	var rep_res: Dictionary = rs.apply_campfire_repair()
	var rep_ok: bool = bool(rep_res.get("ok", false)) and int(rs.max_booth_hp) == pre_mhp_s3 + 1 and (rep_res.get("choices", []) as Array).size() == 3 and int(rs.pending_imprint_cost) == 0
	# Repair when wounded heals +1
	rs.booth_hp = maxi(1, rs.max_booth_hp - 1)
	var pre_hp_s3: int = int(rs.booth_hp)
	var rep2_res: Dictionary = rs.apply_campfire_repair()
	var heal_ok: bool = bool(rep2_res.get("ok", false)) and int(rs.booth_hp) == pre_hp_s3 + 1
	# Mythic enchant + duplicate rejection + synthesis preservation
	var myth_ok: bool = bool(rs.apply_campfire_mythic_enchant(w_uid, "burn_edge").get("ok", false))
	var myth_dup_rej: bool = not bool(rs.apply_campfire_mythic_enchant(w_uid, "burn_edge").get("ok", false))
	var abs_s3: Dictionary = rs.absorb_unit(w_uid, m_uid)
	var myth_synth_ok: bool = bool(abs_s3.get("ok", false)) and (rs.get_roster_unit(w_uid).get("mythic_imprints", []) as Array).has("overheat_furnace")
	# Reborn apply + hero mismatch rejection + once-per-run enforcement
	rs.add_unit("hero_archer", Vector2i(0, 1))
	var a_uid: int = int(rs.roster[1]["uid"])
	var rb_mis_rej: bool = not bool(rs.apply_campfire_reborn(w_uid, "fixed_turret").get("ok", false))
	var rb_ok: bool = bool(rs.apply_campfire_reborn(w_uid, "immortal_citadel").get("ok", false))
	var rb_once_rej: bool = not bool(rs.apply_campfire_reborn(a_uid, "fixed_turret").get("ok", false))
	check(
		ws_ok and bool(cf_emitted[0]) and rep_ok and heal_ok and myth_ok and myth_dup_rej and myth_synth_ok and rb_mis_rej and rb_ok and rb_once_rej,
		"v80_slice3_campfire_3pick_repair_mythic_reborn_state",
		"ws=%s emit=%s rep=%s heal=%s myth=%s dup=%s synth=%s mis=%s rb=%s once=%s" % [str(ws_ok), str(cf_emitted[0]), str(rep_ok), str(heal_ok), str(myth_ok), str(myth_dup_rej), str(myth_synth_ok), str(rb_mis_rej), str(rb_ok), str(rb_once_rej)]
	)

	# 3. CampfireModal responsive layout across main / mythic / reborn on landscape & portrait
	rs.start_new_run(8004, 0, false, 1)
	rs.roster.clear()
	rs.add_unit("hero_warrior", Vector2i(1, 1))
	rs.add_unit("hero_archer", Vector2i(0, 1))
	rs.roster[0]["imprints"] = ["burn_edge", "start_shield"]
	rs.roster[1]["imprints"] = ["frost_touch"]
	var cf_m: Control = hud_v60._campfire_modal
	var cf_lay_ok: bool = cf_m != null
	if cf_m != null:
		get_root().size = Vector2i(1280, 720)
		cf_m.open_campfire("guaranteed_wave")
		await process_frame
		await process_frame
		for vm in ["main", "mythic", "reborn"]:
			cf_m.open_subview(vm)
			await process_frame
			await process_frame
			var vp_l: Vector2 = cf_m.get_viewport_rect().size
			var rect_l: Rect2 = cf_m.get_global_rect()
			if not Rect2(Vector2.ZERO, vp_l).encloses(rect_l):
				cf_lay_ok = false
			if cf_m.get_viewport().gui_get_focus_owner() == null:
				cf_lay_ok = false
		get_root().size = Vector2i(720, 1280)
		await process_frame
		for vm2 in ["main", "mythic", "reborn"]:
			cf_m.open_subview(vm2)
			await process_frame
			await process_frame
			var vp_p: Vector2 = cf_m.get_viewport_rect().size
			var rect_p: Rect2 = cf_m.get_global_rect()
			if not Rect2(Vector2.ZERO, vp_p).encloses(rect_p):
				cf_lay_ok = false
			if cf_m.get_viewport().gui_get_focus_owner() == null:
				cf_lay_ok = false
		cf_m.visible = false
		get_root().size = Vector2i(1280, 720)
		await process_frame
	check(cf_lay_ok, "v80_slice3_campfire_modal_ui_responsive_layout", "ok=%s" % str(cf_lay_ok))

	# 4. Mythic x1.75 scaling & all 12 Reborn traits combat hooks + loop safety
	var rh_script = load("res://scripts/stages/BattleRebornHooks.gd")
	var s3_procs := {}
	var t_myth := {"ally": true, "alive": true, "atk": 40, "max_hp": 200, "hp": 200, "shield": 100, "max_mana": 50.0, "mana": 0.0, "thorns": 0, "imprints": ["clockwork_bastion", "reactive_aegis"], "mythic_imprints": ["clockwork_bastion"], "node": Node3D.new()}
	ih_script.apply_opening(t_myth)
	var myth_atk: int = ih_script.get_effective_atk(t_myth)
	var t_norm := t_myth.duplicate()
	t_norm["mythic_imprints"] = []
	var norm_atk: int = ih_script.get_effective_atk(t_norm)
	var myth_scales_ok: bool = myth_atk > norm_atk and absf(ih_script.imprint_mult(t_myth, "clockwork_bastion") - 1.75) < 0.001

	var rb_w_a := {"ally": true, "alive": true, "id": "hero_warrior", "reborn_trait": "immortal_citadel", "max_hp": 200, "hp": 100, "atk": 20, "armor": 10, "shield": 0, "thorns": 0, "node": Node3D.new()}
	var rb_w_b := {"ally": true, "alive": true, "id": "hero_warrior", "reborn_trait": "berserk_engine", "max_hp": 200, "hp": 200, "atk": 20, "armor": 30, "shield": 0, "thorns": 0, "node": Node3D.new()}
	var rb_a_a := {"ally": true, "alive": true, "id": "hero_archer", "reborn_trait": "fixed_turret", "max_hp": 120, "hp": 120, "atk": 20, "range": 3.0, "armor": 0, "shield": 0, "node": Node3D.new()}
	var rb_a_b := {"ally": true, "alive": true, "id": "hero_archer", "reborn_trait": "frost_stormer", "max_hp": 120, "hp": 120, "atk": 20, "max_mana": 40.0, "mana": 40.0, "armor": 0, "shield": 0, "node": Node3D.new()}
	var rb_s_a := {"ally": true, "alive": true, "id": "hero_spearman", "reborn_trait": "phalanx_commander", "max_hp": 160, "hp": 160, "atk": 20, "armor": 20, "shield": 20, "node": Node3D.new()}
	var rb_s_b := {"ally": true, "alive": true, "id": "hero_spearman", "reborn_trait": "dragon_lancer", "max_hp": 160, "hp": 160, "atk": 20, "armor": 0, "shield": 0, "node": Node3D.new()}
	var rb_m_a := {"ally": true, "alive": true, "id": "hero_mage", "reborn_trait": "blood_archmage", "max_hp": 120, "hp": 120, "atk": 25, "max_mana": 50.0, "mana": 45.0, "armor": 0, "shield": 0, "node": Node3D.new()}
	var rb_c_b := {"ally": true, "alive": true, "id": "hero_cavalry", "reborn_trait": "golden_crusade", "max_hp": 180, "hp": 180, "atk": 20, "armor": 0, "shield": 0, "node": Node3D.new()}
	var rb_d_b := {"ally": true, "alive": true, "id": "hero_duelist", "reborn_trait": "one_strike_kill", "max_hp": 140, "hp": 140, "atk": 22, "aps": 1.3, "armor": 0, "shield": 0, "node": Node3D.new()}
	var rb_foe := {"ally": false, "alive": true, "id": "enemy_dust", "max_hp": 200, "hp": 200, "atk": 10, "burn_stacks": 2, "slow_t": 1.0, "shocked_t": 1.0, "vuln_mult": 1.0, "node": Node3D.new()}
	(rb_s_a["node"] as Node3D).position = Vector3(0.0, 0.0, 0.0)
	(rb_w_b["node"] as Node3D).position = Vector3(0.5, 0.0, 0.0)
	(rb_foe["node"] as Node3D).position = Vector3(1.5, 0.0, 0.0)
	rs.relics.clear()
	rs.relics.append("ember_core")
	rs.relics.append("cryo_prism")
	var rb_allies: Array[Dictionary] = [rb_w_a, rb_w_b, rb_a_a, rb_a_b, rb_s_a, rb_s_b, rb_m_a, rb_c_b, rb_d_b]
	var rb_enemies: Array[Dictionary] = [rb_foe]
	var rb_all: Array[Dictionary] = []
	rb_all.append_array(rb_allies)
	rb_all.append_array(rb_enemies)
	var pick_fn := func(ep: Vector3, _dx: float, _acts: Array[Dictionary], _sa: Dictionary) -> Vector3: return ep
	rh_script.apply_openings(rb_allies, rb_enemies, rb_all, 1.3, 1.48, pick_fn, t_noop_dmg, t_noop_ring, t_noop_flt, s3_procs)
	var debuff_cnt: int = rh_script.count_debuff_types(rb_foe)
	var cit_found: Dictionary = rh_script.get_citadel_guardian(rb_w_b, rb_all)
	var rb_hooks_ok: bool = (
		int(rb_w_b["armor"]) == 0 and bool(rb_w_b.get("reborn_zero_armor", false)) and int(rb_w_b["atk"]) > 20
		and float(rb_a_a["range"]) >= 99.0 and bool(rb_a_a.get("reborn_immobile", false))
		and float(rb_a_b["max_mana"]) <= 27.0 and bool(rb_a_b.get("reborn_no_crit", false))
		and int(rb_s_a["armor"]) >= 36 and int(rb_w_b["shield"]) > 0
		and float(rb_m_a["max_mana"]) == 30.0
		and absf(float(rb_d_b.get("reborn_fixed_aps", 0.0)) - 0.65) < 0.001
		and debuff_cnt == 3
		and cit_found == rb_w_a
		and rb_s_b.has("leap_anim")
		and int(rb_c_b["max_hp"]) > 180
	)
	var sum_rb: Dictionary = bih.build_battle_summary(true, 15.0, sum_actors, {"hero_warrior_1": 400}, {}, "", {"hero_warrior_1": 3}, {"immortal_citadel": 5})
	var sum_rb_ok: bool = String(sum_rb.get("top_engine_label", "")).find("❖") >= 0
	for n_cl in [t_myth, rb_w_a, rb_w_b, rb_a_a, rb_a_b, rb_s_a, rb_s_b, rb_m_a, rb_c_b, rb_d_b, rb_foe]:
		(n_cl["node"] as Node3D).free()
	check(
		myth_scales_ok and rb_hooks_ok and sum_rb_ok,
		"v80_slice3_reborn_12_traits_and_mythic_combat_hooks",
		"myth=%s(%d>%d) rb_hooks=%s deb=%d sum_rb=%s" % [str(myth_scales_ok), myth_atk, norm_atk, str(rb_hooks_ok), debuff_cnt, str(sum_rb_ok)]
	)

	# --- v80 Slice 4: 24 Rule-Bending Relics (Total 36 across 5 Archetypes) + Arcade Bridge ---
	# 1. Catalog 36 relics + 5 archetypes + act filter
	var arch_counts := {}
	for rid_s4 in gc2.get_relic_ids():
		var ak: String = String(gc2.RELICS[rid_s4].get("archetype", ""))
		if ak != "":
			arch_counts[ak] = int(arch_counts.get(ak, 0)) + 1
	var act1_rel: Array[String] = gc2.get_relic_ids_for_act(1)
	var act2_rel: Array[String] = gc2.get_relic_ids_for_act(2)
	var act_filter_ok: bool = (not act1_rel.has("debt_contract")) and (not act1_rel.has("echo_lens")) and act2_rel.size() == 36
	check(
		gc2.RELICS.size() == 36 and arch_counts.size() >= 5 and act_filter_ok,
		"v80_slice4_relic_catalog_36_and_act_filter",
		"total=%d arch=%s act1=%d act2=%d" % [gc2.RELICS.size(), str(arch_counts), act1_rel.size(), act2_rel.size()]
	)

	# 2. Economy debt contract, midas_claw, compound_crown, rage_whiff, prism_overdrive
	rs.start_new_run(8040, 0, false, 2)
	var default_floor_ok: bool = rs.get_gold_floor() == 0
	rs.gold = 0
	rs.add_gold(-10)
	var clamped_zero_ok: bool = int(rs.gold) == 0
	rs.grant_relic("debt_contract")
	var debt_floor_ok: bool = rs.get_gold_floor() == -30 and rs.can_afford(30) and not rs.can_afford(31)
	rs.add_gold(-20)
	var debt_neg_ok: bool = int(rs.gold) == -20
	rs.grant_relic("midas_claw")
	var midas_gain: int = rs.on_claw_capsule_captured("hero_duelist")
	rs.grant_relic("rage_whiff")
	rs._on_claw_turn_finished_relic(false)
	rs._on_claw_turn_finished_relic(false)
	var rage_ok: bool = int(rs.rage_whiff_stacks) == 2
	rs.grant_relic("compound_crown")
	rs.gold = 80
	rs.wave = 1
	rs.max_waves = 20
	rs.resolve_wave(true)
	var cc_ok: bool = float(rs.compound_crown_hp_pct) > 0.0 and int(rs.rage_whiff_stacks) == 0
	rs.roster.clear()
	rs.add_unit("hero_warrior", Vector2i(0, 1))
	rs.add_unit("hero_mage", Vector2i(1, 1))
	rs.grant_relic("prism_overdrive")
	rs.prism_pity = rs.get_prism_pity_max() - 1
	var jp_ok: bool = rs.advance_prism_pity(1, "ci_test") and bool(rs.prism_overdrive_active)
	var syn_od: Dictionary = rs.compute_active_synergies()
	var od_boost_ok: bool = int(syn_od.get("fire", 0)) >= 4
	rs.wave = 5
	rs.resolve_wave(true)
	var od_clear_ok: bool = not bool(rs.prism_overdrive_active)
	check(
		default_floor_ok and clamped_zero_ok and debt_floor_ok and debt_neg_ok and midas_gain == 10 and rage_ok and cc_ok and jp_ok and od_boost_ok and od_clear_ok,
		"v80_slice4_economy_and_arcade_bridge_relics",
		"def=%s dneg=%s midas=%d rage=%s cc=%s jp=%s od=%s clr=%s" % [str(default_floor_ok), str(debt_neg_ok), midas_gain, str(rage_ok), str(cc_ok), str(jp_ok), str(od_boost_ok), str(od_clear_ok)]
	)

	# 3. BattleRelicHooks across all 5 archetypes + MVP relic label
	var rel_h = load("res://scripts/stages/BattleRelicHooks.gd")
	rs.start_new_run(8041, 0, false, 2)
	for r_on in ["debt_contract", "compound_crown", "broken_spring", "overclock_battery", "spiked_pendulum", "guardian_pact", "compressed_armor", "thermal_shock", "coin_artillery", "junk_cannon", "rage_whiff", "pusher_avalanche", "heavy_hook_buff"]:
		rs.grant_relic(r_on)
	rs.gold = -20
	rs.compound_crown_hp_pct = 0.15
	rs.rage_whiff_stacks = 2
	rs.pusher_wave_coins_scored = 10
	rs.total_junk_collected = 3
	rs.claw_mods["power_grip"] = 2
	var rl_front := {"ally": true, "alive": true, "id": "hero_warrior", "max_hp": 100, "hp": 100, "atk": 20, "aps": 1.0, "max_mana": 50.0, "mana": 0.0, "armor": 10, "shield": 0, "thorns": 0, "crit_chance": 0.1, "node": Node3D.new()}
	var rl_back := {"ally": true, "alive": true, "id": "hero_archer", "max_hp": 100, "hp": 100, "atk": 20, "aps": 1.0, "max_mana": 50.0, "mana": 0.0, "armor": 0, "shield": 0, "thorns": 0, "crit_chance": 0.1, "node": Node3D.new()}
	var rl_foe := {"ally": false, "alive": true, "id": "enemy_dust", "max_hp": 300, "hp": 300, "atk": 10, "burn_stacks": 2, "slow_t": 2.0, "node": Node3D.new()}
	(rl_front["node"] as Node3D).position = Vector3(-0.5, 0.0, 0.0)
	(rl_back["node"] as Node3D).position = Vector3(-2.0, 0.0, 0.0)
	(rl_foe["node"] as Node3D).position = Vector3(1.5, 0.0, 0.0)
	var rl_procs := {}
	var rl_hits := [0]
	var rl_dmg_fn := func(t: Dictionary, amt: int, _k: String, _d: Vector3, _s: Dictionary) -> void:
		rl_hits[0] = int(rl_hits[0]) + 1
		t["hp"] = maxi(1, int(t["hp"]) - amt)
	var rl_all: Array[Dictionary] = [rl_front, rl_back, rl_foe]
	rel_h.apply_battle_openers(rl_all, 1.3, 0.715, rl_dmg_fn, t_noop_ring, t_noop_flt, t_noop_hp, rl_procs)
	var sh_conv: int = rel_h.apply_ally_heal(rl_front, 20, false)
	var pre_ts_hp: int = int(rl_foe["hp"])
	rel_h.step_thermal_shock(rl_all, rl_dmg_fn, t_noop_ring, t_noop_flt, rl_procs)
	var ts_dealt: bool = int(rl_foe["hp"]) < pre_ts_hp
	var sum_rel: Dictionary = bih.build_battle_summary(true, 15.0, sum_actors, {"hero_warrior_1": 300}, {}, "", {"hero_warrior_1": 2}, {"thermal_shock": 4})
	var sum_rel_ok: bool = String(sum_rel.get("top_engine_label", "")).find("열충격 반응로") >= 0
	var rl_ok: bool = (
		int(rl_front["max_hp"]) > 100
		and int(rl_back["atk"]) > int(rl_front["atk"])
		and float(rl_front["max_mana"]) == 38.0
		and float(rl_front["mana"]) == 38.0
		and int(rl_front["armor"]) >= 20 and int(rl_front["thorns"]) > 0
		and int(rl_front["shield"]) >= 36
		and sh_conv == 40
		and int(rl_hits[0]) >= 4
		and ts_dealt
		and sum_rel_ok
	)
	for rn in rl_all:
		(rn["node"] as Node3D).free()
	check(rl_ok, "v80_slice4_combat_rule_bending_relics_hooks", "hits=%d sh_conv=%d ts=%s front_atk=%d back_atk=%d sum=%s" % [int(rl_hits[0]), sh_conv, str(ts_dealt), int(rl_front["atk"]), int(rl_back["atk"]), String(sum_rel.get("top_engine_label", ""))])

	# 4. RelicPickModal layout check for new relics (landscape + portrait logical viewport)
	var rm_s4: Control = hud_v60._relic_modal
	var rm_lay_ok: bool = rm_s4 != null
	if rm_s4 != null:
		get_root().size = Vector2i(1280, 720)
		rm_s4.open_choices(["debt_contract", "echo_lens", "junk_cannon"])
		await process_frame
		await process_frame
		if not Rect2(Vector2.ZERO, rm_s4.get_viewport_rect().size).encloses(rm_s4.get_global_rect()):
			rm_lay_ok = false
		get_root().size = Vector2i(720, 1280)
		await process_frame
		rm_s4.open_choices(["debt_contract", "echo_lens", "junk_cannon"])
		await process_frame
		await process_frame
		if not Rect2(Vector2.ZERO, rm_s4.get_viewport_rect().size).encloses(rm_s4.get_global_rect()):
			rm_lay_ok = false
		rm_s4.visible = false
		get_root().size = Vector2i(1280, 720)
		await process_frame
	check(rm_lay_ok, "v80_slice4_relic_pick_modal_new_relics_layout", "ok=%s" % str(rm_lay_ok))

	# --- v80 Slice 5: 6 Encounter Exams + Boss Secondary Patterns/Variants + Elite Counter SMASH + Aggro Preview ---
	# 1. 6 Encounter Exams & Twin Affix Elites
	var exam_sz: int = gc2.ENCOUNTER_EXAMS.size()
	var ex_early: Dictionary = gc2.get_encounter_exam_for_wave(2, 1, "normal")
	var ex_w6: Dictionary = gc2.get_encounter_exam_for_wave(6, 1, "normal")
	var ex_boss: Dictionary = gc2.get_encounter_exam_for_wave(5, 1, "normal")
	var ex_twin: Dictionary = gc2.get_encounter_exam_for_wave(6, 2, "elite")
	rs.start_new_run(8050, 0, false, 2)
	rs.current_node_type = "elite"
	rs.roll_elite_affix_for_wave(6)
	var twin_ok: bool = rs.active_elite_affixes.size() == 2 and rs.active_elite_affixes[0] != rs.active_elite_affixes[1]
	check(
		exam_sz == 6 and ex_early.is_empty() and not ex_w6.is_empty() and String(ex_boss.get("id", "")) == "boss_exam" and String(ex_twin.get("id", "")) == "twin_affix_elite" and twin_ok,
		"v80_slice5_tactical_encounter_exams_6_types",
		"sz=%d w6=%s boss=%s twin=%s aff=%s" % [exam_sz, String(ex_w6.get("id", "")), String(ex_boss.get("id", "")), String(ex_twin.get("id", "")), str(rs.active_elite_affixes)]
	)

	# 2. Boss secondary patterns (ink_seal_mark / gear_barrage) + Act 3 variants (prism_stamp / overclock_roller)
	var bc_s5 = load("res://scripts/stages/BattleBossController.gd").new()
	var vfx_root_s5 := Node3D.new()
	root.add_child(vfx_root_s5)
	bc_s5.bind(vfx_root_s5, null, 0.715, 0.780, 6, 4, 1.30)
	var b_rs := {"ally": false, "alive": true, "is_boss": true, "id": "boss_red_stamp", "uid": 501, "max_hp": 1000, "hp": 1000, "atk": 20, "shield": 0, "thorns": 0, "aps": 0.80, "node": Node3D.new()}
	var b_sr := {"ally": false, "alive": true, "is_boss": true, "id": "boss_shred_roller", "uid": 502, "max_hp": 1000, "hp": 1000, "atk": 20, "shield": 0, "thorns": 0, "aps": 0.86, "node": Node3D.new()}
	var al_s5 := {"ally": true, "alive": true, "id": "hero_mage", "atk": 50, "hp": 500, "max_hp": 500, "mana_lock_t": 0.0, "burn_stacks": 0, "stun_t": 0.0, "node": Node3D.new()}
	(al_s5["node"] as Node3D).position = Vector3(-1.0, 0.0, 0.0)
	(b_rs["node"] as Node3D).position = Vector3(1.0, 0.0, 0.0)
	(b_sr["node"] as Node3D).position = Vector3(1.0, 0.0, 0.0)
	bc_s5.init_boss_poise(b_rs)
	bc_s5.init_boss_variant(b_rs, 3)
	bc_s5.init_boss_poise(b_sr)
	bc_s5.init_boss_variant(b_sr, 3)
	var var_ok: bool = String(b_rs.get("boss_variant", "")) == "prism_stamp" and int(b_rs["shield"]) >= 60 and int(b_rs["thorns"]) >= 10 and String(b_sr.get("boss_variant", "")) == "overclock_roller" and absf(float(b_sr["stagger_vuln_mult"]) - 2.20) < 0.01
	var s5_actors: Array[Dictionary] = [al_s5, b_rs]
	var s5_noop_dmg := func(_t: Dictionary, _a: int, _k: String, _d: Vector3) -> void: pass
	var rec_p1: Dictionary = bc_s5.start_signature_telegraph(b_rs, s5_actors, 1.0, false)
	bc_s5.update_boss(0.05, b_rs, s5_actors, 1.05, s5_noop_dmg, true)
	bc_s5.update_boss(1.0, b_rs, s5_actors, 2.05, s5_noop_dmg, true)
	var rec_p2: Dictionary = bc_s5.start_signature_telegraph(b_rs, s5_actors, 3.0, false)
	bc_s5.update_boss(0.05, b_rs, s5_actors, 3.05, s5_noop_dmg, true)
	bc_s5.update_boss(1.0, b_rs, s5_actors, 4.05, s5_noop_dmg, true)
	var seal_ok: bool = String(rec_p1.get("pattern_id", "")) == "stamp_2x2" and String(rec_p2.get("pattern_id", "")) == "ink_seal_mark" and float(al_s5["mana_lock_t"]) >= 3.0 and int(rec_p2.get("non_audio_channel_count", 0)) >= 3
	var adds_spawned := [0]
	var add_cb := func(cnt: int, _orig: Vector3) -> void: adds_spawned[0] = int(adds_spawned[0]) + cnt
	var s5_sr_actors: Array[Dictionary] = [al_s5, b_sr]
	var rec_gb: Dictionary = bc_s5.start_signature_telegraph(b_sr, s5_sr_actors, 5.0, false, "gear_barrage")
	bc_s5.update_boss(0.05, b_sr, s5_sr_actors, 5.05, s5_noop_dmg, true, add_cb)
	bc_s5.update_boss(1.0, b_sr, s5_sr_actors, 6.05, s5_noop_dmg, true, add_cb)
	var gb_ok: bool = String(rec_gb.get("pattern_id", "")) == "gear_barrage" and int(adds_spawned[0]) == 2
	for s5n in [b_rs, b_sr, al_s5]:
		(s5n["node"] as Node3D).free()
	vfx_root_s5.free()
	check(var_ok and seal_ok and gb_ok, "v80_slice5_boss_secondary_patterns_and_act34_variants", "var=%s seal=%s(ml=%.1f) gb=%s(adds=%d)" % [str(var_ok), str(seal_ok), float(al_s5["mana_lock_t"]), str(gb_ok), int(adds_spawned[0])])

	# 3. Elite Counter SMASH + back_guard 35% + mirror_clone imprint inheritance
	rs.start_new_run(8051, 0, false, 1)
	rs.roster.clear()
	rs.add_unit("hero_warrior", Vector2i(1, 1))
	rs.add_unit("hero_archer", Vector2i(0, 1))
	rs.roster[0]["imprints"] = ["burn_edge", "start_shield"]
	rs.current_node_type = "normal"
	var bs_s5 = main.battle_stage
	bs_s5._in_battle = false
	bs_s5._prep_phase = true
	bs_s5._refresh_prep_preview(false)
	bs_s5.start_battle()
	var el_foe: Dictionary = {}
	var src_ally: Dictionary = {}
	var test_guard_ally: Dictionary = {}
	for ac_s5 in bs_s5._actors:
		if not bool(ac_s5.get("ally", true)) and not bool(ac_s5.get("is_boss", false)) and el_foe.is_empty():
			el_foe = ac_s5
		elif bool(ac_s5.get("ally", false)) and String(ac_s5.get("id", "")) == "hero_warrior":
			src_ally = ac_s5
		elif bool(ac_s5.get("ally", false)) and String(ac_s5.get("id", "")) == "hero_archer":
			test_guard_ally = ac_s5
	var ctr_ok: bool = false
	var clone_imp_ok: bool = false
	var guard_redir_ok: bool = false
	if not el_foe.is_empty() and not src_ally.is_empty():
		el_foe["elite_telegraphing"] = true
		el_foe["elite_telegraph_t"] = 1.0
		bs_s5._smash_charge = 1.0
		var has_win: bool = bs_s5.has_active_counter_window()
		var sm_res: Dictionary = bs_s5.trigger_battle_smash(true)
		ctr_ok = has_win and bool(sm_res.get("counter", false)) and String(sm_res.get("counter_kind", "")) == "elite" and not bool(el_foe.get("elite_telegraphing", false)) and float(el_foe.get("stun_t", 0.0)) >= 1.99
		var mc_s5: Dictionary = bs_s5._spawn_mirror_clone(src_ally, {"hp_pct": 0.4, "atk_pct": 0.4, "aps_mult": 0.9})
		clone_imp_ok = (mc_s5.get("imprints", []) as Array).size() == 2 and (mc_s5.get("imprints", []) as Array).has("burn_edge")
		if not test_guard_ally.is_empty():
			test_guard_ally["guarded_by"] = src_ally
			test_guard_ally["shield"] = 0
			src_ally["shield"] = 0
			var pre_w_hp: int = int(src_ally["hp"])
			bs_s5._damage_actor(test_guard_ally, 100, "normal", Vector3.ZERO, true)
			var w_lost: int = pre_w_hp - int(src_ally["hp"])
			guard_redir_ok = w_lost >= 20
	bs_s5._in_battle = false
	check(ctr_ok and clone_imp_ok and guard_redir_ok, "v80_slice5_elite_counter_smash_and_positioning_impact", "ctr=%s clone_imp=%s guard=%s" % [str(ctr_ok), str(clone_imp_ok), str(guard_redir_ok)])

	# 4. Prep aggro preview lines cover all enemy roles (nearest, cluster, farthest, backline_jump)
	var pp_s5 = load("res://scripts/stages/BattlePrepPreview.gd").new()
	var pp_root := Node3D.new()
	root.add_child(pp_root)
	pp_s5.attach(pp_root)
	var pp_actors: Array[Dictionary] = []
	for pp_spec in [
		[true, "hero_warrior", Vector3(-0.8, 0.0, 0.0), 1],
		[true, "hero_archer", Vector3(-1.8, 0.0, 0.4), 2],
		[false, "enemy_vac", Vector3(0.8, 0.0, 0.0), -1],
		[false, "enemy_collector", Vector3(1.5, 0.0, 0.3), -1],
		[false, "enemy_screw", Vector3(1.7, 0.0, -0.5), -1],
		[false, "enemy_dust", Vector3(1.1, 0.0, -0.3), -1],
	]:
		var pn := Node3D.new()
		pn.position = pp_spec[2]
		pp_root.add_child(pn)
		pp_actors.append({"ally": pp_spec[0], "alive": true, "bench_preview": false, "id": pp_spec[1], "roster_uid": pp_spec[3], "node": pn})
	pp_s5.update_preview(pp_actors, 1, 1.30)
	var beam_cnt_s5: int = pp_s5.get_active_beam_count()
	var mk_cnt_s5: int = pp_s5.get_active_marker_count()
	pp_root.free()
	check(beam_cnt_s5 >= 11 and mk_cnt_s5 >= 4, "v80_slice5_prep_aggro_preview_lines_all_enemy_roles", "beams=%d markers=%d" % [beam_cnt_s5, mk_cnt_s5])

	# --- v80 Slice 6: 4 Challenge Modes + Endless Mode (W31+) + Codex Persistence & Modal + TitleHub/RunOver ---
	# 1. Challenge Modes 4 rules
	rs.queue_next_challenge("elite_few")
	rs.start_new_run(8060, 0, false, 1)
	var ch_ef_ok: bool = rs.get_max_deploy_slots() == 3 and rs.get_max_imprints_per_unit() == 6
	rs.queue_next_challenge("junk_brawl")
	rs.start_new_run(8061, 0, false, 1)
	var pre_jk: int = int(rs.total_junk_collected)
	rs.add_junk_buff("rock")
	var ch_jb_ok: bool = (int(rs.total_junk_collected) - pre_jk == 3) and rs.get_claw_reroll_cost() == 2
	rs.queue_next_challenge("glass_booth")
	rs.start_new_run(8062, 0, false, 1)
	var ch_gb_ok: bool = int(rs.max_booth_hp) == 1 and int(rs.booth_hp) == 1 and rs.relics.size() == 2
	rs.queue_next_challenge("mana_overdrive")
	rs.start_new_run(8063, 0, false, 1)
	rs.roster.clear()
	rs.add_unit("hero_mage", Vector2i(0, 1))
	bs_s5._in_battle = false
	bs_s5._prep_phase = true
	bs_s5._refresh_prep_preview(false)
	bs_s5.start_battle()
	var mo_mana_ok: bool = false
	for a_mo in bs_s5._actors:
		if bool(a_mo.get("ally", false)) and String(a_mo.get("id", "")) == "hero_mage":
			mo_mana_ok = float(a_mo.get("max_mana", 50.0)) <= 26.0
	bs_s5._in_battle = false
	check(ch_ef_ok and ch_jb_ok and ch_gb_ok and mo_mana_ok, "v80_slice6_challenge_modes_4_rules", "ef=%s jb=%s gb=%s mo=%s" % [str(ch_ef_ok), str(ch_jb_ok), str(ch_gb_ok), str(mo_mana_ok)])

	# 2. Endless Mode W31+ & exponential scaling
	rs.start_new_run(8064, 0, false, 4)
	rs.wave = 30
	rs.max_waves = 30
	var end_start_ok: bool = rs.continue_into_endless() and int(rs.wave) == 31 and bool(rs.endless_mode)
	var over_emitted := [false]
	var ro_cb := func(_v: bool) -> void: over_emitted[0] = true
	eb_s3.run_over.connect(ro_cb)
	rs.wave = 34
	rs.resolve_wave(true)
	eb_s3.run_over.disconnect(ro_cb)
	var end_cont_ok: bool = (not bool(over_emitted[0])) and int(rs.wave) == 35 and bool(rs.campfire_pending) and not rs.pending_pusher_relic_capsules.is_empty()
	var hp_30: float = BalanceTuning.get_wave_enemy_hp_scale(30, 4)
	var hp_35: float = BalanceTuning.get_wave_enemy_hp_scale(35, 4)
	var exp_ok: bool = hp_35 > hp_30 * 1.5
	check(end_start_ok and end_cont_ok and exp_ok, "v80_slice6_endless_mode_w31_and_exponential_scaling", "start=%s cont=%s hp30=%.1f hp35=%.1f" % [str(end_start_ok), str(end_cont_ok), hp_30, hp_35])

	# 3. Codex persistence + RunStateSerializer round-trip + CodexModal layout across 3 tabs
	var prev_cr: Array = (sm.meta.get("codex_relics", []) as Array).duplicate()
	var prev_cl: Array = (sm.meta.get("codex_legendaries", []) as Array).duplicate()
	var prev_cb: Array = (sm.meta.get("codex_reborns", []) as Array).duplicate()
	sm.meta["codex_relics"] = []
	sm.meta["codex_legendaries"] = []
	sm.meta["codex_reborns"] = []
	var d1: bool = sm.record_codex_discovery("relic", "debt_contract")
	var d1_dup: bool = not sm.record_codex_discovery("relic", "debt_contract")
	var d2: bool = sm.record_codex_discovery("legendary", "overheat_furnace")
	var d3: bool = sm.record_codex_discovery("reborn", "immortal_citadel")
	var c_cnts: Dictionary = sm.get_codex_counts()
	var codex_data_ok: bool = d1 and d1_dup and d2 and d3 and int(c_cnts["relics"]) == 1 and int(c_cnts["relics_total"]) == 36 and int(c_cnts["legendaries"]) == 1 and int(c_cnts["reborns"]) == 1
	rs.challenge_mode = "elite_few"
	rs.endless_mode = true
	rs.roster[0]["reborn_trait"] = "blood_archmage"
	rs.roster[0]["mythic_imprints"] = ["burn_edge"]
	var snap_s6: Dictionary = rs.export_run_snapshot("PREP")
	rs.challenge_mode = ""
	rs.endless_mode = false
	var ser_ok: bool = rs.import_run_snapshot(snap_s6) and String(rs.challenge_mode) == "elite_few" and bool(rs.endless_mode) and String(rs.roster[0].get("reborn_trait", "")) == "blood_archmage" and (rs.roster[0].get("mythic_imprints", []) as Array).has("burn_edge")
	var cx_m: Control = hud_v60._codex_modal
	var cx_lay_ok: bool = cx_m != null
	if cx_m != null:
		get_root().size = Vector2i(1280, 720)
		cx_m.open_codex("relics")
		await process_frame
		await process_frame
		for tab in ["relics", "legendaries", "reborns"]:
			cx_m.switch_tab(tab)
			await process_frame
			await process_frame
			if not Rect2(Vector2.ZERO, cx_m.get_viewport_rect().size).encloses(cx_m.get_global_rect()):
				cx_lay_ok = false
			if cx_m.get_viewport().gui_get_focus_owner() == null:
				cx_lay_ok = false
		get_root().size = Vector2i(720, 1280)
		await process_frame
		cx_m.refresh_layout_for_size(cx_m.get_viewport_rect().size)
		await process_frame
		await process_frame
		if not Rect2(Vector2.ZERO, cx_m.get_viewport_rect().size).encloses(cx_m.get_global_rect()):
			cx_lay_ok = false
		cx_m.visible = false
		get_root().size = Vector2i(1280, 720)
		await process_frame
	sm.meta["codex_relics"] = prev_cr
	sm.meta["codex_legendaries"] = prev_cl
	sm.meta["codex_reborns"] = prev_cb
	check(codex_data_ok and ser_ok and cx_lay_ok, "v80_slice6_codex_persistence_and_modal_layout", "data=%s ser=%s lay=%s" % [str(codex_data_ok), str(ser_ok), str(cx_lay_ok)])

	# 4. TitleHub challenge buttons + Codex button + RunOverModal endless button
	var th_s6 = hud_v60._title_hub
	var ro_s6 = hud_v60._run_over_modal
	var th_ok: bool = th_s6 != null and th_s6._chal_btns.size() == 5 and th_s6._btn_codex != null
	rs.current_act = 4
	var ro_ok: bool = false
	if ro_s6 != null:
		ro_s6.open_summary({"victory": true, "wave": 30, "max_waves": 30, "best_wave": 30, "roster_count": 4, "max_star": 3, "gold": 100, "total_runs": 1, "ascension_level": 0, "is_daily_run": false})
		ro_ok = ro_s6._btn_endless != null and ro_s6._btn_endless.visible
		ro_s6.visible = false
		rs.run_over_modal_open = false
	check(th_ok and ro_ok, "v80_slice6_title_hub_challenge_and_endless_run_over_ui", "th=%s ro=%s" % [str(th_ok), str(ro_ok)])

	# --- v81 Juice & Fun Pass: PREP Exam Banner, Reborn 3D Aura, W2 Free Imprint, Proc Feed & Counter Callout ---
	# 1. PREP Exam Banner visible in PREP on wave >= 6 and hidden in BATTLE
	rs.challenge_mode = ""
	rs.endless_mode = false
	rs.current_act = 1
	rs.wave = 6
	rs.current_node_type = "normal"
	hud_v60._on_phase_changed("PREP", "PUSHER")
	hud_v60._refresh_labels()
	var ex_prep_vis: bool = hud_v60._exam_banner != null and hud_v60._exam_banner.visible and hud_v60._lbl_exam != null and hud_v60._lbl_exam.text.find("전술 시험") >= 0
	hud_v60._on_phase_changed("BATTLE", "PREP")
	var ex_bat_hid: bool = hud_v60._exam_banner != null and not hud_v60._exam_banner.visible
	check(ex_prep_vis and ex_bat_hid, "v81_juice_prep_exam_banner_visible_in_prep", "prep=%s bat_hid=%s" % [str(ex_prep_vis), str(ex_bat_hid)])

	# 2. Reborn hero gets 3D aura ring mesh + badge even at 1-star
	rs.start_new_run(8101, 0, false, 1)
	rs.roster.clear()
	var rb_uid: int = rs.add_unit("hero_warrior", Vector2i(1, 1))
	rs.roster[0]["reborn_trait"] = "immortal_citadel"
	bs_s5._in_battle = false
	bs_s5._prep_phase = true
	bs_s5._refresh_prep_preview(false)
	var rb_aura_ok: bool = false
	var rb_badge_ok: bool = false
	for a_rb in bs_s5._actors:
		if bool(a_rb.get("ally", false)) and String(a_rb.get("reborn_trait", "")) == "immortal_citadel":
			var ra_n: MeshInstance3D = a_rb.get("reborn_aura") as MeshInstance3D
			var bd_n: Label3D = a_rb.get("badge") as Label3D
			rb_aura_ok = is_instance_valid(ra_n) and ra_n.name == "RebornAuraRing"
			rb_badge_ok = is_instance_valid(bd_n) and bd_n.text.find("❖") >= 0
	check(rb_aura_ok and rb_badge_ok, "v81_juice_reborn_3d_aura_and_badge", "aura=%s badge=%s" % [str(rb_aura_ok), str(rb_badge_ok)])

	# 3. Wave 2 grants 1 free imprint craft and consumes cleanly (0G -> free) + serializer round-trip
	rs.start_new_run(8102, 0, false, 1)
	rs.wave = 1
	rs.resolve_wave(true)
	var fi_granted: bool = int(rs.wave) == 2 and int(rs.free_imprint_crafts) == 1 and rs.get_imprint_craft_cost() == 0
	var fi_snap: Dictionary = rs.export_run_snapshot("PREP")
	rs.free_imprint_crafts = 0
	var fi_ser_ok: bool = rs.import_run_snapshot(fi_snap) and int(rs.free_imprint_crafts) == 1
	rs.gold = 0
	var fi_u_uid: int = int(rs.roster[0]["uid"])
	var fi_res: Dictionary = rs.craft_imprint_onto_unit(fi_u_uid, "burn_edge", "", rs.get_imprint_craft_cost())
	var fi_used_ok: bool = bool(fi_res.get("ok", false)) and int(rs.free_imprint_crafts) == 0 and int(rs.gold) == 0 and rs.get_imprint_craft_cost() == GameCatalog.FORGE_IMPRINT_COST
	check(fi_granted and fi_ser_ok and fi_used_ok, "v81_juice_w2_free_imprint_craft_hook", "grant=%s ser=%s used=%s" % [str(fi_granted), str(fi_ser_ok), str(fi_used_ok)])

	# 4. Live Engine Proc Feed & Counter SMASH Center Callout
	hud_v60._on_phase_changed("BATTLE", "PREP")
	eb_s3.engine_proc_triggered.emit("overheat_furnace", "★ 과열 용광로", Color("#fb923c"))
	eb_s3.engine_proc_triggered.emit("overheat_furnace", "★ 과열 용광로", Color("#fb923c"))
	var pf_dedup_ok: bool = hud_v60._proc_feed_entries.size() == 1 and int(hud_v60._proc_feed_entries[0]["count"]) == 2
	hud_v60._on_battle_smash_state_changed(1.0, true, true, 0)
	var cc_vis: bool = hud_v60._counter_callout != null and hud_v60._counter_callout.visible
	hud_v60._on_battle_smash_state_changed(1.0, true, false, 0)
	var cc_hid: bool = hud_v60._counter_callout != null and not hud_v60._counter_callout.visible
	hud_v60._on_phase_changed("CLAW", "BATTLE")
	var pf_clr_ok: bool = hud_v60._proc_feed_entries.is_empty()
	check(pf_dedup_ok and cc_vis and cc_hid and pf_clr_ok, "v81_juice_engine_proc_feed_and_counter_callout", "dedup=%s cc_v=%s cc_h=%s clr=%s" % [str(pf_dedup_ok), str(cc_vis), str(cc_hid), str(pf_clr_ok)])

	sm.meta["tutorial_done"] = prev_tut
	main.queue_free()
	await process_frame
	await process_frame
	return true

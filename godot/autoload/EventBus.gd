extends Node

## Global decoupled signal bus connecting ClawStage, PusherStage, BattleStage, CameraRig, and HUD.

# Phase lifecycle
signal phase_requested(phase_name: String)
signal phase_changed(new_phase: String, prev_phase: String)

# Claw arcade events
signal claw_drop_started()
signal claw_clamp_started()
signal claw_grab_feedback(strength: float, world_pos: Vector3)
signal prize_captured(capsule_spec: Dictionary)
signal claw_turn_finished(captured: bool)
signal claw_turn_timer_updated(time_left: float, max_time: float)
signal claw_side_view_toggled(is_side: bool)
signal claw_view_mode_changed(mode: int)
signal claw_shake_requested()
signal claw_tilt_state_changed(strikes: int, locked_time: float)
signal claw_voltage_updated(is_low: bool, weak_prong_idx: int, voltage_ratio: float)

# Pusher arcade events
signal pusher_drop_requested(bundle: Dictionary)
signal pusher_coin_scored(gold_amount: int)
signal pusher_orb_scored(orb_type: String)
signal pusher_fragment_scored()
signal pusher_claw_part_scored()
signal pusher_mini_figure_scored()
signal pusher_fever_changed(active: bool, gauge: float)
signal pusher_items_changed()
signal pusher_drops_changed(drops_left: int, max_drops: int)
signal claw_part_pick_requested()

# Battle & Run events
signal unit_acquired(unit_id: String, star_merged: bool)
signal unit_inspected(info: Dictionary)
signal roster_changed()
signal battle_start_requested()
signal battle_finished(victory: bool, damage_dealt: int)
signal wave_changed(wave_num: int)
signal gold_changed(gold: int)
signal hp_changed(hp: int, max_hp: int)
signal mods_changed()
signal run_over(victory: bool)

# Feel & FX
signal camera_shake_requested(trauma: float)
signal toast_requested(message: String, accent: Color)
signal profile_changed(profile: RenderProfile)
signal pending_orbs_changed()
signal tutorial_completed(skipped: bool)
signal tutorial_placement_done()
signal battle_defeat_reason(reason: String)
signal battle_orbs_trigger_requested()
signal battle_orbs_state_changed(orb_count: int, triggered: bool, auto_left: float)
signal settings_changed()
signal feedback_triggered(tier: String, world_pos: Vector3, meta: Dictionary)
signal boss_tell_started(info: Dictionary)
signal boss_tell_activated(info: Dictionary)

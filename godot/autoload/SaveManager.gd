extends Node

## Atomic JSON save/load with schema versioning, .bak crash recovery, mid-run snapshot resume, meta progression (Ascension 0..5, Daily Seed, 3 Guild Achievements), and accessibility settings.

const SAVE_VERSION := 4
const SAVE_PATH := "user://clawmancer_v2_save.json"
const TMP_PATH := "user://clawmancer_v2_save.tmp"
const RUN_SNAPSHOT_VERSION := 1
const RUN_SNAPSHOT_PATH := "user://clawmancer_run_snapshot.json"

var meta: Dictionary = {
	"version": SAVE_VERSION,
	"best_wave": 1,
	"total_runs": 0,
	"total_clears": 0,
	"total_grabs": 0,
	"muted": false,
	"screen_shake_scale": 1.0,
	"reduce_flashing": false,
	"bgm_volume_scale": 1.0,
	"sfx_volume_scale": 1.0,
	"max_ascension_unlocked": 0,
	"selected_ascension": 0,
	"max_act_unlocked": 1,
	"selected_act": 1,
	"daily_seed_done": "",
	"daily_best_score": 0,
	"ach_first_clear": false,
	"ach_three_star": false,
	"ach_synergy4": false,
	"tutorial_done": false,
	"tutorial_skipped": false,
	"hint_wave2_timer": false,
	"hint_first_orb_combat": false,
	"hint_first_mod_shop": false,
	"hint_bench_full": false,
	"hint_first_defeat": false,
	"hint_first_low_voltage": false,
	"hint_focus_target": false,
	"battle_speed_mult": 1.0,
	"codex_relics": [],
	"codex_legendaries": [],
	"codex_reborns": [],
	"best_endless_wave": 0,
	"selected_challenge": "",
}


func _ready() -> void:
	load_meta()
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.run_over.connect(_on_run_over)


func _save_json_atomic(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp" if path != SAVE_PATH else TMP_PATH
	var bak := path + ".bak"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_dst := ProjectSettings.globalize_path(path)
	var abs_bak := ProjectSettings.globalize_path(bak)
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(abs_dst, abs_bak)
	var err := DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		var f2 := FileAccess.open(path, FileAccess.WRITE)
		if f2 == null:
			return false
		f2.store_string(JSON.stringify(data, "\t"))
		f2.close()
	return true


func _load_json_with_backup(path: String) -> Dictionary:
	for p in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var raw := f.get_as_text()
		f.close()
		var jp := JSON.new()
		if jp.parse(raw) == OK and typeof(jp.data) == TYPE_DICTIONARY:
			return jp.data as Dictionary
	return {}


func load_meta(path: String = SAVE_PATH) -> Dictionary:
	var parsed := _load_json_with_backup(path)
	if parsed.is_empty():
		return meta
	if int(parsed.get("version", 1)) > SAVE_VERSION:
		return meta
	meta = _migrate(parsed)
	return meta


func save_meta(path: String = SAVE_PATH) -> bool:
	meta["version"] = SAVE_VERSION
	return _save_json_atomic(path, meta)


func save_run_snapshot(phase: String, path: String = RUN_SNAPSHOT_PATH) -> bool:
	var snap: Dictionary = RunState.export_run_snapshot(phase)
	snap["version"] = RUN_SNAPSHOT_VERSION
	return _save_json_atomic(path, snap)


func load_run_snapshot(path: String = RUN_SNAPSHOT_PATH) -> Dictionary:
	var parsed := _load_json_with_backup(path)
	if parsed.is_empty():
		return {}
	var ver := int(parsed.get("version", 0))
	if ver < 1 or ver > RUN_SNAPSHOT_VERSION:
		return {}
	if not parsed.has("wave") or not parsed.has("roster"):
		return {}
	return parsed


func has_run_snapshot(path: String = RUN_SNAPSHOT_PATH) -> bool:
	return not load_run_snapshot(path).is_empty()


func clear_run_snapshot(path: String = RUN_SNAPSHOT_PATH) -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _on_phase_changed(new_phase: String, _prev: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if new_phase in ["CLAW", "PUSHER", "PREP"] and not RunState.run_over_modal_open and RunState.booth_hp > 0:
		save_run_snapshot(new_phase)


func _on_run_over(_victory: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	clear_run_snapshot()


func _migrate(data: Dictionary) -> Dictionary:
	var out := meta.duplicate(true)
	for k in data.keys():
		out[k] = data[k]
	out["version"] = SAVE_VERSION
	out["max_ascension_unlocked"] = clampi(int(out.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
	out["selected_ascension"] = clampi(int(out.get("selected_ascension", 0)), 0, int(out["max_ascension_unlocked"]))
	out["max_act_unlocked"] = clampi(int(out.get("max_act_unlocked", 1)), 1, GameCatalog.MAX_ACTS)
	out["selected_act"] = clampi(int(out.get("selected_act", 1)), 1, int(out["max_act_unlocked"]))
	out["screen_shake_scale"] = clampf(float(out.get("screen_shake_scale", 1.0)), 0.0, 1.0)
	out["reduce_flashing"] = bool(out.get("reduce_flashing", false))
	out["bgm_volume_scale"] = clampf(float(out.get("bgm_volume_scale", 1.0)), 0.0, 1.0)
	out["sfx_volume_scale"] = clampf(float(out.get("sfx_volume_scale", 1.0)), 0.0, 1.0)
	out["battle_speed_mult"] = clampf(float(out.get("battle_speed_mult", 1.0)), 1.0, 3.0)
	out["hint_focus_target"] = bool(out.get("hint_focus_target", false))
	out["codex_relics"] = (out.get("codex_relics", []) as Array).duplicate() if out.get("codex_relics") is Array else []
	out["codex_legendaries"] = (out.get("codex_legendaries", []) as Array).duplicate() if out.get("codex_legendaries") is Array else []
	out["codex_reborns"] = (out.get("codex_reborns", []) as Array).duplicate() if out.get("codex_reborns") is Array else []
	out["best_endless_wave"] = maxi(0, int(out.get("best_endless_wave", 0)))
	out["selected_challenge"] = String(out.get("selected_challenge", ""))
	return out


func get_daily_seed_key() -> String:
	var d := Time.get_date_dict_from_system(true)
	return "%04d%02d%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func get_daily_seed() -> int:
	var d := Time.get_date_dict_from_system(true)
	var ymd := int(d["year"]) * 10000 + int(d["month"]) * 100 + int(d["day"])
	return (ymd * 2654435761) & 0x7FFFFFFF


func is_daily_cleared_today() -> bool:
	return String(meta.get("daily_seed_done", "")) == get_daily_seed_key()


func get_battle_speed_mult() -> float:
	if DisplayServer.get_name() == "headless":
		return 1.0
	var v := float(meta.get("battle_speed_mult", 1.0))
	if v >= 2.5:
		return 3.0
	if v >= 1.5:
		return 2.0
	return 1.0


func set_battle_speed_mult(mult: float) -> void:
	var snapped := 3.0 if mult >= 2.5 else (2.0 if mult >= 1.5 else 1.0)
	meta["battle_speed_mult"] = snapped
	if DisplayServer.get_name() != "headless":
		save_meta()


func get_screen_shake_scale() -> float:
	return clampf(float(meta.get("screen_shake_scale", 1.0)), 0.0, 1.0)


func set_screen_shake_scale(v: float) -> float:
	meta["screen_shake_scale"] = clampf(v, 0.0, 1.0)
	save_meta()
	EventBus.settings_changed.emit()
	return float(meta["screen_shake_scale"])


func cycle_screen_shake() -> float:
	var cur := get_screen_shake_scale()
	var nxt := 0.35 if cur > 0.7 else (0.0 if cur > 0.1 else 1.0)
	return set_screen_shake_scale(nxt)


func get_reduce_flashing() -> bool:
	return bool(meta.get("reduce_flashing", false))


func set_reduce_flashing(enabled: bool) -> bool:
	meta["reduce_flashing"] = enabled
	save_meta()
	EventBus.settings_changed.emit()
	return enabled


func toggle_reduce_flashing() -> bool:
	return set_reduce_flashing(not get_reduce_flashing())


func cycle_bgm_volume() -> float:
	var cur := float(meta.get("bgm_volume_scale", 1.0))
	var nxt := 0.5 if cur > 0.75 else (0.0 if cur > 0.1 else 1.0)
	meta["bgm_volume_scale"] = nxt
	save_meta()
	AudioManager.apply_volume_settings()
	EventBus.settings_changed.emit()
	return nxt


func cycle_sfx_volume() -> float:
	var cur := float(meta.get("sfx_volume_scale", 1.0))
	var nxt := 0.5 if cur > 0.75 else (0.0 if cur > 0.1 else 1.0)
	meta["sfx_volume_scale"] = nxt
	save_meta()
	AudioManager.apply_volume_settings()
	EventBus.settings_changed.emit()
	return nxt


func set_selected_ascension(lv: int) -> int:
	var max_u := clampi(int(meta.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
	var clamped := clampi(lv, 0, max_u)
	meta["selected_ascension"] = clamped
	save_meta()
	EventBus.settings_changed.emit()
	return clamped


func set_selected_act(act_id: int) -> int:
	var max_a := clampi(int(meta.get("max_act_unlocked", 1)), 1, GameCatalog.MAX_ACTS)
	var clamped := clampi(act_id, 1, max_a)
	meta["selected_act"] = clamped
	save_meta()
	EventBus.settings_changed.emit()
	return clamped


func unlock_act(act_id: int) -> bool:
	var target := clampi(act_id, 1, GameCatalog.MAX_ACTS)
	var cur := clampi(int(meta.get("max_act_unlocked", 1)), 1, GameCatalog.MAX_ACTS)
	if target <= cur:
		return false
	meta["max_act_unlocked"] = target
	save_meta()
	return true


func unlock_achievement(key: String) -> bool:
	if not meta.has(key) or bool(meta.get(key, false)):
		return false
	meta[key] = true
	save_meta()
	return true


func record_codex_discovery(kind: String, item_id: String) -> bool:
	if item_id == "":
		return false
	var meta_key := ""
	match kind:
		"relic":
			meta_key = "codex_relics"
		"legendary":
			meta_key = "codex_legendaries"
		"reborn":
			meta_key = "codex_reborns"
		_:
			return false
	var arr: Array = (meta.get(meta_key, []) as Array).duplicate()
	if arr.has(item_id):
		return false
	arr.append(item_id)
	meta[meta_key] = arr
	if DisplayServer.get_name() != "headless":
		save_meta()
	return true


func get_codex_counts() -> Dictionary:
	return {
		"relics": (meta.get("codex_relics", []) as Array).size(),
		"relics_total": GameCatalog.RELICS.size(),
		"legendaries": (meta.get("codex_legendaries", []) as Array).size(),
		"legendaries_total": GameCatalog.LEGENDARY_IMPRINTS.size(),
		"reborns": (meta.get("codex_reborns", []) as Array).size(),
		"reborns_total": GameCatalog.HERO_REBORN_TRAITS.size(),
	}


func record_current_run(victory: bool) -> Dictionary:
	meta["total_runs"] = int(meta.get("total_runs", 0)) + 1
	meta["best_wave"] = maxi(int(meta.get("best_wave", 1)), RunState.wave)
	if RunState.endless_mode:
		meta["best_endless_wave"] = maxi(int(meta.get("best_endless_wave", 0)), RunState.wave)
	var newly_unlocked_asc := false
	var newly_unlocked_act := 0
	var newly_unlocked_achs: PackedStringArray = []
	var max_star := 1
	for u in RunState.roster:
		max_star = maxi(max_star, int(u.get("star", 1)))
	var syn := RunState.compute_active_synergies()
	var max_syn := 0
	for v in syn.values():
		max_syn = maxi(max_syn, int(v))
	if max_star >= 3 and unlock_achievement("ach_three_star"):
		newly_unlocked_achs.append("3성 영웅 합성")
	if max_syn >= 4 and unlock_achievement("ach_synergy4"):
		newly_unlocked_achs.append("4시너지 황금 크레인")
	if victory:
		meta["total_clears"] = int(meta.get("total_clears", 0)) + 1
		if unlock_achievement("ach_first_clear"):
			newly_unlocked_achs.append("첫 클리어 (+4G 특전)")
		var cur_max := clampi(int(meta.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
		var next_max := clampi(maxi(cur_max, RunState.ascension_level + 1), 0, GameCatalog.MAX_ASCENSION)
		if next_max > cur_max:
			meta["max_ascension_unlocked"] = next_max
			newly_unlocked_asc = true
		var next_act := clampi(RunState.current_act + 1, 1, GameCatalog.MAX_ACTS)
		if next_act > clampi(int(meta.get("max_act_unlocked", 1)), 1, GameCatalog.MAX_ACTS):
			meta["max_act_unlocked"] = next_act
			newly_unlocked_act = next_act
		if RunState.is_daily_run:
			var dkey := get_daily_seed_key()
			var score := RunState.booth_hp * 1000 + RunState.gold * 10 + RunState.ascension_level * 500
			meta["daily_seed_done"] = dkey
			meta["daily_best_score"] = maxi(int(meta.get("daily_best_score", 0)), score)
	save_meta()
	return {
		"newly_unlocked_asc": newly_unlocked_asc,
		"max_ascension_unlocked": int(meta.get("max_ascension_unlocked", 0)),
		"newly_unlocked_act": newly_unlocked_act,
		"max_act_unlocked": int(meta.get("max_act_unlocked", 1)),
		"newly_unlocked_achs": newly_unlocked_achs,
	}

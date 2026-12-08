class_name RunState
extends RefCounted

const RUN_SAVE_PATH := "user://clawmancer_run.json"
const SCHEMA_VERSION := 1

static func has_saved_run() -> bool:
	return FileAccess.file_exists(RUN_SAVE_PATH)

static func get_saved_wave() -> int:
	var d := load_run()
	return int(d.get("wave", 0))

static func clear_saved_run() -> void:
	if FileAccess.file_exists(RUN_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_SAVE_PATH))

static func _sanitize_unit(u: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in u.keys():
		var ks := str(k)
		if ks == "node" or ks == "mesh" or ks == "hp_bar" or ks == "sprite":
			continue
		var v: Variant = u[k]
		if v is Object:
			continue
		out[ks] = v
	return out

static func _sanitize_units(list: Array) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for item in list:
		if typeof(item) == TYPE_DICTIONARY:
			res.append(_sanitize_unit(item))
	return res

static func save_run(data: Dictionary) -> bool:
	var payload := {
		"version": SCHEMA_VERSION,
		"wave": int(data.get("wave", 1)),
		"shop_hp": int(data.get("shop_hp", 3)),
		"coins": int(data.get("coins", 45)),
		"claw_lv": int(data.get("claw_lv", 1)),
		"claw_head_id": str(data.get("claw_head_id", "standard")),
		"prism_pity": int(data.get("prism_pity", 0)),
		"mods": data.get("mods", []),
		"relics": data.get("relics", []),
		"cores": data.get("cores", []),
		"item_bag": data.get("item_bag", []),
		"frozen_offers": data.get("frozen_offers", []),
		"fail_torque_bonus": float(data.get("fail_torque_bonus", 0.0)),
		"special_tags": data.get("special_tags", []),
		"warranty_used": bool(data.get("warranty_used", false)),
		"next_uid": int(data.get("next_uid", 2)),
		"junk_bag": data.get("junk_bag", []),
		"bench": _sanitize_units(data.get("bench", [])),
		"board_units": _sanitize_units(data.get("board_units", [])),
	}
	var f := FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload))
	f.close()
	return true

static func _to_str_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if typeof(raw) == TYPE_ARRAY:
		for x in raw:
			out.append(str(x))
	return out

static func _to_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if typeof(raw) == TYPE_ARRAY:
		for x in raw:
			if typeof(x) == TYPE_DICTIONARY:
				out.append(x)
	return out

static func load_run() -> Dictionary:
	if not FileAccess.file_exists(RUN_SAVE_PATH):
		return {}
	var f := FileAccess.open(RUN_SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = parsed
	if int(d.get("version", 0)) != SCHEMA_VERSION:
		return {}
	var board_u := _to_dict_array(d.get("board_units", []))
	var bench_u := _to_dict_array(d.get("bench", []))
	if board_u.is_empty() and bench_u.is_empty():
		return {}
	return {
		"wave": clampi(int(d.get("wave", 1)), 1, GameData.WAVES.size()),
		"shop_hp": clampi(int(d.get("shop_hp", 3)), 1, 5),
		"coins": maxi(0, int(d.get("coins", 45))),
		"claw_lv": clampi(int(d.get("claw_lv", 1)), 1, 5),
		"claw_head_id": str(d.get("claw_head_id", "standard")),
		"prism_pity": clampi(int(d.get("prism_pity", 0)), 0, 5),
		"mods": _to_str_array(d.get("mods", [])),
		"relics": _to_str_array(d.get("relics", [])),
		"cores": _to_str_array(d.get("cores", [])),
		"item_bag": _to_str_array(d.get("item_bag", [])),
		"frozen_offers": _to_dict_array(d.get("frozen_offers", [])),
		"fail_torque_bonus": clampf(float(d.get("fail_torque_bonus", 0.0)), 0.0, 1.0),
		"special_tags": _to_str_array(d.get("special_tags", [])),
		"warranty_used": bool(d.get("warranty_used", false)),
		"next_uid": maxi(2, int(d.get("next_uid", 2))),
		"junk_bag": _to_str_array(d.get("junk_bag", [])),
		"bench": bench_u,
		"board_units": board_u,
	}

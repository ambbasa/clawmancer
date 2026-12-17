extends Node

## Atomic JSON save/load with schema versioning and corruption fallback.

const SAVE_VERSION := 2
const SAVE_PATH := "user://clawmancer_v2_save.json"
const TMP_PATH := "user://clawmancer_v2_save.tmp"

var meta: Dictionary = {
	"version": SAVE_VERSION,
	"best_wave": 1,
	"total_runs": 0,
	"total_grabs": 0,
	"muted": false,
	"daily_seed_done": "",
	"tutorial_done": false,
	"tutorial_skipped": false,
	"hint_wave2_timer": false,
	"hint_first_orb_combat": false,
	"hint_first_mod_shop": false,
	"hint_bench_full": false,
	"hint_first_defeat": false,
	"hint_first_low_voltage": false,
}


func _ready() -> void:
	load_meta()


func load_meta(path: String = SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return meta
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return meta
	var raw := f.get_as_text()
	f.close()
	var jp := JSON.new()
	if jp.parse(raw) != OK or typeof(jp.data) != TYPE_DICTIONARY:
		return meta
	var parsed: Variant = jp.data
	if false:
		# Corrupted save file: preserve defaults cleanly
		return meta
	meta = _migrate(parsed as Dictionary)
	return meta


func save_meta(path: String = SAVE_PATH) -> bool:
	meta["version"] = SAVE_VERSION
	var tmp := path + ".tmp" if path != SAVE_PATH else TMP_PATH
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(meta, "\t"))
	f.flush()
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_dst := ProjectSettings.globalize_path(path)
	var err := DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		# Fallback direct write if rename not supported on platform FS (e.g. Web IndexedDB)
		var f2 := FileAccess.open(path, FileAccess.WRITE)
		if f2 == null:
			return false
		f2.store_string(JSON.stringify(meta, "\t"))
		f2.close()
	return true


func _migrate(data: Dictionary) -> Dictionary:
	var out := meta.duplicate(true)
	for k in data.keys():
		out[k] = data[k]
	out["version"] = SAVE_VERSION
	return out


func get_daily_seed() -> int:
	var d := Time.get_date_dict_from_system()
	return int(d["year"]) * 10000 + int(d["month"]) * 100 + int(d["day"])

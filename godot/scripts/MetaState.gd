class_name MetaState
extends RefCounted

const SAVE_PATH := "user://clawmancer_meta.json"

var player_lv := 1
var player_xp := 0
var paper_dust := 25

var unit_bonds: Dictionary = {}
var stage_stars: Dictionary = {}
var settings: Dictionary = {"muted": false, "bgm_vol": 0.85, "sfx_vol": 0.85, "reduce_motion": false, "speed_mult": 1.0, "tilt_shift": true, "high_postfx": true, "fullscreen": false, "vsync": true}
var _save_dirty := false
var _save_debounce_t := 0.0

func _init() -> void:
	_ensure_defaults()
	load_state()

func _ensure_defaults() -> void:
	for fam: String in ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"]:
		if not unit_bonds.has(fam):
			unit_bonds[fam] = {"lv": 1, "xp": 0}

func xp_for_next_player_lv() -> int:
	return 50 + (player_lv - 1) * 35

func xp_for_next_bond_lv(lv: int) -> int:
	return 35 + (lv - 1) * 25

func get_bond_mult(family: String) -> float:
	var b: Dictionary = unit_bonds.get(family, {"lv": 1, "xp": 0})
	return 1.0 + 0.05 * float(maxi(0, int(b.get("lv", 1)) - 1))

func award_stage_outcome(wdef: Dictionary, stars: int, active_families: Array[String]) -> Dictionary:
	var stag: String = str(wdef.get("stage_tag", "1-1"))
	var prev_stars := int(stage_stars.get(stag, 0))
	stage_stars[stag] = maxi(prev_stars, stars)

	var dust_gain := int(round(float(wdef.get("dust", 20)) * (1.0 + 0.12 * float(stars - 1))))
	var xp_gain := int(wdef.get("xp", 25))
	var bond_gain := int(wdef.get("bond_xp", 20))

	paper_dust += dust_gain
	player_xp += xp_gain
	var leveled_up := false
	while player_xp >= xp_for_next_player_lv():
		player_xp -= xp_for_next_player_lv()
		player_lv += 1
		paper_dust += 20
		leveled_up = true

	var bond_ups: Array[String] = []
	var seen_fams: Dictionary = {}
	for fam: String in active_families:
		if seen_fams.has(fam):
			continue
		seen_fams[fam] = true
		var b: Dictionary = unit_bonds.get(fam, {"lv": 1, "xp": 0})
		b["xp"] = int(b["xp"]) + bond_gain
		while int(b["xp"]) >= xp_for_next_bond_lv(int(b["lv"])):
			b["xp"] = int(b["xp"]) - xp_for_next_bond_lv(int(b["lv"]))
			b["lv"] = int(b["lv"]) + 1
			bond_ups.append("%s 유대 Lv.%d" % [fam, int(b["lv"])])
		unit_bonds[fam] = b

	save_state()
	return {
		"stage_tag": stag,
		"stage_name": str(wdef.get("name", stag)),
		"stars": stars,
		"dust": dust_gain,
		"xp": xp_gain,
		"bond_xp": bond_gain,
		"leveled_up": leveled_up,
		"player_lv": player_lv,
		"bond_ups": bond_ups,
	}

func set_setting(key: String, val: Variant) -> void:
	settings[key] = val
	save_state()

func save_state() -> void:
	_save_dirty = true
	_save_debounce_t = 0.75

func tick_save(delta: float) -> void:
	if not _save_dirty:
		return
	_save_debounce_t -= delta
	if _save_debounce_t <= 0.0:
		flush_save()

func flush_save() -> void:
	if not _save_dirty:
		return
	_save_dirty = false
	_save_debounce_t = 0.0
	var data := {
		"player_lv": player_lv, "player_xp": player_xp,
		"paper_dust": paper_dust,
		"unit_bonds": unit_bonds, "stage_stars": stage_stars,
		"settings": settings,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()

func load_state() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	player_lv = int(d.get("player_lv", player_lv))
	player_xp = int(d.get("player_xp", player_xp))
	paper_dust = int(d.get("paper_dust", paper_dust))
	if typeof(d.get("unit_bonds")) == TYPE_DICTIONARY:
		unit_bonds = d["unit_bonds"]
	if typeof(d.get("stage_stars")) == TYPE_DICTIONARY:
		stage_stars = d["stage_stars"]
	if typeof(d.get("settings")) == TYPE_DICTIONARY:
		var sd: Dictionary = d["settings"]
		for sk in ["muted", "bgm_vol", "sfx_vol", "reduce_motion", "speed_mult"]:
			if sd.has(sk):
				settings[sk] = sd[sk]
	_ensure_defaults()
